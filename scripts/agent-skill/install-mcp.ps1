# Install an explicitly selected MCP-capable build; outputs a host-neutral config.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$ExecutablePath,
    [Parameter(Mandatory=$true)][string]$InstallDirectory
)
$ErrorActionPreference = 'Stop'
$taskExe = (Resolve-Path -LiteralPath $ExecutablePath).Path
$taskInfo = & $taskExe --tool-info | ConvertFrom-Json
if ($LASTEXITCODE -ne 0 -or $taskInfo.mcp.transport -ne 'stdio') {
    throw 'Selected executable lacks MCP. Obtain an MCP-capable product build.'
}
$taskRoot = [IO.Path]::GetFullPath($InstallDirectory)
if (Test-Path -LiteralPath $taskRoot) { throw 'Use a new installation directory.' }
$taskRepo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
# Validate distribution dependencies before creating an installation directory.
foreach ($taskRequired in @('LICENSE', 'THIRD_PARTY_NOTICES.txt')) {
    if (-not (Test-Path -LiteralPath (Join-Path $taskRepo $taskRequired) -PathType Leaf)) {
        throw "Missing installation dependency: $taskRequired"
    }
}
New-Item -ItemType Directory -Path $taskRoot | Out-Null
$taskDestination = Join-Path $taskRoot 'cpu-memory-cleanup.exe'
Copy-Item -LiteralPath $taskExe -Destination $taskDestination
$taskHash = (Get-FileHash -LiteralPath $taskExe -Algorithm SHA256).Hash
if ((Get-FileHash -LiteralPath $taskDestination -Algorithm SHA256).Hash -ne $taskHash) { throw 'Copy integrity failed.' }
Copy-Item -LiteralPath (Join-Path $taskRepo 'LICENSE'),(Join-Path $taskRepo 'THIRD_PARTY_NOTICES.txt') -Destination $taskRoot
$taskConfig = @{mcpServers=@{'cpu-memory-cleanup'=@{command=$taskDestination;args=@('--mcp')}}}
$taskConfig | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $taskRoot 'mcp.json') -Encoding utf8
@{version=$taskInfo.version;build_id=$taskInfo.build_id;sha256=$taskHash;executable=$taskDestination;config=(Join-Path $taskRoot 'mcp.json')} | ConvertTo-Json | Set-Content (Join-Path $taskRoot 'install-receipt.json') -Encoding utf8
$taskConfig | ConvertTo-Json -Depth 5
