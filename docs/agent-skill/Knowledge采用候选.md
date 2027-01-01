# Knowledge 采用候选

## 责任与实际状态

产品仓维护完整 Skill、说明、安装脚本和 Rust MCP 服务；Knowledge 由现有 Learn 单一采用流程维护发现、安装与发布入口，不另建服务实现。接收责任为现有 Learn 单一采用流程。本候选已由协调方交接；Knowledge 是否已采用仍待实际回读，不表示全员安装。

本地分支 `codex/mcp-agent-tool`，实现提交 `b6721e1`，计划与设计提交 `43e5e2266190ae2e0360d789983b4c7e49076448`。原产品工作区在途内容保持，隔离工作树位置由本机交接说明提供。

首轮验收源码版本显示0.5.2，MCP构建身份为 `84a0d5514ff53ee7`；当前候选已升为0.5.3，构建身份 `bd965cd29fe6c8c9`。旧正式0.5.2没有MCP；本地候选不能覆盖旧Release或沿用旧摘要。版本已更新，公开发布尚未执行。

## 采用内容

Knowledge 中文发现说明建议为：

> CPU 内存清理：调用同机 Rust 工具读取真实内存、发现进程，并在明确授权下整理工作集；支持 CLI 与 stdio MCP。完整 Skill、安装、平台边界和更新方式由产品仓维护。

英文说明建议为：

> CPU Memory Cleanup: a local Rust tool for reading memory, discovering processes, and explicitly authorized working-set maintenance, available through CLI and stdio MCP. The product repository owns the full Skill, installation, platform limits, and updates.

公共产品入口：[产品仓库](https://github.com/DreamSoul-AI/cpu-memory-cleanup)、[正式发布](https://github.com/DreamSoul-AI/cpu-memory-cleanup/releases)。本轮新增说明须等相关提交公开后再链接实际合入分支；不可先发布指向不存在的main文件。安装正文以 [MCP 接入](MCP.md)、[完整中文指南](README_zh.md) 为准。Knowledge 保留既有入口，直到新发布安装验收通过，不删除其他任务的在途修改。

## 首轮验收快照与校验

以下均为本机候选，路径相对上述工作树；不是公开下载链接。

| 产物 | 路径 | SHA-256 |
| --- | --- | --- |
| 便携程序包 | `.tmp/mcp-validation/package-final-regression/cpu-memory-cleanup-v0.5.2-windows-x64.zip` | `7858C87DB07B18EBD8E1A8B2A306D36AB827516A4F3C5CC0189F739DBD42C03E` |
| Skill 指令包 | `.tmp/mcp-validation/skill-acceptance/cpu-memory-cleanup-skill.zip` | `42B81A1E729AC770F4FAADE6136B0BB78E80946B9E17AFBFF1E54A45578A9578` |
| 已隔离安装的 EXE | `.tmp/mcp-validation/installed-acceptance/cpu-memory-cleanup.exe` | `F75A3380A81F9AE69CBDBD643ECEEDF8F8545FE4FB8F265F689B9546E0CC0439` |

包是本轮实现的验收快照，后续文档修订或正式版本重打包必须重算摘要。Skill 指令包不自带运行时；配合便携程序包安装，不能声称单个指令ZIP已提供离线完整运行环境。

## 安装与调用验收条件

1. 从新目录解压便携包，使用包内 `scripts/agent-skill/install-mcp.ps1`，显式传 `-ExecutablePath` 和新的 `-InstallDirectory`。对照实际安装回执的摘要与构建身份；旧版静态目录没有MCP时必须拒绝。
2. 安装器产生 `mcp.json`，默认参数为 `["--mcp"]`。由用户或已授权宿主配置流程加入其配置，保留其他条目；安装器不自动修改全局宿主。
3. 协议客户端完成 initialize、initialized、tools/list。默认只出现 `memory_status`、`memory_targets`、`memory_result`；两次真实内存读取返回有效容量，`output_dir=null`，不创建运行记录。
4. 默认会话拒绝清理；显式 `--allow-maintenance` 会话可发现六项工具，但缺少确认或 `confirmed=false` 必须拒绝。此步骤不用真实清理验收。只有实际用户授权才可调用维护。
5. 使用产品 `scripts/agent-skill/test-mcp.py` 对实际安装EXE重复验收。维护失败须保留部分成功事实，不扩大范围或自动重试；当前协议串行，无进行中取消及跨实例互斥。
6. 正式发布后重新从实际公开附件安装，重复上述验收，并验证既有CLI入口仍在；随后 Learn 才切换 Knowledge 安装与发布链接。宿主注册须另有实际发现/调用证据，协议子进程通过不等于宿主已注册。

## 已有证据与剩余

35项测试、严格Clippy、优化构建、ZIP逐文件校验、隔离安装、真实只读和维护拒绝均通过，见 [MCP 验收](MCP验收.md)。用户随后在本对话明确授权一次真实全局整理，已通过MCP执行：536个成功、19个跳过、2个拒绝访问，整体partial，约4.5秒；同次已用物理内存约下降5.5GiB。没有自动规则、进程结束或每次运行记录落盘。该次授权不延伸到Knowledge采用或后续自动清理。

尚余：产品PR集成、新版本及公开附件发布、实际宿主注册验收、Learn采用后的Knowledge回读。本候选备齐不代表这些事项已经完成。产品维护方负责实现与发布，Learn只接入已验证入口。


## 当前0.5.3候选

已重新优化构建、打包、全新隔离安装，再次通过只读与维护拒绝协议验收。没有再执行清理。后续采用以本节新候选为准，上表为先前测试快照。

| 产物 | 相对工作树路径 | SHA-256 |
| --- | --- | --- |
| Windows便携包 | `.tmp/mcp-v053/skill-fix/fixed-portable/cpu-memory-cleanup-v0.5.3-windows-x64.zip` | `E96B84D274E20BB8B5F4F830E3D3E4E58034CC26D96E5C5D15CAAA921AEF67D6` |
| Skill指令包 | `.tmp/mcp-v053/skill-fix/fixed-package/cpu-memory-cleanup-skill.zip` | `B54DFB8AEE81ED9CD5F7296F1B9DCFCE675AC92B2264CCAEBF496D1834EE971B` |
| 隔离安装EXE | `.tmp/mcp-v053/installed/cpu-memory-cleanup.exe` | `412E3C61393338E5DC48713BB329E8505703958B7B405BA8B7FF4B7C13978606` |

发布审阅与宿主接入准备见 [0.5.3 集成验收](MCP集成验收.md)。Knowledge 正式链接须等产品合入、正式发布及公开附件安装验收完成后切换。


## 分发审阅修复

独立审阅发现原Skill ZIP缺THIRD_PARTY_NOTICES.txt，真实解压安装会在复制EXE后失败。已在本地按原包复现并保留首错与残留，不删除旧目录。修复后清单包含12个文件，安装器在创建目录前检查LICENSE和第三方声明；缺依赖拒绝时未创建目录。

使用更新后的真实Skill ZIP解压所得安装器及已验EXE，在`.tmp/mcp-v053/skill-fix/fixed-install/`实际安装成功，生成mcp.json及安装回执，并通过默认MCP发现、两次真实内存读取及维护拒绝。没有清理。上节当前0.5.3表已经换成修复后的包摘要，旧包不再作为采用候选。Rust源码与EXE未改，构建身份和EXE摘要不变。
