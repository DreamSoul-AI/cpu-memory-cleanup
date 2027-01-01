# MCP 工具接入

当前0.5.3候选开发分支新增 Rust stdio MCP，复用现有 Application 与 CLI 分派。既有 v0.5.2 Release 尚未携带此能力。以实际 --tool-info 的 mcp.transport=stdio 为准，本轮尚未发布新版本。

## 安装与宿主配置

先用 scripts/build.ps1 构建，或取得支持 MCP 的正式产品程序。在已获准备工具授权的范围内运行 scripts/agent-skill/install-mcp.ps1，传入 -ExecutablePath 指向该 EXE，-InstallDirectory 指定新的用户可写目录。

安装器核静态能力，复制程序与许可证，校验 SHA256，生成 install-receipt.json 和 mcp.json。已有安装目录会拒绝覆盖。将 mcp.json 中的 mcpServers 条目合并到支持此格式的宿主，保留原有条目。Codex 等不同配置格式使用同一个 command 和 args。安装不自动修改宿主配置。

例如 command 为 D:/Tools/CPU Memory Cleanup/mcp/cpu-memory-cleanup.exe，args 为 ["--mcp"]。真实安装路径以安装器返回为准。

客户端依次发送 initialize、notifications/initialized、tools/list、tools/call。协议为 JSON-RPC 2.0 UTF-8 换行消息，stdout 只输出协议，响应主动 flush，stdin EOF 后退出。支持 2024-11-05、2025-03-26、2025-06-18、2025-11-25。未知协议回复本服务支持的 2025-11-25，由客户端判断兼容性。完整报告在 content 与 structuredContent 返回，工具业务失败使用 isError。

## 能力和执行边界

默认公开 memory_status、memory_targets、memory_result。前两项真实读取，最后一项只读用户已经保存的结果。普通调用不创建运行记录。

本次有维护授权时，宿主 args 可显式加 --allow-maintenance，额外公开 memory_cleanup、memory_process_cleanup、memory_batch_cleanup。每次调用还要求 confirmed=true。确认参数本身不等于用户授权。PID、创建身份、批次保护及权限校验复用现有业务实现，拒绝未知参数，不允许从只读会话扩大范围。

当前请求串行处理，不实现 MCP 进行中取消、后台自动规则或跨实例互斥。维护可能阻塞本会话后续读取。网页已有调度继续使用其原入口。后续并发与取消须另行设计。本轮真实维护未执行。

## 验收

用 Python 运行 scripts/agent-skill/test-mcp.py，并传实际 EXE 绝对路径。Python 仅为开发协议客户端，安装后的服务运行使用 Rust EXE。

脚本测试初始化顺序、发现、真实内存读取、重复调用、无记录返回、未知方法、参数校验、默认维护拒绝以及维护模式确认缺失/false拒绝。不会发送 confirmed=true。

本轮独立子进程协议客户端和隔离安装副本均已实际验收。当前聊天宿主的全局 MCP 配置未修改，不能将协议验收称为宿主注册成功。

## 分发依据

产品仓维护源码、指令、安装与验收。Knowledge 只保留产品安装和发布链接，沿原 Learn 单一采用流程交完整候选。新版本正式发布前不把候选描述为已发布。

- [stdio 规范](https://modelcontextprotocol.io/specification/2025-11-25/basic/transports)
- [生命周期](https://modelcontextprotocol.io/specification/2025-11-25/basic/lifecycle)
- [工具发现与调用](https://modelcontextprotocol.io/specification/2025-11-25/server/tools)
