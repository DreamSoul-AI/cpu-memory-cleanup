# Build a self-contained Skill distribution from product-owned sources.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$OutputDirectory,
    [string]$ArchivePath,
    [string]$ReleaseMetadataPath
)
$ErrorActionPreference = 'Stop'
$taskRoot = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$taskOut = [IO.Path]::GetFullPath($OutputDirectory)
if (Test-Path -LiteralPath $taskOut) { throw 'Choose a new package output directory.' }
if ([bool]$ArchivePath -ne [bool]$ReleaseMetadataPath) { throw 'ArchivePath and ReleaseMetadataPath must be provided together.' }
$taskFiles = @(
    'SKILL.md', 'agents/openai.yaml', 'LICENSE', 'THIRD_PARTY_NOTICES.txt',
    'docs/agent-skill/README.md', 'docs/agent-skill/README_zh.md',
    'docs/agent-skill/runtime-operations.md', 'docs/agent-skill/MCP.md',
    'scripts/agent-skill/install-runtime.ps1', 'scripts/agent-skill/release.ps1', 'scripts/agent-skill/install-mcp.ps1'
)
foreach ($taskFile in $taskFiles) {
    if (-not (Test-Path -LiteralPath (Join-Path $taskRoot $taskFile) -PathType Leaf)) {
        throw "Missing Skill dependency: $taskFile"
    }
}
$taskRelease = $null
if ($ArchivePath) {
    $taskArchive = (Resolve-Path -LiteralPath $ArchivePath).Path
    $taskMetadata = Get-Content -LiteralPath $ReleaseMetadataPath -Raw -Encoding utf8 | ConvertFrom-Json
    . (Join-Path $PSScriptRoot 'release.ps1')
    $taskRelease = Resolve-AgentRelease -Metadata $taskMetadata
    if ((Get-FileHash -LiteralPath $taskArchive -Algorithm SHA256).Hash -ne $taskRelease.sha256) {
        throw 'Official runtime ZIP SHA256 mismatch.'
    }
    $taskAsset = @($taskMetadata.assets | Where-Object { $_.id -eq $taskRelease.asset_id })[0]
    # Ship only the public release identity and selected asset, excluding API author/body fields.
    $taskPublicMetadata = [ordered]@{
        url=$taskMetadata.url; html_url=$taskMetadata.html_url; tag_name=$taskMetadata.tag_name
        draft=$false; prerelease=$false
        assets=@([ordered]@{id=$taskAsset.id; name=$taskAsset.name; state=$taskAsset.state
            digest=$taskAsset.digest; browser_download_url=$taskAsset.browser_download_url})
    }
}
$taskStage = Join-Path $taskOut 'cpu-memory-cleanup'
New-Item -ItemType Directory -Path $taskStage -Force | Out-Null
foreach ($taskFile in $taskFiles) {
    $taskDestination = Join-Path $taskStage $taskFile
    New-Item -ItemType Directory -Path (Split-Path $taskDestination -Parent) -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $taskRoot $taskFile) -Destination $taskDestination
}
if ($taskRelease) {
    $taskRuntime = Join-Path $taskStage 'runtime'
    New-Item -ItemType Directory -Path $taskRuntime | Out-Null
    Copy-Item -LiteralPath $taskArchive -Destination (Join-Path $taskRuntime $taskRelease.asset_name)
    $taskPublicMetadata | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $taskRuntime 'official-release.json') -Encoding utf8
}
$taskChecksums = foreach ($taskItem in Get-ChildItem -LiteralPath $taskStage -File -Recurse | Sort-Object FullName) {
    $taskRelative = [IO.Path]::GetRelativePath($taskStage, $taskItem.FullName).Replace('\', '/')
    '{0}  {1}' -f (Get-FileHash -LiteralPath $taskItem.FullName -Algorithm SHA256).Hash.ToLowerInvariant(), $taskRelative
}
$taskChecksums | Set-Content -LiteralPath (Join-Path $taskStage 'SHA256SUMS.txt') -Encoding utf8
$taskZip = Join-Path $taskOut 'cpu-memory-cleanup-skill.zip'
Compress-Archive -LiteralPath $taskStage -DestinationPath $taskZip -CompressionLevel Optimal
[ordered]@{archive=$taskZip; sha256=(Get-FileHash -LiteralPath $taskZip -Algorithm SHA256).Hash.ToLowerInvariant()
    file_count=(@($taskChecksums).Count + 1); bundled_release=$(if ($taskRelease) { $taskRelease.tag } else { $null })
    program_started=$false; maintenance_dispatched=$false} | ConvertTo-Json
