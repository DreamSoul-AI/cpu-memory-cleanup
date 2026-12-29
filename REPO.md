# cpu-memory-cleanup 仓库约定



CPU 内存读取、整理及 CLI、桌面与网页入口。按 README 的平台能力与验证边界执行。纯文档核对采用离线检查。



## 研发入口



- [项目首页](README.md) 维护用途、安装和使用方式。

- [研发文档导航](docs/README.md) 定位现行设计、计划与历史记录。



## 分支与集成



日常开发使用 `dev`，任务从其建立工作分支并通过 PR 汇集；已验收的阶段经 PR 合入发布主线 `main`。合并后清理本任务分支，保留长期分支和未合并的研发工作。



## 平台和验证



平台能力、正式命令与打包验收以 [README](README.md) 为准。离线测试、真实主机检查和清理操作分别记录。本仓统一维护程序、完整 Skill、指令、操作说明及安装包。Knowledge 只维护发现、安装和发布链接。



## Workspace 采用记录



- 来源 [Workspace 098bd2e](https://github.com/DreamSoul-AI/workspace/tree/098bd2eccf23eb1e6d77a3eec6db51e6bc387daf)。采用范围为Learnings 命名与分发、文档规范配置、长作业检查点与恢复、发布前分支对齐。项目专用流程见本文件。

- 单项更新：[Workspace 65657c5](https://github.com/DreamSoul-AI/workspace/tree/65657c50cf6d98ac1898ae0183cb9ca98498e0a9)。采用旧对话重读、新对话定位、文档主动补链接、浏览器收尾、飞书专节及 CLI 任务临时目录、共享资源主动检查；保留项目专有约定和原整版基线。共享 data/models 直接复用，仅 artifacts 按仓库隔离，接入示例见 [Workspace 教程](https://github.com/DreamSoul-AI/workspace/blob/main/templates/software-engineering/examples/shared-resources/README.md)。

- 单项更新：[Workspace f01fab8](https://github.com/DreamSoul-AI/workspace/tree/f01fab8598f570a45eca8320e546d636268b700a)。采用通用文档规范及飞书/GitHub 平台章节入口、首次接入默认值和已有选择保留、代码架构设计与代码结构设计并列命名；图表简洁要求随通用规范读取。保留本项目专有约定、既有文档路径及原整版基线。[规范分发副本](https://github.com/DreamSoul-AI/workspace/blob/f01fab8598f570a45eca8320e546d636268b700a/%E6%96%87%E6%A1%A3/%E8%A7%84%E8%8C%83/%E9%80%9A%E7%94%A8/%E9%80%9A%E7%94%A8%E6%96%87%E6%A1%A3%E8%A7%84%E8%8C%83.md)。
- 单项更新：[Workspace 823d496](https://github.com/DreamSoul-AI/workspace/tree/823d4965035899d66a2d57751f1d28fbf934f99a)。采用临时产物与共享入口分工、资料根定位、目录升级检查、双端文档先改本地及面向读者的汇报；源码、测试、项目 docs 与专有约定保留，原整版基线继续沿用。
- 单项更新：[Workspace ea16de5](https://github.com/DreamSoul-AI/workspace/tree/ea16de5eda676aadaeefc1897ce0b83c062de2b6)。采用常规问题直接处理、结合目标和进度主动建议下一步；Knowledge 能力更新沿 [Workspace 教程](https://github.com/DreamSoul-AI/workspace/blob/main/资料/教程和工具/使用教程.md#workspace-与-knowledge-更新) 默认接入，保留通用与个人来源、项目专有约定和原整版基线。
- 单项更新：[Workspace f020aa5](https://github.com/DreamSoul-AI/workspace/tree/f020aa5b6965766f7308fa31b0836e478c9da914)。采用加粗只包文字、所有标点放在外面的统一写法，移除未采用的本机配置默认目录及专门忽略项；配置位置和相应保护沿用项目约定，保留其他规则及原整版基线。
- 单项更新：[Workspace a9da11e](https://github.com/DreamSoul-AI/workspace/tree/a9da11e30412aa3ec52a88cf76150da129b5063b)。文档按用途和目标读者组织正文，补齐独立阅读所需的背景与依据；保留原整版采用基线及项目约定。
- 本轮适用更新：[Workspace 84f9696](https://github.com/DreamSoul-AI/workspace/tree/84f969679eb06b7d742ee7b384c13e371df9d425)。核对并合并当前适用的共用规则，补充新对话项目选择和按场景理解输入的约定，保留项目专有内容、个人配置、现有布局及原整版采用基线。
- 2026年11月29日适用增量：[Workspace 0539f70](https://github.com/DreamSoul-AI/workspace/tree/0539f70a3298fdbde255b9bcb5c9f61cd46cf961)。采用关联资料工作区轻读入口与主任务/临时实验分区短句；核对正式来源的其余适用变化，本仓未维护的共用规范继续沿已有入口读取，未新增规范副本或覆盖项目约定。保留原整版基线、个人配置、业务布局及既有排除。
- 2026年11月30日适用增量：[Workspace a399b6a](https://github.com/DreamSoul-AI/workspace/tree/a399b6a1a042b2fdce26e1af98ccaa6c4b5f429d)。采用按项目及个人入口查询模糊词库、明确纠正后合并去重及保留来源记录的条款；共用规范沿已有入口读取，保留项目专有约定、原整版基线、个人配置和业务代码，不分发个人词条。
- 2026年12月3日适用增量：[Workspace 34604a9](https://github.com/DreamSoul-AI/workspace/tree/34604a98e4a17a4781ed70f4d051176bdc9efb0f)。采用目标模式、Python 环境核对、项目／仓库／个人词库查找与纠正写回规则，以及现有空白个人模板或示例的对话输入语言字段。共用文档与调研规范沿 Workspace 正式入口读取，保留项目专有约定及原整版采用基线。

- 2026年12月9日适用增量：采用 [Workspace 主动文档整理规则](https://github.com/DreamSoul-AI/workspace/blob/a4d06de9580ee3a7378373855d63b886ab8f6ffb/templates/software-engineering/AGENTS.template.md)。按独立主题、文档职责和当前／历史状态整理，保留项目专有约定及原整版采用基线。


## 文档职责与布局

单篇调研、代码架构设计、代码结构设计、开发计划和缺陷记录保留在 `docs/` 根，由 [研发文档导航](docs/README.md) 分别定位；原 `docs/计划 Plans/README.md` 与 `docs/设计 Design/README.md` 的纯导航内容已并入该入口，旧入口可从本次变更前的 Git 历史恢复。通用调研专题沿用已有 `通用调研 General Research/`（存在时），General Research 是本仓既有英文别名。开发记录、运行记录与工具说明沿各自现有目录维护；本仓尚无独立研究课题，不为凑齐研究文档创建空壳。

- 2026年12月17日适用增量：[Workspace 0f8d1f9](https://github.com/DreamSoul-AI/workspace/blob/0f8d1f9f5664ea817099ba5e52cd1e671f61475d/templates/software-engineering/AGENTS.template.md)。采用按实际材料和文档职责组织的规则，取消强制 Search 总目录；仅调整本轮规则与必要导航，保留项目业务、历史正文、附件、原整版采用基线及其他专有约定。


## 当前 docs 文档布局

当前生效的设计、计划、使用指南及各课题调研平铺在 `docs/` 根目录，由 [文档导航](docs/README.md) 提供入口。按日流水归入 `docs/记录 Records/` 下的开发、运行和研究记录目录。新增正文按主题分篇，不再建立计划、设计、开发或调研分类壳子。此约定承接 [Workspace 方案 A](https://github.com/DreamSoul-AI/workspace/blob/3031d8b68fbd3e173282ecd8120d8f0be782a486/templates/software-engineering/AGENTS.template.md)，文档角色和既有历史事实按原文保留。


## Workspace 正式采用 2026年12月27日

- 局部采用 [Workspace 2eab7d4](https://github.com/DreamSoul-AI/workspace/tree/2eab7d465178b34988bbe8430716d1199bc13272)（[PR #176](https://github.com/DreamSoul-AI/workspace/pull/176)）的平台规范从本地起稿选择、系列类型接课题及完整大纲题名、中文页面标题层级和规范名称入口。现有空白 USER.template.md 接入平台选择字段，真实 USER 不进入分发。保留项目专有规则、既有固定入口、文档布局与原整版采用基线，不批量改名业务文档。

- 2026年12月28日适用增量：[Workspace 8439592](https://github.com/DreamSoul-AI/workspace/tree/8439592991174e0c1bab411b7c83f81474b86506)。采用可见个人配置入口与相对链接、私有同步范围保留、本地及远端算力使用边界；仅补已有空白个人模板的可选字段，保留项目专有约定、真实个人配置、原整版基线和其他在途改动。

- 2026年12月30日适用增量：[Workspace 72a4b94](https://github.com/DreamSoul-AI/workspace/tree/72a4b9404524e91be031d806a15e3dc0b701ef40)（[正式 PR #183](https://github.com/DreamSoul-AI/workspace/pull/183)）。资料工作区入口改读 `docs/资料入口.md`；运行状态按工具原生目录或显式配置接口接续，核旧基线、成功游标、scope身份及恢复依据，不再写项目 `.workspace` 或以空状态重采。本轮只采用规则，不自动迁移资料、运行态或定时；保留项目专有内容、既有源码及 docs 布局、个人配置和原整版采用基线。
