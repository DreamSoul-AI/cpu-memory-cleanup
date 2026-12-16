# cpu-memory-cleanup 仓库约定

CPU 内存读取、整理及 CLI、桌面与网页入口。按 README 的平台能力与验证边界执行。纯文档核对采用离线检查。

## 研发入口

- [项目首页](README.md) 维护用途、安装和使用方式。
- [研发文档导航](docs/README.md) 定位现行设计、计划与历史记录。

## 分支与集成

日常开发使用 `dev`，任务从其建立工作分支并通过 PR 汇集；已验收的阶段经 PR 合入发布主线 `main`。合并后清理本任务分支，保留长期分支和未合并的研发工作。

## 平台和验证

平台能力、正式命令与打包验收以 [README](README.md) 为准。离线测试、真实主机检查和清理操作分别记录。本仓统一维护程序、完整 Skill、指令、操作说明及安装包。Knowledge 只维护发现、安装和发布链接。


## 文档职责与布局

单篇调研、代码架构设计、代码结构设计、开发计划和缺陷记录保留在 `docs/` 根，由 [研发文档导航](docs/README.md) 分别定位；原 `docs/计划 Plans/README.md` 与 `docs/设计 Design/README.md` 的纯导航内容已并入该入口，旧入口可从本次变更前的 Git 历史恢复。通用调研专题沿用已有 `通用调研 General Research/`（存在时），General Research 是本仓既有英文别名。开发记录、运行记录与工具说明沿各自现有目录维护；本仓尚无独立研究课题，不为凑齐研究文档创建空壳。

- 2026年12月17日适用增量：[Workspace 0f8d1f9](https://github.com/DreamSoul-AI/workspace/blob/0f8d1f9f5664ea817099ba5e52cd1e671f61475d/templates/software-engineering/AGENTS.template.md)。采用按实际材料和文档职责组织的规则，取消强制 Search 总目录；仅调整本轮规则与必要导航，保留项目业务、历史正文、附件、原整版采用基线及其他专有约定。
