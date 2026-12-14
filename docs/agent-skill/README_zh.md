# 安装 CPU 内存清理 Skill

完整 Skill 与程序由 [CPU Memory Cleanup 产品仓库](https://github.com/DreamSoul-AI/cpu-memory-cleanup)维护，Knowledge 提供发现入口。适用于同机 Windows x64，运行脚本使用已允许执行的 PowerShell 7。

## 安装与首次读取

从[产品发布页](https://github.com/DreamSoul-AI/cpu-memory-cleanup/releases)下载 `cpu-memory-cleanup-skill.zip`。本次完整包见 [Skill v0.1.0](https://github.com/DreamSoul-AI/cpu-memory-cleanup/releases/tag/skill-v0.1.0)，随包程序为官方 v0.5.1。Skill 版本和程序版本独立，程序 latest 入口保持不变。完整解压得到 `cpu-memory-cleanup` 文件夹，放入项目的 `.agents/skills/`，或宿主支持的用户级技能目录。也可把完整文件夹关联到会话并直接读取其中的 `SKILL.md`。保留包内相对目录。

包内有 Skill、操作说明、元数据、产品初始化脚本、许可证和 `SHA256SUMS.txt`。带 runtime 的完整包还附官方 Windows ZIP 和该版 Release 元数据。安装包完整性摘要用于检查文件搬运，正式程序另由初始化脚本按 GitHub 附件 SHA256 验证。

先向 Agent 说明“安装并准备 cpu-memory-cleanup 工具，只读取真实内存”。如果使用 360 杀毒，在首次启动 EXE 前按 Skill 提示手动处理实时文件防护，操作结束立即重新开启。从包含 `SKILL.md` 的目录执行下例。准备程序需要联网下载官方附件。

```powershell
$runtime = & ./scripts/agent-skill/install-runtime.ps1 | ConvertFrom-Json
& $runtime.executable --tool memory_status --no-record
```

需要将程序安装到其他磁盘时，初始化加 `-RuntimeRoot 'D:/Tools/CPU Memory Cleanup/runtime'`，实际路径由使用者选择。返回的 `executable` 是本次调用路径，`version`、`build_id` 与 `release` 标识实际程序。初始化本身不采样，`memory_status` 才读取真实系统。

## 离线安装

完整包带有 `runtime/official-release.json` 时，从该元数据取实际 tag，再传随包 Windows ZIP。保存的元数据代表打包时的正式版本，当前 latest 由在线检查确认。

```powershell
$metadata = Get-Content ./runtime/official-release.json -Raw -Encoding utf8 | ConvertFrom-Json
$asset = $metadata.assets[0]
$runtime = & ./scripts/agent-skill/install-runtime.ps1 -Version $metadata.tag_name -ReleaseMetadataPath ./runtime/official-release.json -ArchivePath (Join-Path ./runtime $asset.name) | ConvertFrom-Json
& $runtime.executable --tool memory_status --no-record
```

## 更新与旧版迁移

保留旧 Skill 的个人修改，确认完整新版解压目录能初始化并读取真实数据后，再替换原 Skill 安装。切换后让宿主重新加载 Skill，核对实际 `SKILL.md` 路径。CLI 更新与 Skill 文档更新分别判断。

默认初始化在线解析最新稳定版。原有 `-RuntimeRoot` 保持一致，新 tag 与附件摘要安装到各自目录，旧版本和原有记录继续保留。同任务沿用同一返回路径。需要固定版本时传 `-Version`，需要离线复现时提供同版本的 Release JSON 和 ZIP。已有文件摘要不符或启动被拒时，保留现场并报告具体阶段。

旧的用户 setup 副本与 `scripts/agent-skill` 产品入口继续提供兼容。新包直接使用随包脚本，无需先配置旧用户目录。确认 EXE 缺失且本次已获准备运行时授权时，可使用 `-RepairMissing`；详细条件见[运行时操作](runtime-operations.md#初始化与恢复)。

## 使用与结果

读取内存可说“用 cpu-memory-cleanup 查看真实内存”，整理可说“用 cpu-memory-cleanup 整理一次全局工作集”。仅在本次用户要求整理时派发对应动作。普通调用返回 stdout，在对话报告，`output_dir` 为 null。安装完整性回执保留实际版本、来源和摘要，普通操作结果不自动落盘。单进程、批次和已有保存结果回看见[运行时操作](runtime-operations.md#工具调用)。

## GitHub API 限流

在线初始化返回 GitHub API rate limit exceeded 时，保留原错误。有随包 runtime 时，可按离线安装章节明确选择打包版本。需要检查当前最新版本时，用已有且获准的 GitHub 登录取得官方 `/repos/DreamSoul-AI/cpu-memory-cleanup/releases/latest` JSON，再传 `-ReleaseMetadataPath` 和同版 `-ArchivePath`。已有 GitHub CLI 环境可用 `gh api repos/DreamSoul-AI/cpu-memory-cleanup/releases/latest` 取得元数据。无已登录工具时待额度恢复后再查；保存的旧元数据不能证明当前 latest。取得元数据的方式与实际采用的版本应在对话说明。
