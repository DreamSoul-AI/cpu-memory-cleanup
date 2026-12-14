# CPU 内存清理运行时操作

## 初始化与恢复

完整 Skill 随包提供产品维护的 `scripts/agent-skill/install-runtime.ps1` 及 `release.ps1`。从当前安装的 Skill 根目录运行，不依赖另一个源码检出或既有用户 setup 目录。初始化只查询静态目录，初始化动作与真实内存读取按用户本次任务执行。

```powershell
# 当前目录是包含 SKILL.md 的安装目录。
$runtime = & ./scripts/agent-skill/install-runtime.ps1 | ConvertFrom-Json
$exe = $runtime.executable
```

`-RuntimeRoot` 可指定绝对安装父目录。默认从[官方最新稳定版](https://github.com/DreamSoul-AI/cpu-memory-cleanup/releases/latest)取得程序并核对 SHA256。带 runtime 附件的完整包可离线初始化，详见[安装指南](README_zh.md#离线安装)。

每个 tag 和附件摘要对应一个目录，各版本可以并存。初始化保存实际版本、
构建、来源和逐文件摘要。传 `-Version` 可指定复现版本；已保存的官方
Release JSON 加同版 ZIP 可离线准备，详见[安装说明](README_zh.md#更新与旧版迁移)。

- 使用宿主允许的 PowerShell。已有验证使用 PowerShell 7，5.1 运行未验证。
  沿用宿主执行策略。用户手动暂停 360 防护时，按主入口的提示在结束、失败或取消后提醒恢复。
- 已知安装目录应有 `install-receipt.json` 和 `cpu-memory-cleanup.exe`。
  查逐文件 SHA-256，再从绝对路径执行 `--tool-info`，核版本和构建。
- 文件看似缺失时保留实际 I/O 错误，区分不存在、权限及用户目录重定向。
  启动被拒时记阶段和原错误，例如 Windows 错误 5，并核对实际许可或拦截记录。
  摘要或版本不匹配时保留现场。
- 仅在已有准备运行时的授权且正式 EXE 确实缺失时，用官方 `-RepairMissing`
  恢复一次。`-RuntimeRoot` 指向版本目录的父目录，`-Version` 使用回执或已确认
  的正式版本。脚本要求已有文件通过校验。旧初始化脚本没有该参数时，从同一
  个已核官方提交取一对脚本。恢复后重新核对实际路径、版本和构建。
- 用户提供可信本地构建时也核 `--tool-info`、版本、构建和无记录能力，按
  本地来源报告。安装通过、版本读取或动画演示只证明对应步骤。

## 整理前核对

使用同任务已核过的绝对路径，从 `--tool-info` 读取当前参数和权限。
已有 localhost 会话时，通过 `api/session` 和带 `X-Session-Token` 的
`api/state` 检查 `busy` 和 `rule.armed`。发现另一项维护或已启用的
规则时不重复派发，保留用户已有任务。CLI 的互斥范围为实例内，
另一进程、网页按钮或其他 Agent 执行时仍需协调。

只准备、查看状态或定位进程时不执行整理。用户明确给了本次范围时，
按该范围整理一次。历史安装或测试请求不能开启定时或扩大授权。

## 工具调用

| 用户要做的事 | 当前参数，从实际版本确认 |
| --- | --- |
| 查看真实内存 | `--tool memory_status` |
| 列进程并发现目标身份 | `--tool memory_targets` |
| 整理用户明确要求的全局范围 | `--tool memory_cleanup --confirm --no-record` |
| 整理一个已确认的进程 | `--tool memory_process_cleanup --pid <PID> --created-at <本次发现的身份> --confirm --no-record` |
| 整理明确目标批次 | `--tool memory_batch_cleanup --request-file <UTF-8 JSON> --confirm --no-record` |
| 回读用户先前明确保存的结果 | `--tool memory_result --run-dir <返回的output_dir>` |

批次输入为 `{"targets":[<memory_targets返回的目标对象>],"protections":[]}`。
替换为本次发现的真实对象。单目标用原 PID 和 `created_at`。用参数调用程序，
不要把用户文字拼成 shell 代码，不按名称猜 PID 或换目标重试。

普通整理要求 `result_persistence.default` 为 `stdout_only`，`no_record_option`
为 `--no-record`。旧构建缺能力就停在只读，不删参数重试、改成保存目录，
或先保存再清理。普通操作不指定 `--output-dir`，不创建运行目录、report.json、
timing.json、Markdown 或额外回执，不重定向 stdout。安装回执用途另计。
用户明确要保存时按指定输出目录执行；已有历史保持原样。

从 UTF-8 stdout 读取完整 JSON。报告中的前后容量位于 `samples[0].metrics.physical.available_bytes` 和 `samples[-1].metrics.physical.available_bytes`，以同次报告为准；GiB 用字节数除以 1073741824。退出码 0 是完整成功，1 包括
`partial`、`failed`、`unknown`、`cancelled`，2 是参数或入口错误。
先确认哪些动作已经发生，再报告实际构建、前后快照和成功、失败、跳过
数量。普通调用的 `output_dir` 应为 null。仅有 Run ID 时不能回读历史。
用户所说的“内存压缩”在这里落实为工作集整理，报告时写清这个能力。
产品改变接口、支持平台或初始化方式时再同步说明，结果始终记录实际版本。
