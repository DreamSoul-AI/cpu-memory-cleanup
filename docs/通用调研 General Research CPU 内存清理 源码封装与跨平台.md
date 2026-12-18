# 源码封装与跨平台

[返回总览](<通用调研 General Research CPU 内存清理.md>)

章节编号沿用整理前编号，跨专题章节从[调研总览](<通用调研 General Research CPU 内存清理.md#原章节定位>)定位。

## 十二、同类源码与包分发方案
### （一）问题与研究范围
2026年10月30日补查，回答同类项目怎样组织能力、CLI 与界面，以及本项目怎样便于其他程序和 Agent 复用。原调研已包含360产品、Mem Reduct 和 System Informer 的机制分析，本章补充此前不足的库与外层接入比较，不将“没有竞品”作为发布理由。

本次定向读取两个公开仓库的固定提交及相关入口，没有构建或执行外部程序，没有验证其性能、完整调用链、安全性或实际安装体验。没有穷尽 GitHub 或 PyPI，不能据此声称不存在同类 Python 包。源码只作理解与设计参考，没有复制代码，也未完成各项目完整许可证链审查。

### （二）同类实现与源码依据
| **项目与固定版本** | **实际阅读范围与发现** | **对本项目的意义** |
| --- | --- | --- |
| [Mem Reduct](https://github.com/henrypp/memreduct/blob/04402de8b6a8ff9d1c5517c675d87c346655323c/src/main.c#L270) | 沿用第十一章固定提交与阅读范围，原调研已经分析动作和自动筛选。此次没有重新审查全部源码 | 已有同类产品，清理机制本身不是独有能力，不用再次阅读冒充新发现 |
| [System Informer](https://github.com/winsiderss/systeminformer/blob/2e1349b065e5cf187db390697062fc95c846de33/SystemInformer/memlists.c#L196) | 沿用既有系统调用与包装证据，是系统工具中的维护能力对照 | 帮助解释接口，不直接作为本项目包分发模板 |
| [WinMemoryCleaner](https://github.com/IgorMundstein/WinMemoryCleaner/tree/a19f25719c9b9a58a0acea99cb8adb4737d2d318) | 读取 README、工程元数据、App装配、IMemoryService、ComputerService、MainViewModel 与 Memory模型。界面命令通过服务执行，服务按内存区域分别记录处理信息 | 借鉴交互与能力分离、忙碌反馈和动作后重新读取，不照搬托盘、计划清理、优先级或服务能力 |
| [WinMemClean](https://github.com/nusu-github/WinMemClean/tree/36729828ed032b6fd6dc08b0c0788a125f9bd28d) | 读取 README、workspace配置、core/lib.rs、CLI/main.rs和privilege.rs。workspace将core、CLI、service及bindings生成分开，CLI直接引用核心库 | 明确存在“核心库＋CLI”的同类源码组织。当前 Python 包与 CLI 方向有参考依据，不需要为了 Tool 再造执行器 |

#### 1. 界面、动作与结果的关系
[WinMemoryCleaner MainViewModel 的 Optimize](https://github.com/IgorMundstein/WinMemoryCleaner/blob/a19f25719c9b9a58a0acea99cb8adb4737d2d318/src/ViewModel/MainViewModel.cs#L1749) 在锁内设置忙碌状态、保存前置可用量、调用服务，再更新内存信息。[ComputerService.Optimize](https://github.com/IgorMundstein/WinMemoryCleaner/blob/a19f25719c9b9a58a0acea99cb8adb4737d2d318/src/Service/ComputerService.cs#L147) 按选中的区域执行并收集信息或错误。以上证明职责与呈现路径，不能证明执行没有代价。

该 ViewModel 在通知中对前后可用量取绝对差。对本项目不采用这一结果表达：可用量减少必须保留负方向，增加、减少与不变分别解释，不把任意波动都显示为“释放”。本项目已有带方向差额与独立结果区，继续保留，不为模仿外观改写事实。

#### 2. 核心库与 CLI 的关系
[WinMemClean core/lib.rs](https://github.com/nusu-github/WinMemClean/blob/36729828ed032b6fd6dc08b0c0788a125f9bd28d/crates/winmemclean-core/src/lib.rs#L361) 的 `optimize_with_options` 读取 before，逐区域保存结果，再读取 after，返回结构化 OptimizationReport。[CLI入口](https://github.com/nusu-github/WinMemClean/blob/36729828ed032b6fd6dc08b0c0788a125f9bd28d/crates/winmemclean-cli/src/main.rs#L15) 从 core 引入快照、选项和动作函数，负责命令参数与输出。该证据支持库拥有能力、CLI消费结果的划分，不代表已经提供本项目采用的 JSON Tool 合同。

同一核心 [WorkingSet 分支](https://github.com/nusu-github/WinMemClean/blob/36729828ed032b6fd6dc08b0c0788a125f9bd28d/crates/winmemclean-core/src/lib.rs#L443) 在存在排除项时走进程工作集路线，否则走 EmptyWorkingSets。由此不能把“有排除名单”直接移植到本项目的全局工作集方式。本轮据此采用独立逐进程批次及保护规则，全局方式仍不能排除对象，具体采用状态见第十三章。

### （三）采用方向与分发方式
```mermaid
flowchart TD
    CORE[一个能力包与结果合同] --> CLI[CLI参数与JSON工具入口]
    CORE --> UI[桌面按钮与结果展示]
    CORE --> PY[其他同进程程序直接调用]
    DIST[版本化安装产物] --> CORE
    GUIDE[Knowledge安装与调用说明] --> DIST
    GUIDE --> CLI
```

当前判断：继续采用现有 Package、CLI、前端并列复用结构，发布价值是容易安装、结果可解释和可被程序调用，不是宣称内存机制创新。没有竞品不是发布前提，有开源实现也不代表可直接替代本项目的包合同、记录回看或授权边界。

Knowledge 本地 README 与通知工具指南只证明该仓库能承载独立工具与文档，不证明已有统一 Tool 注册协议。建议 Knowledge 维护安装来源、版本和调用指引，必要时放薄入口，产品源码与测试继续留在本仓库，避免两个副本分别维护。具体Agent宿主没有确定前不增加MCP或宿主专有安装器。本地网页HTTP服务是当前已采用的产品入口，不等于跨机器Agent服务。

0.2.0的MIT许可、项目地址和预览分发已在本次源码补查之后完成，GitHub Release包含wheel、源码包和校验文件，实际结果见 [发布运行记录](<记录 Records/运行记录 Run Record/2026-10-30 MIT 与 GitHub Release.md>)。这完成了原先的分发准备建议，不证明清理效果或宿主接入。PyPI未发布，包名可用性及上传权限没有核验。后续采用判断以第十三章和当前开发计划为准，旧发布状态不能代表本地新增能力。

本章结论进入 [当前开发计划](<开发计划 Development Plan CPU 内存清理.md#二下一步开发任务>)。本次阅读支持职责与分发选择，不支持真实清理收益、自动化干预有效性或多平台兼容性。

### （四）清理功能与使用体验的源码差异
本节当前比较已于2026年10月31日更新，保留固定源码证据。关注有实际用途的清理范围与使用体验。复读本章固定提交的 WinMemoryCleaner ComputerService（含OptimizeWorkingSet）、MainViewModel，WinMemClean core/lib.rs、process.rs、nt.rs及CLI入口，并对照本项目WindowsBackend、ActionRequest、包公共入口和桌面。原先“结果报告为主”的建议被本节取代，其过程保留在日期开发记录。以下为源码分析与方案建议，未运行外部程序或实机实验。

| **维度** | **同类源码怎么做** | **我们目前怎样** | **下一轮采用判断** |
| --- | --- | --- | --- |
| 清理范围 | 两个项目都在存在排除名单时改为枚举进程、逐个整理工作集；没有排除项则可走全局路线 | memory_cleanup保留全局；Package、CLI与正式网页支持明确身份批次和路径/实例保护 | 已采用用户选择的固定目标，逐项验证和记录；不持续全机遍历或自动选择高占用对象 |
| 清理区域 | WinMemClean的MemoryArea覆盖工作集、Standby、文件缓存等，调用由nt.rs分开；WinMemoryCleaner同样按区域执行 | 系统接入已有working-set和standby；网页将后者置于高级手动系统范围 | 不把已有Standby当成未实现的新功能，不将更多区域或一键全部清理作为优先目标 |
| 自动化 | WinMemClean有冷却、压力与低优先级Standby条件；WinMemoryCleaner有定时和低内存触发 | 可见网页持续轻量显示；独立确认才启用默认关闭的定时或持续压力整理规则 | 采用可配置持续窗口、冷却、固定保护快照与显式停止，不照搬竞品阈值；当前只有合成验证 |
| 使用体验 | ViewModel以忙碌状态阻止重入，清理后更新内存和通知；排除列表用于表达用户不想处理哪些对象 | 已有绿色按钮、范围选择、逐项结果、保护设置与规则状态 | 当前主入口为localhost网页，旧桌面兼容保留，不引入CPU诊断前置步骤 |
| 结果解释 | before/after与区域结果集中返回，界面据此通知 | 已有RunReport和动作记录，部分差额在桌面计算，轻量流程仍输出通用诊断 | 结果统一作为定向功能配套，不再独占下一轮主线 |

#### 1. 为什么范围控制需要不同实现
[WinMemoryCleaner OptimizeWorkingSet](https://github.com/IgorMundstein/WinMemoryCleaner/blob/a19f25719c9b9a58a0acea99cb8adb4737d2d318/src/Service/ComputerService.cs#L710) 在排除名单不为空时筛选进程并调用EmptyWorkingSet，否则走系统工作集命令。[WinMemClean process.rs](https://github.com/nusu-github/WinMemClean/blob/36729828ed032b6fd6dc08b0c0788a125f9bd28d/crates/winmemclean-core/src/process.rs#L61) 同样枚举、排除、OpenProcess、EmptyWorkingSet，其OpenProcess/EmptyWorkingSet路径见133行起。本项目不能继续调用全局NT命令，再在界面画一个排除列表，就宣称已保护应用。

Microsoft [EmptyWorkingSet](https://learn.microsoft.com/en-us/windows/win32/api/psapi/nf-psapi-emptyworkingset) 明确针对指定进程的工作集，句柄需要查询权限及PROCESS_SET_QUOTA。它改变驻留，不是结束进程或释放其业务对象。官方资料本次定向核对参数、权限及返回值，未调用API。能否打开具体目标、实际回收量和后续恢复成本仍未验证。

同类逐进程实现按名称排除，且部分访问拒绝被忽略。因此不能把其成功返回直接解释为所有进程均已整理。本项目只借鉴“范围决定调用路径”，不复制其名字匹配、静默忽略或全机批量处理逻辑。

#### 2. 推荐的最小功能增量
已采用的基础增量保留现有默认全局工作集按钮，提供独立、明确的可选动作：“只整理选中的进程”。选择与展示使用名称及稳定身份，执行前核对目标，调用一次目标工作集整理。一个程序可能有多个进程，首版必须明确只处理选中的进程，不声称覆盖整个应用组，也不承诺零共享页影响或完全不卡顿。

这与同类排除名单不是完全相同的功能，而是从其范围控制机制推导的更小增量：由用户决定处理谁，本轮再扩展固定批次、同一程序文件分组与保护；文件组不能代表整个多程序应用。首次使用不要求配置清单。目标列表按需读取，不在主窗口持续枚举或排名，不根据内存大小自动选择执行对象。

此能力已在当前开发工作区按独立process合同实现并完成离线验证，未包含在已发布v0.2.0中，真实效果仍未知。旧system合同保留，新目标由PID与创建身份绑定，新process记录采用schema2，不得将旧system事实改名冒充进程能力。Package拥有执行逻辑，CLI与桌面只作适配。仅用合成进程和假DLL验证，真实采样与清理另行授权。

#### 3. 选择依据与限制
定向整理用于目标范围控制，是否适合作为更快的默认方式仍待第十六章的比较，不保证比全局方式释放更多内存或更快。确定性规则已按第十三章采用，系统文件缓存现列为新增比较候选，其他缓存区域、原生托盘和进一步宿主分发仍后置。若后续设计发现进程身份或权限不能可靠落实，停在方案评审，不退回只改报表并声称已完成清理功能。

## 二十一、安装封装与跨平台首轮判断
当前采用NSIS3.11当前用户安装候选，继续复用网页与可选WebView外壳，安装器本身不等同原生窗口。编译器摘要及安装实测证据见运行记录，工具不加入全局PATH。

| 平台 | 读取与目标发现 | 主动整理 | 当前验证条件 |
| --- | --- | --- | --- |
| Windows x64 | 已实现真实读取与身份发现 | 默认工作集串行核验 | 已发布便携版，本轮另验证安装器与自有负载CLI |
| Linux | /proc/meminfo及/proc进程信息只读接入 | 未采用，不能复用Win32工作集接口 | Ubuntu WSL原生编译及真实读取，非独立桌面验收 |
| macOS | 已接入原生sysctl/Mach容量和libproc进程身份，提交指标留空 | 尚无本项目验证过的跨应用方案 | 托管macOS 15.8.2 arm64产品CLI、HTTP、真实页面渲染、解压包与停止通过；未验收普通桌面或维护 |

Linux采用MemAvailable而非MemFree估算可用容量，Committed_AS可能高于CommitLimit，不能因超过就当作无效值或硬性上限。目标工作集取VmRSS，没有该字段时保留未知，不补零。进程身份结合boot_id和starttime，读取前后核对启动tick。读取支持与维护支持分别呈现。

直接依据：[Linux内核/proc文档](https://www.kernel.org/doc/html/v6.11/filesystems/proc.html)、[process_madvise手册](https://www.man7.org/linux/man-pages/man2/process_madvise.2.html)、[Apple host_statistics64](https://developer.apple.com/documentation/kernel/1502863-host_statistics64)、[NSIS固定包发布页及摘要](https://sourceforge.net/projects/nsis/files/NSIS%203/3.11/nsis-3.11.zip/download)。Linux跨进程回收建议需核对ptrace和CAP_SYS_NICE等权限，本轮不使用该机制或以root身份默认清理。

独立窗口已采用Wry/Tao可选原型，有真实WebView只读、重复实例及安装证据，窗口可见页面与真实按钮旅程已补齐，前台聚焦和长期占用未验证。MCP仍为条件项，已有CLI已可被Codex直接调用。

### （一）独立窗口选型与实际依赖

固定Wry 0.57.1与Tao 0.37.2，分别负责系统WebView与窗口事件，未引入整套Tauri应用框架。Tauri官方Windows前置依赖为MSVC C++工具及WebView2；本机有后者，但未检出前者。本轮实际证明Wry/Tao可用现有GNU工具链构建，不以这个结果承诺Tauri官方GNU支持。[Tauri前置依赖](https://v2.tauri.app/start/prerequisites/)、[Wry维护方说明](https://github.com/tauri-apps/wry/tree/wry-v0.57.1)、[Tao维护方](https://github.com/tauri-apps/tao)

GNU构建需要可用的汇编器及其运行依赖，当前使用项目临时目录中的MSYS2 binutils，不要求全局安装Visual Studio。GNU窗口EXE还需WebView2Loader.dll，不能只复制EXE。窗口已有真实WebView只读及关闭证据，视觉品质、前台聚焦和长期资源占用尚未据此验收。WebView2运行时与加载器、Rust库依赖的许可分别核对；新依赖Tao为Apache-2.0，Wry为MIT或Apache-2.0，不改变本项目自有代码MIT。本轮不新增Release，完整传递依赖及加载器再分发通知仍是发布前事项。

### （二）macOS指标合同不能先补零

Apple公开的host_statistics64与XNU vm_statistics64提供空闲、活跃、非活跃、wired及压缩等分页统计；页数还需结合实际页大小。非活跃页不等于当前空闲，也不能把压缩页直接当成Windows工作集。本项目现有Memory要求提交量与上限两个整数，macOS接入前应允许指标不适用，并在界面明确单位与含义，不以0填补不存在的Windows等价量。[Apple接口入口](https://developer.apple.com/documentation/kernel/1502863-host_statistics64)、[XNU统计字段](https://github.com/apple-oss-distributions/xnu/blob/main/osfmk/mach/vm_statistics.h)、[XNU host实现](https://github.com/apple-oss-distributions/xnu/blob/main/osfmk/kern/host.c)

以上为API文档与公开源码阅读，不是macOS实测或现有适配实现。已取得用户授权，可新增只读macOS工作流并push当前分支运行，不合并、不发布、不整理共享runner进程。标准托管runner可提供目标架构原生证据，但不替代普通用户桌面与签名体验。[GitHub runner规格](https://docs.github.com/en/actions/reference/runners/github-hosted-runners)

macOS已取得[真实产品只读证据](<记录 Records/运行记录 Run Record/2026-11-05 macOS产品只读验收.md>)，原生容量、进程身份、CLI、HTTP、页面渲染和解压包启动通过。判定以真实字段、目标身份和接口结果为依据，不以云端工作流整体通过代替产品通过。

Mac当前实现通过固定libc定义调用sysctl、host_statistics64及libproc，不每次读取都启动系统命令。可用量明确采用free+inactive页估算，按实际页大小转换；压缩驻留单列，不把压缩前逻辑页数当驻留量。Mach返回的字段数量可能属于较早结构修订，仅读取实际提供的字段，host send right在作用域结束释放。

目标身份使用libproc原生启动秒和微秒，组装RSS及路径前后再次核对身份；只读列表保留不可访问项的限制，不将路径缺失补造为已知。依据为[Apple进程信息头](https://github.com/apple-oss-distributions/xnu/blob/main/bsd/sys/proc_info.h)与固定libc 0.2.191的Apple绑定；使用API定义，没有复制Apple内核实现。产品层维护能力仍关闭。
