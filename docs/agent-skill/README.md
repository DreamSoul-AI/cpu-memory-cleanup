# Install the CPU Memory Cleanup Skill

The [product repository](https://github.com/DreamSoul-AI/cpu-memory-cleanup) maintains the complete Skill, runtime scripts, documentation and packages. Knowledge links to the product. This runtime supports the same Windows x64 host and uses PowerShell 7 permitted by the host.

## Install and read real memory

Download `cpu-memory-cleanup-skill.zip` from the [product releases](https://github.com/DreamSoul-AI/cpu-memory-cleanup/releases) ([Skill v0.1.0](https://github.com/DreamSoul-AI/cpu-memory-cleanup/releases/tag/skill-v0.1.0)). This Skill release bundles official runtime v0.5.1. Skill and runtime versions are independent; the runtime latest endpoint remains unchanged. Extract the complete `cpu-memory-cleanup` folder into the project's `.agents/skills/` or a user Skill directory supported by the host. Alternatively, attach the full folder and point the agent to `SKILL.md`. Keep the relative layout.

The package contains instructions, UI metadata, runtime guidance, initialization scripts, LICENSE and SHA256SUMS.txt. A full Windows bundle also includes the official runtime ZIP and its release metadata. The initializer verifies the executable distribution against the GitHub asset SHA256 before installation.

Ask the agent to install the Skill, prepare the runtime and read memory only. For 360 Antivirus users, show the manual real-time file protection reminder in SKILL.md before launching the EXE and remind them to restore protection afterward. Run from the Skill root in PowerShell 7.

```powershell
$runtime = & ./scripts/agent-skill/install-runtime.ps1 | ConvertFrom-Json
& $runtime.executable --tool memory_status --no-record
```

Use `-RuntimeRoot` with an absolute directory to place the runtime on another drive. Online initialization resolves the latest stable release. The returned executable, version, build_id and release identify the selected runtime. Initialization performs static checks; memory_status reads the real system.

## Offline installation

When runtime/official-release.json is bundled, select its actual tag and archive.

```powershell
$metadata = Get-Content ./runtime/official-release.json -Raw -Encoding utf8 | ConvertFrom-Json
$asset = $metadata.assets[0]
$runtime = & ./scripts/agent-skill/install-runtime.ps1 -Version $metadata.tag_name -ReleaseMetadataPath ./runtime/official-release.json -ArchivePath (Join-Path ./runtime $asset.name) | ConvertFrom-Json
& $runtime.executable --tool memory_status --no-record
```

Saved metadata describes the packaged version. Resolve latest online to check for a newer stable release.

## Updates and migration

Preserve personal changes in an old Skill. Verify a newly extracted complete Skill can initialize and read real memory before replacing the installed Skill, then reload it in the host and verify the loaded path. Skill updates and CLI updates are separate operations.

Run the initializer online with the same RuntimeRoot to select the latest stable version. Each tag/archive digest has a separate directory, preserving older versions and records. A task keeps one selected executable. Use -Version for a fixed release, or matching release JSON and ZIP for offline reproduction. Existing setup copies and product initialization entry points remain compatible.

Report the original stage/error when launch is denied or a hash differs. RepairMissing supports restoring a confirmed missing EXE after runtime preparation is authorized. Conditions and commands are in [runtime operations](runtime-operations.md).

## Use

Ask the agent to read memory or perform one explicitly requested working-set cleanup. Ordinary calls return JSON on stdout with output_dir=null and are reported in the conversation. Installation receipts track runtime identity and integrity. Tool parameters, target identity, partial outcomes and saved-result replay are covered in [runtime operations](runtime-operations.md).

## GitHub API rate limits

If online initialization reports a GitHub API rate limit, keep the original error. A bundled runtime can still be installed offline at its explicit tag. To check the current latest release, an already authorized GitHub login can retrieve the official `/repos/DreamSoul-AI/cpu-memory-cleanup/releases/latest` JSON. Pass it through -ReleaseMetadataPath with the matching -ArchivePath. With an existing authenticated GitHub CLI, use `gh api repos/DreamSoul-AI/cpu-memory-cleanup/releases/latest`. Otherwise retry after the API allowance resets. State the metadata source and actual selected version; an older saved response does not establish the current latest.
