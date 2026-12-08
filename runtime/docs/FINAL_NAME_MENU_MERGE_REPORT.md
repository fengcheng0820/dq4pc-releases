# FINAL-NAME-MENU 合并报告（nameflow-keys 按键线 + nameflow-title 回标题 + menu-layout-fix）

- 角色：`final-name-menu-merge`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`build\tmp\final-name-menu-merge\`
  未改 live `pcport\src` / `pcport\build\dq4pc.exe` / `D:\DQ4_PC_CN` / 镜像 / 存档 / 译文 / 字库 / 侧车 / 其它 agent 目录。
- 日期：2026-12-07 17:5x–18:2x（Asia/Shanghai）

## 0. 结论

| 项 | 结果 |
|---|---|
| **候选 exe** | `bin\final\dq4pc.exe` **sha256 `A4739735377CD2F217CD521F0DD1C63FE0470733833CD1C2B5B9F6F7E0E48821`**，165,976,166 B（SC/R2R .NET 8 单文件） |
| 源码差异 | 相对 nameflow-title 合并树只改 **`src\f2menu12.cs`**；相对 FINAL-UI 709EF3AE 改/新增 **5 个文件**：`nametitlereturn.cs`(新)、`nameinput.cs`、`win.cs`、`program.cs`、`f2menu12.cs` |
| 构建可复现 | 用**未改动**的 nameflow-title 合并树原样重建 = `AD640AC3A0BD08F69BDFCEC8562D03A260F1B96139C969FD38CE528012387DC4`（165,972,070 B），与既有合并 exe 逐字节相同 |
| 回标题 | 键盘 ESC / 手柄空名取消 → 同进程标题快照回标题；62/62 checks 全绿；卡 sha 不变、saves=0、无 write/submit/建书；回标题后同进程 Down+Circle 可再次打开取名覆盖层 |
| 菜单排版 | P0 三窗（战斗道具/早期主指令/速度提示）与 `DQ4_F2MENU12=0` 逐像素 **0 差**；完整 6 指令窗与 FINAL-UI 默认 **0 差**；S1/S3/S10/status 逐帧 **0 差** |
| 回退 | `DQ4_F2MENU12=0` / `DQ4_F2MENU12_WINS=S1,S3,S10` / `DQ4_NAMEINT_ESC_NATIVE=1` / `DQ4_TITLE_STATE`；整包回退恢复旧 exe |

## 1. 基座与输入

- 基座：`build\tmp\nameflow-title\merge\src`
  = FINAL-UI `709EF3AE…` src + `nameflow-keys\deliver\nameinput.cs`（seam body 替换为 title 实现）
  + `nametitlereturn.cs` + `win.cs`/`program.cs` 各 1 处游戏线程接线；对应合并 exe
  `AD640AC3…`（165,972,070 B，`build\tmp\nameflow-title\merge`）。
- 菜单修复输入：`build\tmp\menu-layout-fix\src\f2menu12.cs`（sha256 `61BC746E25F3A7FC98DF7DCE679DFDDE36BE371595C59E2DE4B9AC03944213D2`，
  相对 FINAL-UI 唯一差异文件）；对应 exe `372D40C5…`（165,918,801 B）。
- 标题快照：`build\tmp\nameflow-title\states\title_game_cn.bin`（`F16A0A64…594D01D7`）/
  `title_game_jp.bin`（`A61557C7…BEE0B3`），frame 2050、无卡、meta.lang=cn/jp。

## 2. 合并操作（可审计）

1. `src\` = 基座 `merge\src` 的完整副本（含 `src\gen\Recomp.cs`、`RecompTable.cs` 等生成文件，60 文件）；
2. 用 menu-layout-fix 的 `f2menu12.cs` **整文件覆盖**；
3. 源码差异核对（逐文件 sha256）：
   - final vs 基座 merge：**只有 `f2menu12.cs`**；且 final 的 `f2menu12.cs` 与 menu-layout-fix 源 sha 相同；
   - final vs FINAL-UI：**恰好 5 个预期文件**（上表），其余 55 文件逐字节相同；
   - final vs menu-layout-fix：`nameinput.cs`/`nametitlereturn.cs`/`win.cs`/`program.cs`（即 keys+title 层）。
4. 用同一 csproj（`Dq4Pc.Merged.csproj`，AssemblyName `dq4pc_merged`）与同一便携 dotnet 8.0.428
   构建 SC/R2R 单文件；基座原样重建先复现 `AD640AC3…`，再做 f2menu12 覆盖构建 → `A4739735…`。
   （exe 体积差 +4,096 B，与 menu-layout-fix 相对 FINAL-UI 的 +4,068 B 同量级，来源为 f2menu12 代码差异。）
5. 包内 exe 以 `dq4pc.exe` 名发布（构建名 `dq4pc_merged.exe` 仅文件重命名，内容 sha 不变；
   与 FINAL-UI / menu-layout-fix 包同一做法）。

## 3. 包组成（`bin\final`，108 个内容文件 + `SHA256SUMS.txt` = 109 文件，约 178.9 MB）

- 骨架：menu-layout-fix 包（= FINAL-UI 84 文件骨架 + menu-layout-fix 文档/证据/补丁）逐文件复制，
  仅替换 exe；
- 新增 `save\states\title_game_cn.bin`、`title_game_jp.bin`（回标题快照）；
- 新增 `docs\FINAL_NAME_MENU_MERGE_REPORT.md`、`FINAL_NAME_MENU_VERIFICATION.md`、
  `FINAL_NAME_MENU_DEPLOY_ROLLBACK.md`、`NAMEFLOW_KEYS_REPORT.md`、`NAMEFLOW_KEYS_ROLLBACK.md`、
  `NAMEFLOW_TITLE_REPORT.md`；
- 新增 `docs\patches\final_name_menu_vs_finalui.patch`（5 文件完整 diff）、
  `docs\patches\final_name_menu_vs_nameflow_title_merge.patch`（本次唯一增量 f2menu12）、
  `docs\patches\nameinput_title_block.cs.txt`（nameflow-keys 合并用的 production 块）；
- 新增 `docs\evidence\`：标题菜单基线/ESC 回标题后/回标题后 Down+Circle、P0 三窗 A/B、完整 6 指令窗；
- `README.txt` 更新为 FINAL-NAME-MENU 头 + 历史 README 原文；重生成 `SHA256SUMS.txt`（自校验 PASS）。

## 4. 一致性 / 兼容性

- 快照由 FINAL-UI 构建生成（frame 2050，DQ4_ENTRY_PROBE=1，含 4 行 PC 标题菜单）；本候选
  `Savestate.Load` 校验通过（`[nametitle] loaded frames=2050 … level=title`），说明 savestate FormatVersion
  兼容；savestate 相关源码未改动。
- 记忆卡：回标题前后 1/2 号卡对象原字节保留并插回；全程不 Flush，卡 sha 前后一致。
- 未改 `data\`、字体、cntext、uitranslate、启动器脚本；`SHA256SUMS.txt` 里骨架文件与 menu-layout-fix 包相同。

## 5. 已知文本缺口（本合并未改，均非本线引入）

1. **速度提示窗 raw 日文**：记录 `48B067AB`（`　消息<FF02>　速度<FF02>　变更`，行首全角空格 U+3000/码 0xE048）
   与 `48B06799`（`　是`）；`はやい/おそい` 不在 cntext 侧车，仍显示 raw 日文。menu-layout-fix 只恢复
   原生对齐（8px），文本需文本线补译/定位。
2. **标题菜单 3 行**：CN 标题菜单重绘只覆盖原生 3 行（开始冒险/创建冒险之书/删除冒险之书）；
   JP 原版第 4 项 `せっていをかえる` 不在 CN 重绘表。窗口模式 / `DQ4_ENTRY_PROBE=1` 时第 4 行由
   PC 设置入口注入为「更改设定」，因此正常游玩是 4 行中文；纯 headless 无探针路径第 4 行仍可能是日文。
3. **设置面板「游」字毛刺**：既有字形/渲染问题，本合并未触碰。

## 6. 风险 / 限制

- 标题快照必须随包（`save\states\`）；缺失时回标题自动降级 boot 快照（重放开场约 40 s）或原生假名输入，
  属体验降级，不写卡、不崩。
- 键盘 ESC 语义为「回标题」（用户需求）；需要旧行为时 `DQ4_NAMEINT_ESC_NATIVE=1`。
- 城镇 8 字取名（mode8）进行中不允许回标题（`CanReturn` 拒绝），避免把城镇命名事件回滚。
- 未做进程重启备选；未改译文/字库/镜像/侧车。
