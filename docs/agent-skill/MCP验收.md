# MCP 工具化验收

## 实现与基线

从 origin/dev c9857a7 建立独立分支 codex/mcp-agent-tool，保留原工作区在途内容。原 Rust 业务层已有真实 Win32 后端，新增 stdio MCP 适配复用 CLI 分派。未重做此前静态矩阵。

新增 --mcp 默认只读会话、--allow-maintenance 显式开放、逐次 confirmed=true 及参数校验。已有包构建加入 MCP 安装器与说明。实际打包暴露 EXE 复制后的短时共享锁，加入仅针对分享/锁冲突的有限等待，并在可读句柄上缓存源摘要再比较 ZIP。

## 实际验收

- 严格 Clippy all-targets 通过
- cargo test --lib --test '*' --locked 共35项通过。既有维护测试使用合成系统
- Rust 优化构建完成，构建身份84a0d5514ff53ee7
- 独立子进程客户端可初始化、收到三个只读工具、重复真实读取内存
- 默认会话拒绝维护工具。显式维护会话列六项，确认缺失和false均被拒绝，没有派发清理
- 同一会话未知参数/方法返回协议错误，后续ping与真实只读仍可继续
- 便携包解压，使用包内安装器安装到新隔离目录，实际 EXE 再跑上述验收通过
- 验收真实总内存50586136576 bytes，最后一次可用9176252416 bytes，仅代表读取时刻
- 旧正式版0.5.2因缺少 MCP 静态能力被安装器明确拒绝，未创建安装目录
- 最终便携包流式压缩回归通过，ZIP 内文件逐项摘要一致
- 结果completion=success、action=null、output_dir=null，无每次调用运行文件

原始证据保存在本工作树 .tmp/mcp-validation/acceptance.json、host-config.json，以及 installed-acceptance/install-receipt.json。本机独立安装入口是同目录 installed-acceptance/cpu-memory-cleanup.exe，使用参数 --mcp；身份与摘要按安装回执核对。便携候选在 portable-acceptance/，Skill 指令包在 skill-acceptance/。

## 交付范围

产品安装与调用说明见 [MCP 接入](MCP.md)，共享采用交接见 [Knowledge 采用候选](Knowledge采用候选.md)。产品源程序仍在本仓，不复制到 Knowledge。未注册当前用户聊天宿主全局 MCP 配置，未更新官方 Release 或把候选说成正式发布。开发构建显示源码版本0.5.2，需结合实际构建身份识别；旧0.5.2发布文件没有MCP入口。

MCP 请求当前串行，无进行中取消或跨实例互斥。维护与网页/其他Agent仍须协调。此次没有运行真实清理、停止其他进程或调整防护。


## 后续增量

用户随后明确授权一次真实全局整理，首轮构建通过MCP执行，536成功、19跳过、2访问拒绝，整体partial；约4.5秒，同次物理已用量约下降5.5GiB。该读数是瞬时差，不保证长期不卡顿。未创建运行文件。

当前0.5.3候选的构建与只读安装验收已另行完成，见 [0.5.3 集成验收](MCP集成验收.md)。前文“未运行真实清理”仅指最初只读验收阶段，不覆盖后续获准的一次测试。当前构建未重复真实清理。
