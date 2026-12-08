# FINAL-NAME-MENU 部署 / 回退 / 兼容说明

## 1. 这是甚么

在 menu-layout-fix 候选（exe `372D40C5…`，= FINAL-UI `709EF3AE…` + menu-layout-fix）之上，
合并两条已验收分支：

- **nameflow-keys**：取名覆盖层按键线（默认名面板、取消阶梯、子面板关闭、8 字城镇名、mode8 fail-safe）；
- **nameflow-title**：空名/取消（键盘 ESC、手柄取消）→ **同进程**加载「标题菜单帧」快照回标题，
  不重启、不写记忆卡、不建冒险书；读档后 SPU/引擎/GPU/输入/窗口全量 resync。

最终候选 exe：`dq4pc.exe`，sha256
`A4739735377CD2F217CD521F0DD1C63FE0470733833CD1C2B5B9F6F7E0E48821`（165,976,166 B，SC/R2R）。
相对 FINAL-UI 只改 5 个源码文件：`src\nametitlereturn.cs`（新增）、`src\nameinput.cs`、
`src\win.cs`、`src\program.cs`、`src\f2menu12.cs`（后者即 menu-layout-fix）。

## 2. 部署

1. 目标为 FINAL-UI / menu-layout-fix / namefont / FINAL24 包：用本包 `dq4pc.exe` 覆盖同名文件即可；
   `data\`、`save\dq4_cn.mcr`、`save\dq4_cn2.mcr`、`textures\`、启动器都无需替换。
2. **必须**把本包 `save\states\title_game_cn.bin` 与 `save\states\title_game_jp.bin` 复制到
   `<游戏根>\save\states\`。缺快照不崩：回标题会降级用 boot 快照（重放开场约 40 s，
   日志 `[nametitle] ... level=boot title=0`）；两者都缺则回退原生日文假名输入
   （`[nametitle] FAIL ...`，不写卡、不卡死）。
3. 设置仍写 `<游戏根>\save\dq4pc.ini`；旧 INI 可直接沿用（键语义未变）。
4. 快照与构建绑定：savestate FormatVersion=1，字段增删向后兼容；换构建后建议用同一构建重生成
   （脚本 `build\tmp\nameflow-title\tools\gen_title_states.ps1`，只改 EXE 路径）。

## 3. 回退

| 需求 | 做法 | 实测 |
|---|---|---|
| 整包回退到 menu-layout-fix | 恢复旧 `dq4pc.exe`（sha256 `372D40C5FCE84506507AA6EBC065A70AD70369BAD87EC02485FD14C88CF4C9EE`） | 两版存档/记忆卡/INI 兼容 |
| 整包回退到 FINAL-UI | 恢复 `dq4pc.exe`（sha256 `709EF3AE427E5E140EA9CCD40B85061DAD9937817EF4ADFCA7803CECF3367686`） | 同上 |
| 菜单 12px 全关（回 FINAL24 8px） | `set DQ4_F2MENU12=0` | 见 menu-layout-fix 报告（font2 1288 帧 0 差） |
| 仅 S2 回 8px，S1/S3/S10 保留 12px | `set DQ4_F2MENU12_WINS=S1,S3,S10` | battle/item/speed 三窗与全关 0 差 |
| ESC 回旧语义（取消到原生假名，不回标题） | `set DQ4_NAMEINT_ESC_NATIVE=1` | A/B 用；默认 ESC=回标题 |
| 覆盖标题快照路径 | `set DQ4_TITLE_STATE=<绝对路径>` | 缺失时自动降级 boot 快照 |
| 关闭取名覆盖层（回原生假名输入） | `--name-input-native on`（启动参数） | 既有开关 |

## 4. 已知边界

- **速度提示窗文本**：记录 `48B067AB`（`　消息<FF02>　速度<FF02>　变更`，行首全角空格）与
  `48B06799`（`　是`）为固定排版静态串；`はやい/おそい` 不在 cntext 侧车，仍显示 raw 日文。
  本合并只恢复原生对齐（menu-layout-fix），未改译文（文本线）。
- **标题菜单**：CN 重绘覆盖原生 3 行；JP 原版第 4 项 `せっていをかえる` 不在 CN 重绘表。
  窗口模式 / `DQ4_ENTRY_PROBE=1` 下第 4 行由 PC 设置入口注入为「更改设定」，因此正常游玩
  看到的是 4 行中文标题菜单；纯 headless 无探针时第 4 行仍可能是原生日文（内容问题，待文本线）。
- 设置面板「游」字毛刺为既有字形/渲染问题，本合并未触碰。
- 语言 INI 持久化、退出自动存档静默跳过、DS `--quickstate-test` 退出码 `0xC0000005` 等均为
  FINAL24 时代既有问题（FAILS=0、双卡 sha 不变），非本合并引入。
