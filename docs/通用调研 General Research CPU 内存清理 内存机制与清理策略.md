# 内存机制与清理策略

[返回总览](<通用调研 General Research CPU 内存清理.md>)

章节编号沿用整理前编号，跨专题章节从[调研总览](<通用调研 General Research CPU 内存清理.md#原章节定位>)定位。

## 四、内存清理的对象、方法与代价
### （一）指标与机制
`PhysicalAvailable` 为可立即复用的 standby、free、zero 页之和。`CommitTotal` 在提交时变化，驻留与提交分开。容量字段按页大小换算，复合系统缓存不能重复相加。[Microsoft 指标定义](https://learn.microsoft.com/en-us/windows/win32/api/psapi/ns-psapi-performance_information)

工作集描述当前驻留的可分页页。共享页面不能跨进程简单求和。移出工作集后的页面可能继续缓存在 RAM，脏页在复用前要回写。重新访问是否需要读盘取决于页面状态。[Microsoft 工作集说明](https://learn.microsoft.com/en-us/windows/win32/memory/working-set)

| **路线** | **公开契约与操作范围** | **代价及采用条件** |
| --- | --- | --- |
| PSAPI/PDH 只读观察 | 读取主机容量与速率，可作为只读观察路线 | 有采样时差与读取缺口，不提供工具所有权 |
| `EmptyWorkingSet` | 有公开文档，指定进程句柄需要查询权限与 `PROCESS_SET_QUOTA` | 是独立的逐进程路线，不能用它证明全局 NT 命令的权限或支持范围。本项目已有显式目标整理，当前采用判断见第十六章 |
| 全局内存列表命令 | 可见实现使用类80及命令2、4，需要按构建和特权验证 | 对整个系统页面列表生效，没有业务进程排除保证，当前为显式全局后端，其速度与收益仍待比较 |
| 宿主正常释放连接 | 根据业务引用和正常关闭契约回收工具 | 需要宿主证据及接口，不由 Windows 内存列表代替 |

`NtSetSystemInformation` 函数本身存在 Microsoft 官方说明。该说明没有给出 `SystemMemoryListInformation=80`、命令2和4的稳定支持契约，因此准确边界是“函数有文档，当前内存列表信息类与命令不具备该页给出的 SDK 支持保证”。不能笼统称整个函数完全未文档化，也不能将代码注释中的“publicly documented commands”作为 ABI 依据。[函数说明](https://learn.microsoft.com/en-us/windows/win32/sysinfo/ntsetsysteminformation)、[逐进程接口](https://learn.microsoft.com/en-us/windows/win32/api/psapi/nf-psapi-emptyworkingset)
### （二）应用释放与页面维护的差异
应用知道对象、任务和缓存是否还会使用。释放应用对象后，分配器可能保留内存池，因此系统提交量不保证立即下降。持有者调用 `VirtualFree(MEM_DECOMMIT)` 可明确把指定已提交页面变回保留状态，原数据丢失，访问前需重新提交。它不是外部工具扫描到一个 PID 后就能安全替应用执行的通用清理。[VirtualFree](https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-virtualfree)

以下是依据 Microsoft 页面状态说明绘制的分析示意，表示保留内容页从所有工作集移出后的典型简化路径。共享页仅从一个工作集移出时，可能仍驻留在其它工作集。箭头是状态变化，不是独立进程，也不代表 360 内部调用：

```mermaid
flowchart LR
    WS[工作集内的可分页页] -->|裁剪干净页| SB[Standby 缓存]
    WS -->|裁剪脏页| MD[Modified 脏页]
    MD -->|写回后可复用| SB
    SB -->|尚在 RAM 时重新引用：软缺页| WS
    SB -->|被复用或清除| RE[可用于其它需求的物理页]
    BK[后备存储] -->|需要后备存储内容时读入：硬缺页| WS
```

`Available` 已包括 Standby、Free 和 Zero。修剪会改变驻留状态，提交与地址空间另有状态体系，不能叠画为“释放同一种内存”。Standby 转成 Free 时，可用内存通常不会按 Free 的增量同幅增加。Modified 写回会产生 I/O，之后重新访问也可能付出缺页成本。[工作集](https://learn.microsoft.com/en-us/windows/win32/memory/working-set)、[容量口径](https://learn.microsoft.com/en-us/windows/win32/api/psapi/ns-psapi-performance_information)
### （三）权限与并发
`AdjustTokenPrivileges` 只能调整令牌已持有的特权，BOOL 非零仍须检查 `ERROR_NOT_ALL_ASSIGNED`，原状态可通过 `PreviousState` 保存并恢复。[官方返回与恢复语义](https://learn.microsoft.com/en-us/windows/win32/api/securitybaseapi/nf-securitybaseapi-adjusttokenprivileges)

该权限语义要求在启用失败时停止动作，临时调整后核对原状态，恢复结果与动作结果分别保留。互斥还需明确进程、用户会话与跨会话范围，不能从某个命名空间推定已经覆盖全部实例。[对象命名空间](https://learn.microsoft.com/en-us/windows/win32/termserv/kernel-object-namespaces)、[CreateMutexW](https://learn.microsoft.com/en-us/windows/win32/api/synchapi/nf-synchapi-createmutexw)。具体实现和验证状态由代码结构设计及测试规范维护。
### （四）计数器、因果与收益
PDH 速率通常需要至少两次采集，首拍未知不能补0，记录实际间隔。进程实例名可能变化，当前逐进程 CPU 比较使用 PID 与创建时间，名称用于展示。[采集流程](https://learn.microsoft.com/en-us/windows/win32/perfctrs/collecting-performance-data)

`Page Reads/sec` 为满足硬缺页的读操作数，`Pages Input/sec` 为读入页数。全盘读写还包含普通文件及程序活动，无法单独归因到清理。旧比较器的0.5 GiB、1.5倍和绝对底数均是本项目提案，不是 Windows 的普适性能阈值。[计数器定义](https://learn.microsoft.com/en-us/biztalk/technical-guides/system-level-bottlenecks)、[磁盘计数器定义](https://learn.microsoft.com/en-us/previous-versions/aa394308(v=vs.85))

收益验证应采用同负载 A/A 噪声参照、分机制 A/B、恢复窗口及应用吞吐/延迟，保留每次动作与窗口完整性。仅 standby→free、瞬时容量变高、或全盘 I/O 变化均不足以证明加速。未测业务指标时结论收窄到主机侧观察。

### （五）本项目绿色按钮如何改变内存显示
2026年10月27日针对合并提交 `fe12a73` 读取桌面交互、功能协调及 Windows 接入的相关源码，并重新阅读 Microsoft 的工作集、容量字段和系统信息设置接口正文。以下区分源码行为与机制解释，没有执行真实清理或验证当前主机收益。

当前桌面固定提交 `working-set` 请求。功能层先准备记录，检查能力、权限与互斥，读取清理前快照并保存意图。Windows 接入在当前令牌持有条件满足时临时启用所需特权，向 `NtSetSystemInformation` 传入信息类 `80` 和命令 `2`，至多调用一次，然后恢复并核对原特权状态。功能层保存动作结果，安全上下文确认后读取清理后快照并完成收尾。源码定位为 `interaction/desktop.py` 的 `maintain`、`application/core.py` 的 `maintain` 和 `system/platforms/windows.py` 的 `_Operation.perform_once`，均相对于 `src/cpu_memory_cleanup/`。这些是当前程序的调用事实，类与命令的兼容性仍需按操作系统构建验证。[接口文档及支持范围](https://learn.microsoft.com/en-us/windows/win32/sysinfo/ntsetsysteminformation)

```mermaid
flowchart TD
    CLICK["点击绿色按钮"] --> ADMIT["记录、权限与互斥准入"]
    ADMIT --> BEFORE["清理前快照与动作意图"]
    BEFORE --> CALL["一次系统工作集整理请求"]
    CALL --> RESTORE["确认调用结果并恢复权限"]
    RESTORE --> SAFE{"安全上下文已确认？"}
    SAFE -->|是| AFTER["清理后快照、记录与结果展示"]
    SAFE -->|否| UNKNOWN["保留动作事实，阻断新操作"]
    CALL -.机制解释.-> PAGES["部分页面退出工作集"]
    PAGES --> CACHE["页面可能仍缓存在 RAM，脏页需写回后复用"]
    CACHE --> REUSE["再次访问时重新进入工作集，必要时从后备存储读入"]
```

页面变化是工作集机制的简化解释，不表示当前调用必然裁剪全部页面或产生固定容量变化。应用的逻辑分配与驻留分别管理，工作集裁剪不能证明应用已释放对象或提交量。再次访问可能发生软缺页或需要读后备存储的硬缺页，响应可能受影响。[工作集与缺页机制](https://learn.microsoft.com/en-us/windows/win32/memory/working-set)

| **用户看到的现象** | **机制解释** | **结论边界** |
| --- | --- | --- |
| 占用下降、可用量增加 | 显示按 `(PhysicalTotal − PhysicalAvailable) / PhysicalTotal` 计算，页面状态和并发系统活动都会改变数值 | 瞬时差额不能全部归因于工具或称为永久释放量 |
| 提交量基本不变 | 驻留改变后，应用仍可持有逻辑分配 | 不能据此认定失败，也不能声称回收了应用泄漏 |
| 随后占用回升 | 页面被再次访问或程序产生新分配 | 不能只因回升判定失败，不自动反复清理来维持低占用 |
| 调用成功但数值变化小 | 成功返回与容量收益分别判断 | 如实显示前后值，不补造释放量 |
| 清理后短时变慢 | 页面重新装入、写回或并发负载是候选原因 | 没有缺页和任务测量时不作因果定案 |

`PhysicalAvailable` 包含 Standby、Free 和 Zero，转入 Standby 的页面仍可能保有内容且计入可用量。因此界面上的占用减少不能理解为内容消失。[容量字段定义](https://learn.microsoft.com/en-us/windows/win32/api/psapi/ns-psapi-performance_information)

桌面独立使用 `GetPerformanceInfo` 只读刷新，并在读数间缓动。动作结果使用记录中的前后快照，动画值不进入记录，实时变化本身不能证明清理成功。360 是产品对照，软件小助手已取得局部静态工作集路径，但用户当前按钮的实际调用与动效关系仍未确认，本项目的 NT 路线不能用作 360 实现的证据。交互反馈与验收安排见 [产品反馈决策记录](<记录 Records/开发记录 Development Record/2026-10-30 阶段完成与计划整理.md#四实现机制与用户反馈的对应>)。

## 五、现有工具与可见实现比较
### （一）按同一任务比较
| **对象** | **主路径与接口可见性** | **可借鉴内容** | **采用限制** |
| --- | --- | --- | --- |
| Windows 自身内存管理 | 根据页面访问与压力管理工作集和缓存，机制文档公开 | 保留正常管理作为对照，先确认是否真有压力 | 无需默认增加定时清空操作 |
| 360 安全卫士 PC | 监测、分类、选择运行软件、启动管理，具体底层未公开 | 产品闭环、作用对象、记录与恢复呈现 | 不推断同一清页 API，不直接复制关闭/系统设置功能 |
| Mem Reduct | 固定源码可见多种页面维护动作及自动选择规则 | 机制分开、按选项调用、记录调用失败状态 | NT 路线须独立核验，不复制自动或高权限路径 |
| System Informer | 固定源码将工作集、Modified、Standby等作为独立操作 | 原始状态码与不同动作边界 | 不照搬服务提权回退，工具实现不等于稳定系统契约 |
| 应用自身生命周期 | 正常退出、缓存释放、冻结/丢弃等由持有者协调 | 业务状态、所有权和可恢复性 | 接口与版本逐应用核查，不能由外部低 CPU 推断 |

本表比较职责和技术路径，不对未经同机同负载实测的产品排列性能名次。
### （二）开源程序大概怎样做
Mem Reduct 在 `_app_memoryclean` 中先按清理选项和运行模式筛选，再分别准备信息结构或枚举值，调用对应系统接口并处理状态。工作集、文件缓存、Modified、Standby、低优先级 Standby 和内存合并是独立分支。其自动模式默认剔除源码标记易产生停顿的 Standby/Modified 动作，用户可通过 `IsAllowStandbyListCleanup` 显式允许，不把所有选项无条件打包。实际阅读定位为固定提交 `04402de` 的315至319、390至466行。[源码](https://github.com/henrypp/memreduct/blob/04402de8b6a8ff9d1c5517c675d87c346655323c/src/main.c#L315)

System Informer 用统一的小函数传入不同内存列表命令，封装工作集、Modified、Standby和低优先级 Standby，分别呈现 NTSTATUS。其源码还包含提权服务回退，本项目不采用。实际阅读定位为提交 `2e1349b` 的196至299行。[源码](https://github.com/winsiderss/systeminformer/blob/2e1349b065e5cf187db390697062fc95c846de33/SystemInformer/memlists.c#L196)

这些源码解释了常见“内存整理”工具如何落到系统调用，但不能证明 360 采用相同实现。依照产品资料，本项目先把“减少后台工作”“持有者释放”“改变页面驻留”建成不同的诊断与方案类型，再决定是否有足够能力执行。

## 十三、范围、方法与常驻的采用判断
当前已完成正式网页、批次保护、方式与规则的工程实现及受控验证，并有本机全局工作集基本旅程证据。以下维护已采用范围，底层候选的当前比较与默认策略选型统一见第十六章。基本调用成功不等于性能、恢复代价或完整平台矩阵已验收。

复用第十二章固定提交的WinMemoryCleaner OptimizeWorkingSet与WinMemClean核心：有排除时逐进程处理，没有排除时可能全局处理。WinMemClean CLI自动模式默认筛除完整 Standby 和 Modified，不能泛化为所有模式或其他项目的默认行为。本项目采用显式目标批次与路径保护，不复制名称排除、静默跳过或清理阈值，也未运行竞品。

| 候选 | 本轮判断 | 原因与证据边界 |
| --- | --- | --- |
| 工作集 | 保留当前默认及已实现目标批次，默认选型待比较 | 复用既有EmptyWorkingSet与全局后端，驻留变化不等于对象释放 |
| Standby | 仅保留系统范围的明确高级手动入口 | 现有后端已实现；不能提供进程排除，也不作为自动规则动作 |
| 系统文件缓存 | 首个新增比较候选，尚未实现 | 先核对公开接口和单项证据，详见第十六章，不直接加入默认按钮 |
| Modified、低优先级Standby、合并页及其他缓存刷新 | 后置，不新增默认调用 | 当前没有本机恢复代价与速度收益证据，不复制同类整套默认掩码 |
| 应用归组 | 同一完整程序文件路径组 | 官方QueryFullProcessImageNameW给出句柄对应映像路径；路径不能证明整个应用组或发布者，不按同名及父子关系猜测 |
| 规则自动化 | 默认关闭，先合成信号验证 | 定时与持续压力用于触发而非收益判定；只使用受保护的目标快照，不自动全局清页 |
| 托盘与通知 | 原型保留后置，本轮采用显式本地网页服务生命周期 | Shell_NotifyIconW的机制阅读不等于原型已完成验收，不以桌面Computer Use占用输入设备 |

本次读取Microsoft [QueryFullProcessImageNameW](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-queryfullprocessimagenamew)的路径、权限和返回值，以及[Shell_NotifyIconW](https://learn.microsoft.com/en-us/windows/win32/api/shellapi/nf-shellapi-shell_notifyiconw)的图标生命周期与返回值。未调用真实接口。界面归组与调度方案是本项目设计推导，不是Microsoft推荐策略。跨应用AI研究与Linux仍不纳入当前工程。

工程采用情况见 [本轮开发记录](<记录 Records/开发记录 Development Record/2026-10-31 正式网页与范围规则.md>)，实际受控执行见 [本轮运行记录](<记录 Records/运行记录 Run Record/2026-10-31 正式网页与范围规则.md>)。未运行竞品、真实系统采样或清理，不能比较实际性能。

### 本机机制验证的证据边界
2026年10月31日，经用户授权从正式网页执行一次系统工作集整理，原生返回0、权限恢复；同一运行的系统可用量从17,542,221,824增至24,391,077,888 bytes（约16.34→22.72 GiB）。这支持当前机器上正式调用链能够执行和保存原始事实，不能把并发变化全部归因为清理收益，也不证明永久释放、再次访问成本或360内部实现。只执行一次，不作为性能实验，见 [真实验收记录](<记录 Records/运行记录 Run Record/2026-10-31 真实网页验收与启动修正.md>)。

## 十六、底层清理策略的比较与下一轮选择
### （一）问题与当前判断
本节回答默认按钮能否更快产生实际内存下降，以及应比较哪些底层路线。阅读范围为此前固定提交的四款同类项目、相关 Microsoft 接口正文和本仓库当前调用链。源码复核阶段没有真实操作，随后另行授权取得一次本机G0分段测量，见本节证据摘要；没有运行竞品或调整动效。

当前默认按钮在前置检查后一次调用全局工作集命令，实际页面处理交给操作系统，不按动画帧逐页删除。该路线有同类源码依据，但只实现一个基础动作，不能据调用成功认定清理策略已经达到目标体验。现阶段有三项决定：

1. 保留全局工作集作为比较基线，同时复用已有定向批次作为范围可控的比较对象，不预设后者更快或释放更多
2. 新取得的360静态调用链指向逐进程工作集裁剪。优先比较同一目标集上的既有EmptyWorkingSet与SetProcessWorkingSetSize候选，系统文件缓存保持后续独立候选，不把多个动作无条件串入主按钮
3. 先建立底层耗时与真实读数的证据，再选择默认策略。动效只负责呈现，本轮保持不变。360 同版本、同负载的同步对照仍缺失，不声称已经解释其速度优势

### （二）同类源码实际采用了什么
固定提交完整标识沿用第十五章。下表为针对性路径阅读，不表示运行过这些项目、核验其当前最新版本或测得性能。

| **对象与直接来源** | **范围、分支及执行方式** | **对本项目的意义** |
| --- | --- | --- |
| [Mem Reduct 默认掩码，main.h 61行](https://github.com/henrypp/memreduct/blob/04402de8b6a8ff9d1c5517c675d87c346655323c/src/main.h#L61)及[动作路径 main.c 315行起](https://github.com/henrypp/memreduct/blob/04402de8b6a8ff9d1c5517c675d87c346655323c/src/main.c#L315) | 未指定掩码时读取配置或源码默认值。该固定版本默认包含工作集、系统文件缓存、低优先级 Standby、注册表缓存、页面合并和卷缓存刷新。完整 Standby 与 Modified 不在此默认掩码中，自动模式还会按配置移除标记为易停顿的两项。实际动作按条件顺序执行，全局工作集仍是同类 NT 命令 | 证明我们默认范围更窄，不能证明其默认组合在本机更快。低优先级 Standby 与完整 Standby 不能混称为同一默认选择 |
| [WinMemoryCleaner ComputerService.Optimize 147行](https://github.com/IgorMundstein/WinMemoryCleaner/blob/a19f25719c9b9a58a0acea99cb8adb4737d2d318/src/Service/ComputerService.cs#L147)、[工作集 710行](https://github.com/IgorMundstein/WinMemoryCleaner/blob/a19f25719c9b9a58a0acea99cb8adb4737d2d318/src/Service/ComputerService.cs#L710) | 按传入区域顺序处理，逐区域用 Stopwatch 记录成功或失败耗时。有排除项时枚举进程并逐个 EmptyWorkingSet，无排除时使用全局工作集命令。读取的枚举循环没有并行清理。本次未核实其持久化设置的初始区域组合 | 借鉴范围分支与逐区域计时，不把名称排除、忽略部分错误或权限持有方式直接复制为本项目规则。定向价值是控制处理对象，速度仍需测量 |
| [WinMemClean core lib.rs 361行](https://github.com/nusu-github/WinMemClean/blob/36729828ed032b6fd6dc08b0c0788a125f9bd28d/crates/winmemclean-core/src/lib.rs#L361)、[process.rs 61行](https://github.com/nusu-github/WinMemClean/blob/36729828ed032b6fd6dc08b0c0788a125f9bd28d/crates/winmemclean-core/src/process.rs#L61)及[CLI 30行起](https://github.com/nusu-github/WinMemClean/blob/36729828ed032b6fd6dc08b0c0788a125f9bd28d/crates/winmemclean-cli/src/main.rs#L30) | 区域迭代器有固定顺序，逐区域调用并保存结果。有排除时逐进程，否则全局。CLI 未选择区域时只显示统计。核心 OptimizeOptions 的 allow_freeze_prone_areas 默认 true，CLI 自动模式才默认设为 false，过滤完整 Standby 和 Modified | 修正“所有模式默认排除易停顿区域”的泛化。借鉴明确的有效区域与逐项结果，不把手动与自动策略合并，也不因 Rust 实现推断一定更快 |
| [System Informer memlists.c 196行起](https://github.com/winsiderss/systeminformer/blob/2e1349b065e5cf187db390697062fc95c846de33/SystemInformer/memlists.c#L196) | 统一包装不同内存列表命令，工作集、Modified、Standby、低优先级 Standby 分别执行和报告。源码还有权限不足时连接提权服务的路径 | 支持将机制分开比较，而不是视作一个万能清理算法。本项目不采用其服务提权回退 |

这些实现揭示的主要差异是选中区域、目标范围、权限和报告方式。在已读路径中，没有发现一种能保证相同全局工作集请求按固定速率下降、立即降到20%或天然优于当前 NT 调用的替代实现。

### （三）哪些底层候选值得比较
工作集移除是驻留状态变化。干净页面可能留在缓存中，脏页复用前可能需要写回，后续访问又可使页面回到工作集。原生返回、可用量变化与应用再次响应应分别观察。[Microsoft 工作集说明](https://learn.microsoft.com/en-us/windows/win32/memory/working-set)

| **候选** | **作用对象与机制依据** | **当前取舍** |
| --- | --- | --- |
| G0 全局工作集 | 当前信息类80、命令2路径，处理系统范围的可分页工作集，没有应用排除保证 | 保留基线，先量清其原生调用与外层成本，不按慢一次就判定路线错误 |
| P1 明确目标的工作集批次 | 既有目标句柄调用 EmptyWorkingSet，系统尽可能移出该进程工作集中的页面。逐项处理增加枚举、打开和身份核验成本，也可能因范围缩小减少工作量 | 复用现有能力比较，保留 PID 与创建身份、路径保护及逐项结果。不新增自动挑选“可删进程”的规则，不预设比 G0 更快。[接口契约](https://learn.microsoft.com/en-us/windows/win32/api/psapi/nf-psapi-emptyworkingset) |
| F1 系统文件缓存工作集裁剪 | 同类有独立系统文件缓存分支。Microsoft 的 SetSystemFileCacheSize 允许以两个 SIZE_T(-1) 请求刷新缓存，要求启用 SeIncreaseQuotaPrivilege，Flags=0保留既有限制设置 | 公开接口规格已核对，优先级位于同目标工作集比较之后。以后先比较 F1 单独与 G0，再考虑组合。不是磁盘垃圾文件删除，也不改变长期缓存上限。WinMemoryCleaner 同时调用 NT 与公开接口的写法，不证明两次调用都必要。[公开接口及影响](https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-setsystemfilecachesize)、[同类分支](https://github.com/IgorMundstein/WinMemoryCleaner/blob/a19f25719c9b9a58a0acea99cb8adb4737d2d318/src/Service/ComputerService.cs#L662) |
| 完整或低优先级 Standby | 清除的是已可复用的缓存页。当前占用按 Total−Available 计算，而 Available 已包含 Standby、Free 和 Zero | 保留现有高级入口。不能把 Standby→Free 的全部变化算成占用下降，不把它作为默认“更快降数字”的补丁。[容量口径](https://learn.microsoft.com/en-us/windows/win32/api/psapi/ns-psapi-performance_information) |
| Modified、卷缓存刷新、注册表缓存和页合并 | 同类的不同动作，不是工作集命令的速度参数。写回涉及 I/O，页面合并也不等同于强制压缩全部应用内存 | 本轮后置。没有本机收益、耗时和恢复代价证据前，不复制整套默认掩码，不并发全局清理或循环清到零 |

系统缓存复合计数包含 Standby，不能看到 SystemCache 较大就认为全部都是额外可裁剪的占用。未来比较 F1 应区分系统缓存驻留部分与 Standby，不重复累计。同理，进程工作集可能共享页面，批次各进程差额不能相加宣称整机释放量。[字段定义](https://learn.microsoft.com/en-us/windows/win32/api/psapi/ns-psapi-performance_information)

本项目的全局 NT 路线有可读实现及本机调用证据，但 Microsoft 的 NtSetSystemInformation 页面没有为上述具体信息类与命令提供稳定 SDK 支持保证。新增缓存候选优先核对公开接口，不据多个项目都调用就忽略版本、位宽和权限差异。[官方范围](https://learn.microsoft.com/en-us/windows/win32/sysinfo/ntsetsysteminformation)

### （四）已有证据能解释什么
回读已有全局工作集记录：整段流程约2.549秒和6.401秒，原生调用均返回成功，即时可用量净变化分别约5.512 GiB和7.471 GiB。它们初始负载不同，也没有不清理对照，不能比较谁更高效，不能把6.401秒全部记为原生 API 独占耗时。具体 Run、时间及原始文件见 [本轮只读复核记录](<记录 Records/运行记录 Run Record/2026-11-02 底层清理策略源码复核.md>)。

原有记录缺口包括：原生调用自身耗时、权限与持久化成本、首次明显下降的时刻、同负载下不同范围的差别，以及再次使用应用的恢复代价。已有1秒显示刷新不适合证明亚秒级先后关系。两份即时快照也不能复原最低点或下降曲线。分段计时、可选前后工作集观察和纯数据核验已通过 [受控验证及旧记录回读](<记录 Records/运行记录 Run Record/2026-11-02 分段计时与工作集核验.md>)，不回填旧记录。

2026年11月2日另行授权的 [单次真实G0测量](<记录 Records/运行记录 Run Record/2026-11-02 真实分段计时与工作集核验.md>)显示：Package总计3.444秒，其中原生调用3.324秒，占96.52%；前后只读进程核验合计95.862毫秒。748项可匹配身份中747项工作集下降，可用物理内存净增5.191 GiB；仍有不可读对象，覆盖为partial。该次主要等待位于系统调用边界，不能归因于Python逐进程清理或动效。尚未细分原生内部工作，也没有连续容量曲线、固定负载对照或应用恢复代价；不能据此解释360速度、选择最快策略或宣布性能改善。

本机360软件小助手已取得安装文件指纹及局部逐进程工作集裁剪路径，见本章第七节。但实际界面所用版本/模块、数值模式、按钮调用链及相同负载下的同步时间轴仍未核对。不能将上述任一开源组合直接命名为“360同款底层”，也不能把它更快的主观观感归结为驱动、语言或特殊压缩算法。

### （五）采用建议与实施边界
分段计时已实现，并取得一次G0测量。下一轮优先把360已连接的逐进程路径转换为可控的同目标接口比较：P1沿用EmptyWorkingSet，P2候选使用SetProcessWorkingSetSize的两个-1参数，先设计及假接入，再于执行范围明确时比较G0/P1/P2。F1保留已核规格，后置于工作集路线比较。计时用于选型，不把增加报告字段或换接口名本身当成性能改善。

```mermaid
flowchart LR
    SOURCE["固定源码、二进制调用链与既有测量"] --> SPEC["明确 G0 与同目标 P1/P2，F1 后置"]
    SPEC --> OFFLINE["分段计时设计与假调用验证"]
    OFFLINE --> CHECK{"具备本次真实执行授权与固定负载？"}
    CHECK -->|否| WAIT["保留待测，不宣称提速"]
    CHECK -->|是| COMPARE["分别比较方法、下降时间与恢复代价"]
    COMPARE --> DECIDE["决定保留、替换或组合默认策略"]
```

G0/P1已有实现，分段计时与工作集证据核验已完成受控实现，F1尚未实现，组合策略尚未选定。默认按钮暂时维持现状，不自动从定向失败回退为全局操作，也不通过放宽保护、重复派发或改变动效来制造“更快”的结果。具体任务、依赖与验收见 [开发计划第十二章](<开发计划 Development Plan CPU 内存清理.md#十二底层清理策略的下一轮任务>)。

### （六）原生调用瓶颈后的优化取舍
#### 1. 现有命令是否有更快的调用方式
四款固定版本的全局工作集分支均发送一个 MemoryEmptyWorkingSets 命令。WinMemClean 明确传入32位命令及其长度，本仓库同样发送信息类80、命令2、4字节载荷。在已读调用中没有“清理速度”或“强度”参数，也没有依靠重复派发、逐页延时或并发全局调用加速的证据。[WinMemClean 命令封装](https://github.com/nusu-github/WinMemClean/blob/36729828ed032b6fd6dc08b0c0788a125f9bd28d/crates/winmemclean-core/src/nt.rs#L140)、[本仓库原生派发](https://github.com/DreamSoul-AI/cpu-memory-cleanup/blob/41eb28bf8f4c8042bc7a120afce665b7353fd3ed/legacy/python/src/cpu_memory_cleanup/system/platforms/windows.py)

System Informer 将选中的多种命令交给工作线程，但线程内部仍逐项调用回调。这解决界面等待问题，不证明一个全局命令变快。WinMemoryCleaner 与 WinMemClean 在配置排除项时才枚举并逐进程整理，是处理范围变化，不是同一全局算法的加速参数。[System Informer 命令线程](https://github.com/winsiderss/systeminformer/blob/2e1349b065e5cf187db390697062fc95c846de33/SystemInformer/memlists.c#L478)、[WinMemoryCleaner 范围分支](https://github.com/IgorMundstein/WinMemoryCleaner/blob/a19f25719c9b9a58a0acea99cb8adb4737d2d318/src/Service/ComputerService.cs#L710)、[WinMemClean 逐进程循环](https://github.com/nusu-github/WinMemClean/blob/36729828ed032b6fd6dc08b0c0788a125f9bd28d/crates/winmemclean-core/src/process.rs#L61)

Microsoft 另提供 SetProcessWorkingSetSizeEx 的两个 SIZE_T(-1) 参数来尽可能移出指定进程工作集中的页，EmptyWorkingSet 也可完成这一目的。文档没有给出前者更快的保证，不因换函数名就建立一条新的优先路线。[Microsoft 目标工作集接口](https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-setprocessworkingsetsizeex)

结合本次3.324秒原生、3.444秒总计的单次证据，推断只优化原生之外的全部开销，理论上也只涉及约0.120秒，且其中含本次显式核验。故暂不重写语言、删除写盘或常驻特权来处理这个瓶颈。这个边界只针对该次测量，不是所有负载的性能上限。

#### 2. 文件缓存作为后续独立候选
同类真正扩大的处理对象是系统文件缓存等区域。Mem Reduct 在工作集后单独裁剪文件缓存，WinMemoryCleaner 的文件缓存分支先调用 NT 接口，再调用公开接口。源码说明存在这种组合，不证明重复调用必要，也不证明组合总耗时更短。[Mem Reduct 两个独立分支](https://github.com/henrypp/memreduct/blob/04402de8b6a8ff9d1c5517c675d87c346655323c/src/main.c#L390)、[WinMemoryCleaner 缓存分支](https://github.com/IgorMundstein/WinMemoryCleaner/blob/a19f25719c9b9a58a0acea99cb8adb4737d2d318/src/Service/ComputerService.cs#L662)

F1 的候选规格采用公开 SetSystemFileCacheSize：两个参数按当前进程指针宽度传 SIZE_T(-1)，Flags=0，请求一次缓存整理。只临时启用调用所需的 SeIncreaseQuotaPrivilege 并恢复。不得将 Flags=0解释为主动关闭缓存限制，也不写长期硬上限，不先后调用 NT 与公开接口来重复完成同一候选。[Microsoft 文件缓存接口](https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-setsystemfilecachesize)

F1 单独处理系统文件缓存，不能标成已整理所有应用工作集。它是补充作用范围的候选，不是已找到的 G0 加速器。先比较 F1 单独与既有 G0、P1，只有单项有价值才登记 G0→F1 或 F1→G0 的组合实验。将 F1 提前可能改变首次下降时机，但仍需等待后续 G0，不能据此宣称总耗时降低。组合必须有中间快照和逐步骤计时，不把多个非同步差额相加。

缓存测量要区分实际驻留与容量限制。GetSystemFileCacheSize 返回最小/最大限制及启用标志，不返回当前实际驻留字节。PERFORMANCE_INFORMATION.SystemCache 又含 Standby，不能直接当成额外可释放容量。先保留前后系统可用量及缓存字段的原义，尚无可靠驻留口径时将“文件缓存独占释放量”保留未知，不靠相减拼出指标。[Microsoft 缓存限制查询](https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-getsystemfilecachesize)、[Microsoft 系统计数定义](https://learn.microsoft.com/en-us/windows/win32/api/psapi/ns-psapi-performance_information)

System Informer 的文件缓存成功消息使用调用前取得的 cacheInfo.CurrentSize，没有在该函数内用调用后驻留量求差。本项目不将这样的调用前容量直接显示为实际释放量，只复用可核实的动作与测量职责。[System Informer 缓存消息路径](https://github.com/winsiderss/systeminformer/blob/2e1349b065e5cf187db390697062fc95c846de33/SystemInformer/memlists.c#L386)

#### 3. 采用顺序与判断标准
接下来先将P1/P2同目标比较做成独立、显式候选，完成设计及假接口验证，保留当前G0默认。F1后置。并行整理全部进程、循环全局整理、清除完整Standby、强制写回Modified或长期压低缓存上限均不作为本轮默认提速方案。Standby已计入Available，仅把它转成Free不构成按Total−Available计算的占用下降。

P1 继续服务明确选中的程序，比较时列出目标数量、覆盖及跳过，不用较小范围的短耗时声称完成与 G0 相同的工作。真实比较要同时检查首次观测下降、动作总时长、固定窗口净变化和应用恢复响应。单次容量增加不等于提速。未来若仍需解释 G0 内部等待，再单独设计系统跟踪，不能从3.324秒反推出磁盘写回、锁或驱动的具体占比。

### （七）本机360软件小助手的静态提取与清理线索
#### 1. 资源确实可以解包
本机外层 SoftManagerLite.exe 的版本资源为“360软件小助手”3, 1, 0, 1075。其可见字符串指向 SML 模块，沿已定位安装目录找到子目录中的 SoftMgrLite.exe、SMLCore.dll、SMLHelper64.exe 及五份 .uiz 皮肤包。后五包是可直接读取的标准 ZIP，已校验CRC并提取1,212份文件。两份默认皮肤的 OnekeyAcce/OneKeyAcce.xml 包含 BtnOneKeyAcce 与 CheckClearMem，分别对应“一键加速”和“清理系统内存”。这证明存在相关界面资源，不证明当前窗口采用哪份皮肤。

五份被检查PE合计提取66份图标、对话框、菜单、版本及清单等资源，并保存节区与字符串。没有从PE中识别出可还原代码的ZIP或UPX载荷，不能把节区提取说成已脱壳。皮肤解包成功也不等于恢复原始C++源码。原文件和提取文件均仅保留本机忽略目录，不复制到产品或上传仓库。

#### 2. 找到一条逐进程裁剪工作集路径
新增检查的 SMLCore.dll 中存在 SetProcessWorkingSetSize 静态导入。将导入表地址与局部机器码交叉核对后，发现同一片段按顺序调用 Process32FirstW、OpenProcess、SetProcessWorkingSetSize、CloseHandle、Process32NextW，并回跳循环。工作集调用的两个大小参数均为-1，句柄来自该轮 OpenProcess，调用RVA为0x8a52a。这是比单纯字符串更强的静态实现证据，具体字节位置、文件指纹与校验见 [静态解包记录](<记录 Records/运行记录 Run Record/2026-11-02 360软件小助手静态解包.md>)。

按公开接口契约，两个 SIZE_T(-1) 请求尽可能移出指定进程的工作集页，并非将进程数据做通用压缩。该路径在作用对象上更接近本仓库P1定向工作集路线，和G0单条全局命令的范围组织不同。不能因此推断逐进程必然更快或当前按钮一定使用这段例程。[Microsoft SetProcessWorkingSetSize](https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-setprocessworkingsetsize)

SoftMgrLite.exe 中的九处已找到的同接口静态引用，均具有先取得 GetCurrentProcess 再以两个-1调用的字节序列，属于自身工作集裁剪线索，不能混称为九次全机整理。SMLCore.dll 中上述一处已找到的引用则来自逐进程枚举片段。它们都是静态引用数量，不是本轮实际执行次数。

#### 3. 一键加速到清理函数的静态条件调用链
现已连接按钮绑定、事件处理、组件工厂和实际工作集例程，限于已固定哈希的SoftMgrLite.exe 3.1.0.2511与SMLCore.dll 3.1.0.2120。界面类名COneKeyAcceWnd、进程管理类名CProcMgr来自RTTI，以下职责名称是分析标注，不冒充恢复的原始函数名。完整RVA、导入/虚表及48处指令核验见 [调用链运行记录](<记录 Records/运行记录 Run Record/2026-11-02 360一键加速调用链复核.md>)。

```mermaid
flowchart TD
    XML["XML：BtnOneKeyAcce / CheckClearMem"] --> BIND["窗口查找控件并绑定事件0"]
    BIND --> EVENT["委托转发到窗口事件处理函数"]
    EVENT --> CHECK{"事件对象是主按钮且事件为0"}
    CHECK --> START["进入一键加速处理"]
    START --> SAVE["保存选项状态"]
    SAVE --> MEMORY{"清理系统内存已勾选或控件缺失"}
    MEMORY -->|是| API["CProcMgr 虚表 +0x4c"]
    API --> ENUM["进程快照与逐项枚举"]
    ENUM --> OPEN["OpenProcess：PROCESS_SET_QUOTA"]
    OPEN --> TRIM["SetProcessWorkingSetSize：两个 -1"]
    TRIM --> NEXT["关闭句柄，处理下一进程"]
    NEXT --> APPS["进入软件项处理"]
    MEMORY -->|否| APPS
    APPS --> MARK{"软件项标志要求处理"}
    MARK -->|是| EXIT["进程管理方法 → CProcItem → TerminateProcess"]
    MARK -->|否| END["继续界面与统计流程"]
    EXIT --> END
    OBS["独立枚举更新 GlobalMemoryStatusEx"] --> DISPLAY["窗口更新容量差值与显示比例"]
    END --> DISPLAY
```

跨模块关联不是仅凭相同虚表偏移猜测：窗口经提供器取得对象，提供器请求的GUID与SMLCore中的CProcMgr工厂常量相同。工厂构造函数安装已定位的CProcMgr虚表，其+0x4c确指向工作集循环。主按钮处理在检查CheckClearMem后调用该槽位，过程中没有等待动效结束的调用门控。此为静态条件链，不证明当前正在运行的360实例加载了同一文件、使用了相同配置或执行了该分支。

工作集循环逐进程打开配额权限句柄，不调整长期工作集上限，不在这段例程中调用全局NT命令或文件缓存整理。打开失败则跳到下一项，SetProcessWorkingSetSize的返回值在该例程中未逐项检查，枚举走完返回1。因此“该方法返回”不等于全机每个进程整理成功，也不应复制这种结果口径。

一键加速处理随后按软件项标志调用另一条管理路径，可追到CProcItem及TerminateProcess。该动作会结束程序，与工作集裁剪有本质区别，不能把其容量变化一起归功于裁剪算法。未核验当前界面选择和实际对象类型，不声称每次点击均结束程序。本仓库继续遵守不结束进程的约定，不采用此分支。

#### 4. 归零与回弹已有更直接的静态证据
继续检查同一组已固定哈希的文件，现已连接 `ProgressSrc` 控件、`CXProgressCtrlAC` 定时器、窗口事件与枚举更新回调。普通一键分支先调用工作集整理和条件性软件处理，再启动下降动效。下降每30毫秒减去起点的1/25，名义约0.75秒到零，零位发出事件0x6f，请求进程管理器的 `Enum` 更新。枚举更新回调读取显示比例，在下降标志已清除时启动20毫秒步进的回弹定时器，达到保存目标后发出0x70并退出动画。

这条已追通路径没有本项目“整理返回后至少观察三秒、等待三份读数趋缓、最多八秒”的门槛。零位等待主要连接到数据更新回调，不是等待物理内存稳定。下降动效开始前已经调用本次工作集整理，因此零位停留短也不能证明全部原生整理只花了这段零位时间。当前回弹段以保存目标推进，并非按我们的实时重定向方案逐帧追踪实际值。系统字段刷新、动画显示和实际清理应分别理解。

名义节奏来自静态常量和步进，不是对运行中360的实测。`SetTimer` 的间隔以毫秒计，依赖消息分派，不能保证每帧准时。[Microsoft SetTimer](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-settimer)。具体版本、49处原始指令重新解码、事件链及限制见 [动效静态追踪记录](<记录 Records/运行记录 Run Record/2026-11-02 360归零与回弹静态追踪.md>)。没有运行360或追加真实清理，没有恢复其原始 C++ 源码。该结果足以解释本项目额外等待与360所见路径的差别，仍不能证明两者相同负载下谁的原生执行更快。

#### 5. 与本项目相比，哪些差异可能解释更快的感受
| **比较点** | **360本机静态路径** | **本项目当前实现与判读** |
| --- | --- | --- |
| 主内存动作 | 枚举进程并逐项SetProcessWorkingSetSize(-1,-1) | 原G0为一次全局NT工作集命令；当前按用户决定采用逐进程方式。此前G0测量不代表新默认的全机性能，静态代码不能证明哪条更快 |
| 同类定向接口 | 指定句柄的工作集裁剪 | P1已有EmptyWorkingSet及固定目标批次。官方将两个接口列为可完成工作集移页的方式，没有给出速度排名。[接口关系](https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-setprocessworkingsetsize) |
| 附带作用 | 按软件项条件可进入结束进程路径 | 本项目不结束进程。若实际使用中该分支生效，下降幅度就不能与纯工作集整理作同等比较，是否生效尚未实测 |
| 覆盖与成本 | 只按PID打开配额句柄，失败继续，无逐项返回检查 | P1按创建身份/路径核验，逐项留记录。更少检查可能减少外层工作或隐藏覆盖缺口，但不能解释已测G0中3.324秒的原生内部时间 |
| 读数与结果 | 独立GlobalMemoryStatusEx更新字段，窗口再计算容量变化和显示比例 | 当前真实读数也独立更新，Run结果固定于前后快照。两者显示与统计时刻不同，单看圆环收束速度不足以比较清理完成时间 |
| 已有性能证据 | 本轮未运行360，无本机原生耗时或配对负载结果 | G0有一次原生3.324秒、总计3.444秒测量；P1/P2单目标探索见下节，范围及实际起点差异不能与360主观速度直接构成对照 |

已确认原G0与360所见机制不同，且“一键加速”可能包含不同动作，尚不能给出“360在相同工作量下更快”的因果结论。P1/P2探索结果如下，分别保留原生时间、整批时间、覆盖与后续响应，不以减少核验、结束应用或提前宣告成功制造性能结论。文件缓存候选并未在所追工作集函数中出现，当前不扩展F1。

#### 6. 当前工程准备与证据界限
P2已作为内部可装配候选接入与P1相同的目标/批次流程，保留创建身份、路径核验、保护和原记录。假DLL覆盖当前64位与模拟32位参数、原生错误及单次派发；批次摘要分开保存原生、核验及整批成本。独立只读观察器可在动作期间取样，自有负载入口提供固定触页与读回。实现与受控证据见 [运行记录](<记录 Records/运行记录 Run Record/2026-11-02 同目标工作集候选与实验准备.md>)，实验顺序见 [开发计划](<开发计划 Development Plan CPU 内存清理.md#四按真实效果决定默认策略>)。

经单独授权的 [一次真实同目标探索](<记录 Records/运行记录 Run Record/2026-11-02 P1与P2真实同目标对照.md>)使用同一自有进程，每组重建128 MiB数据，P1/P2各一次原生调用成功，工作集即时分别144.48/130.33 MiB降至0，读回后恢复约129.92 MiB，PrivateUsage保持138.11 MiB。原生耗时18.64/13.17 ms，但实际起点差9.80%超过预设5%容差，且无清理系统可用量也波动约131 MiB，不能认定P2更快、全机下降更多或计算独占释放量。读回约34.38/28.96 ms，对照2.49 ms，证明驻留恢复有实际代价；缺页计数不能替代硬缺页或磁盘证据。

该次探索增加了单目标真实功能及恢复代价证据，尚缺完整起点恢复、顺序平衡及配对重复，不能支持性能排名或360速度归因。用户随后明确选择尽量复刻360内存逻辑；当前正式装配已接入一轮逐进程SetProcessWorkingSetSize，保留身份核验、错误和覆盖计数，不采用终止程序分支或叠加其他缓存动作。选择依据是产品目标，不把未满足可比条件的探索说成胜出证据。实现与受控证据见 [产品接入记录](<记录 Records/运行记录 Run Record/2026-11-02 360逐进程工作集产品接入.md>)，动效未改。

随后单独授权的 [正式网页真实验收](<记录 Records/运行记录 Run Record/2026-11-02 正式网页逐进程真实验收.md>)在内置浏览器实际触发一轮709项遍历，692成功、10打不开而跳过、7原生返回5，未知0、资源关闭确认；原生调用合计5.534秒，Package约5.645秒。系统可用量即时14.17→20.08 GiB，约39秒后的独立显示为25.46 GiB；不同时间点分列，不把后续全部净变化当作独占收益。原结果partial，不等于一轮没有作用或全部成功。该证据确认当前主路径真实生效，不能与原G0在不同负载下排名或证明达到360相同速度，也不证明长期收益。

静态反汇编采用临时目录隔离的Capstone 5.0.6，没有运行目标程序或恢复原始源码。资源解析仍使用LIEF 0.16.4，结构依据 [Microsoft PE格式](https://learn.microsoft.com/en-us/windows/win32/debug/pe-format)、[LIEF资源说明](https://lief.re/doc/latest/tutorials/07_pe_resource.html) 和 [Capstone Python用法](https://www.capstone-engine.org/lang_python.html)。动态模块替换、不同版本、未追踪分支和当前屏幕的实际动效仍未验收。

#### 7. 核心语言、逐段差异与按键卡顿的证据
同一副本的 EXE 与 DLL 均为 I386 原生映像，链接器版本字段为14.16。窗口及进度控件分别具有 `COneKeyAcceWnd`、`CXProgressCtrlAC` 的 C++ RTTI，管理模块具有 `CProcMgr`，结合已核对虚表可确认这条核心链使用编译后的 C++ 类，具有 MSVC 兼容工具链特征。不能据此认定整个产品只有一种语言、精确编译器版本或已恢复原始 `.cpp`。[Microsoft RTTI说明](https://learn.microsoft.com/en-us/cpp/build/reference/gr-enable-run-time-type-information?view=msvc-170)

逐段比较确认：360普通按钮直接进入本地调用，进程快照采用 Toolhelp，只申请 SET_QUOTA，逐项整理后关闭句柄。迁移前实现是浏览器JS、HTTP和Python工作线程，采用 EnumProcesses，增加 QUERY 权限、两次创建身份读取及动作计时。核心裁剪接口相同。业务已在线程中执行，DLL用 WinDLL 装载，该调用会释放 Python GIL，不能将两秒原生调用说成Python在前端主线程中执行。[Python3.13 WinDLL文档](https://docs.python.org/3.13/library/ctypes.html#ctypes.WinDLL)

已有真实Run 88d38249的2649.665毫秒中，原生调用区间2581.800毫秒，身份核验13.829毫秒、打开16.279毫秒、枚举0.609毫秒。原生区间包含跨语言调用与系统等待，不能用该比例推算重写C++的收益或与360排名。该轮报告有2908项阶段，HTTP报告本体按现行序列化为741247字节，浏览器二空格格式化后为1203373字节，页面在结果返回时立即格式化并写入折叠报告。这是可确认的呈现负担，其帧耗时未测，不能当成按下瞬间卡顿的已证实原因。

全局遍历也会处理可访问的运行服务自身，记录中服务PID对应目标成功。裁剪后再次使用页面可能产生缺页及重新驻留，这是机制上的解释候选，而非本轮采到的卡顿因果，不能据此擅自增加排除项或复制360的软件退出分支。[Microsoft工作集与缺页说明](https://learn.microsoft.com/en-us/windows/win32/memory/working-set)。完整对照、RVA、源码入口与未测范围见 [按键静态复核](<记录 Records/运行记录 Run Record/2026-11-02 360语言与按键链路对照.md>)。下一步优先量清点击反馈和结果呈现各自时段，不继续用动效参数掩盖等待或在证据不足时换语言。


## 十七、原生运行时与当前清理成本

用户已明确选择Rust正式运行时。当前产品不再依赖Python，Package、CLI、回环HTTP和Windows接入由Rust实现，浏览器仍是网页。源码入口为 [功能流程](<../src/application/service.rs>)、[系统接入](<../src/system/windows.rs>)、[网页适配](<../src/interaction/web.rs>) 和 [显示协调](<../src/interaction/web_assets/app.js>)。旧实现保存在legacy/python，前文Python调用链比较按原版本理解。

语言变化没有改变操作系统的工作集语义：仍是一次枚举，对可访问进程调用SetProcessWorkingSetSize(-1,-1)，关闭句柄。它不删除应用数据、不等私有提交清零、不承诺永久释放；继续使用应用会重新驻留。360静态链确认C++类和相同核心裁剪接口，但没有恢复全部原始源码或取得同负载动态性能对照，不能据语言推断快慢。[Microsoft接口说明](https://learn.microsoft.com/en-us/windows/win32/api/memoryapi/nf-memoryapi-setprocessworkingsetsize)、[工作集](https://learn.microsoft.com/en-us/windows/win32/memory/working-set)

当前Rust实现比迁移前主通道更小：按原生绑定调用，目标创建身份在同一句柄核验，全局不额外读取逐目标工作集；主页面先获取摘要，完整事实展开后再取，点击先绘制忙碌反馈。上述是可从源码核对的实现差异，不自动等于测得响应收益。

本次正式内置浏览器一次真实整理覆盖691个枚举目标，679成功、10跳过、2失败，资源关闭且未知0。前后可用量19.77→28.06 GiB，业务3231.06毫秒，其中原生调用3211.37毫秒，约99.39%；这提示当前该次等待主要位于操作系统调用区间。原生区间也包含调用和调度成本，不能据此断言每个进程的磁盘等待或全部卡顿原因。不同负载的旧Python记录不能作为配对语言基准，不能声称Rust必然比Python/360快。

浏览器该轮点击后21.7毫秒提交，26.0毫秒受理，3360.1毫秒呈现结果；随后归零，到零刷新约4.1毫秒返回，回弹结束4441.2毫秒。动效不决定后台动作和结果；它没有把系统内存真正清到0。详细时序、原件和限制见 [Rust原生网页验收](<记录 Records/运行记录 Run Record/2026-11-02 Rust原生网页验收.md>)。

当前采用判断：保留真实整理及独立动效，Rust作为用户指定的运行路线；不增加并行裁剪、NT全局切换、结束应用或循环重试来追求预设占用值。若后续仍需比较360速度，应先固定负载、目标、读数窗口及恢复条件再设计明确对照。本轮未启用自动规则，未增加第二次清理或进行竞品实机测试。


## 十九、最小权限候选的真实对照判断
2026年11月3日的 [真实对照](<记录 Records/运行记录 Run Record/2026-11-03 真实工作集对照.md>)中，128 MiB自有进程两种方法均约10 ms，工作集约130 MiB降至1 MiB，内容保持。默认创建身份读取约0.001 ms，没有支持省掉查询即可节省数秒的证据。

同次固定全局482项只有9项可维护、473跳过，执行权限和覆盖与此前正式服务环境不同，不能将几十毫秒与此前3.23秒对比。最小权限不自动带来更多覆盖。本轮不足以认定速度排名，继续保留默认核验路径，先定位环境差异。自有内容恢复代价与全局长尾、前端动效分别判断，不通过动画或较少目标制造提速结论。

