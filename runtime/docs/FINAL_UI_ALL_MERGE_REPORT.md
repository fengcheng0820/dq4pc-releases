# FINAL UI/ALL MERGE 报告（final-ui-all-merge）

- 日期：2026-12-08（Asia/Shanghai）；角色：subagent `final-ui-all-merge`（delegated by `lead`）
- 工作目录：`D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`build\tmp\final-ui-all-merge\`（全程未写 live `D:\DQ4_PC_CN`、未写
  `pcport\src` / `pcport\build\dq4pc.exe` / 镜像 / BIOS / 用户存档 / 字库 / 译文 / 宽屏 / 其它 agent 目录；
  结束时 live D exe/侧车 sha256 与时间戳均未变，见 §8）
- 任务：把当前所有已验收 UI/文本候选合并成一个最终 exe，最小 smoke 后交付；**不部署 D**。

## 0. 结论

| 项 | 结果 |
|---|---|
| **最终 exe** | `bin\final\dq4pc.exe`<br>sha256 **`53B5833CA5BD3E0CE01812F86929B024E9E4CD4C2CC87732F95F66225B71A538`**，**166,164,582 B**<br>（SC 单文件 / win-x64 / .NET **8.0.428** / **PublishReadyToRun**） |
| 基座 | `build\tmp\final-lite-merge`（源码 `build\src`，包 `bin\final`，exe **819DC04E**…，166,131,814 B） |
| 源码改动 | 63 个 .cs：**9 改 / 54 逐字节相同 / 0 增 / 0 删**（`evidence\source_audit.json`，verdict PASS） |
| 合并方式 | 3-way（`tools\merge3.py`，difflib 补丁块合并 + 重叠检测）：`win.cs` 三方（status-glyph / ui-systemmenu / dialog-font2）**0 冲突 22 块**；`f2menu12.cs` 三方（church / dialog）**0 冲突 8 块**；`namecenter.cs` 三方（status-list-align / name-center-party）4 处重叠 → 人工合并（两个分支逻辑都保留，见 §2） |
| 最小 smoke | **PASS**：headless 15/15 检查项 + 窗口 F10 系统菜单（A/B）+ F8 toast + 确认弹窗 + CN 5/5（详细 §4–§6） |
| 回退 | 整包：`bin\final\rollback\dq4pc_final-lite_819DC04E.exe`；逐功能环境变量见 §7 |
| 边界 | **未部署 live D**；按任务要求未跑全矩阵（无 8x、无长 FPS、无 388 PNG 全量、无 keybind/nameflow 全量门禁）；取名「性别」窗（G1）本条线只做源码标记审计 + 沿用 dialog 候选证据，未重跑取名流程（见 §9） |

## 1. 合并的候选（全部基于 819DC04E）

| # | 候选 | 候选 exe sha256（前 8） | 合并内容（文件） |
|---|---|---|---|
| 1 | status-glyph-fix | `5D74C326` | CN 文本槽位 pin/dedup + font1 图集 hold/heal（`cntext.cs` / `font1atlas.cs` / `font_service.cs` / `program.cs` / `win.cs` 1 行） |
| 2 | status-list-align | `31A34817` | 强度页左列表左对齐到标题 ink x=28（`namecenter.cs`） |
| 3 | name-center-party | `E3A3BCB5` | 2/3/4 人野外 HUD / 战斗状态栏名字按人数/字数居中（`namecenter.cs`） |
| 4 | ui-systemmenu-fix | `8F679F54` | F10/Alt/Alt+Space 的 Windows 菜单系统键守卫（`win.cs`） |
| 5 | church-font2-all | `C1E7D730` | 教堂服务菜单 S10 改为地图无关的结构门控（`f2menu12.cs`） |
| 6 | dialog-font2-all | `3B07E45C` | 取名性别窗 G1、全部 CN toast/即时存档提示/设置确认弹窗 font2（`f2menu12.cs` / `win.cs` / `settings.cs` / `f8toast12.cs`） |

## 2. 合并实现

### 2.1 直接采用（只有一个候选改动的文件，逐字节等于候选源码）

`cntext.cs` / `font1atlas.cs` / `font_service.cs` / `program.cs`（status-glyph-fix）、
`f8toast12.cs` / `settings.cs`（dialog-font2-all）——`source_audit.json`
`single_candidate_files.*.byte_identical = true`。

### 2.2 `win.cs`：三方合并 0 冲突

`tools\merge3.py` 以 819DC04E 版 `win.cs` 为 base，三方（status-glyph 1 段、ui-systemmenu 5 段、
dialog-font2 16 段）**无重叠**，合并后 22 个改动块（= 三方并集），再 diff 验证每个候选的改动块都在。
合并结果同时含：

- `FontService.OnFrame(p)`（窗口主循环，status-glyph）；
- `WM_SYSCHAR/WM_SYSDEADCHAR/WM_SYSCOMMAND/SC_KEYMENU` 常量 + `sysMenuGuard` +
  `OnKeyDown/OnKeyUp` F10 消费 + `HandleNativeMessage` 吞 `SC_KEYMENU`/`SYSCHAR`（ui-systemmenu）；
- 全 CN toast 走 font2（`DQ4_TOAST_FONT2`）、即时存档提示窗 font2（`DQ4_QUICKNOTICE_FONT2`）、
  截图/测试钩子（dialog-font2）；原有 F8 langtoast / luma / f8toast12 管线保持不变。

### 2.3 `f2menu12.cs`：三方合并 0 冲突

church（S10 结构门控 + `DQ4_F2MENU12_CHURCH`）与 dialog（G1 窗口 + `DQ4_F2MENU12_GENDER`）改动块
相邻但不重叠；合并后同时含 `Id="S10"`（`MapId=-1, WMin=80, WMax=80`）、`Id="G1"`（`D0Hi=0x0002,
WMin/HMin=48/56`）、`Id="S4B"` 以及两个独立回退开关（仅把 dialog §8 注释重编号为 §9，避免与 church §8 重号）。

### 2.4 `namecenter.cs`：人工三方合并（两个逻辑都保留）

两候选都重构了 `OnPrintEnter` 同一区域（4 处重叠块），合并文件（`build\src\namecenter.cs`）采用：

```
OnPrintEnter:
  if (!On) return;                        // DQ4_NAMECENTER=0 全关
  ... 读 a0 / 窗口几何 / trace ENTER ...
  [status-list-align 分支]  CN 模式 + 强度页左列表窗口
      (w==56, wx==8, wy==16, cx==16, cy>=16, h∈{56,72,88,104})
      → pen = wx + w/2 - 8 - ink0（FirstGlyphInk0 实测首字 ink0）→ 左对齐 x=28
      → 成员名行 + 全员行都走此分支；命中即 return
  if (!isName) return;                    // 其余行只处理角色名
  n = NameLen(...)
  [name-center-party 分支]  singleHud(w=48,cx=8) / multiHud(IsMultiMemberHud) / menuRow(w=64|56,cx=16)
      → multiHud 名字区固定 32px；单人/菜单沿用 areaW=w-8-cx → dx=(areaW-8n)/2 居中
```

即：**强度页列表左对齐、HUD/战斗栏（1/2/3/4 人、h=64/50）多人居中、菜单/列表行保持原居中**
三套行为共存；JP 模式（`LangToggle.CnOn=0`）走基座行为；`DQ4_NAMELISTALIGN=0` 只关强度页左对齐。

### 2.5 构建

```
portable .NET SDK 8.0.428 (build\tmp\textfix-records\dotnet)
dotnet publish -c Release -r win-x64 --self-contained true \
  -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true \
  -p:EnableCompressionInSingleFile=false -p:PublishReadyToRun=true
```

R2R 实证（`evidence\source_audit.json` → `build.r2r_images`）：
`obj\…\R2R\dq4pc_merged.r2r.dll` = **89,821,184 B**（sha256 `1EF4BA70…`），
`dq4pc_merged.dll` = 2,105,344 B；publish 0 warning（`logs\publish_r2r.log`）。

## 3. 交付包

```
build\tmp\final-ui-all-merge\
├─ bin\final\                        ★ 交付包（可直接覆盖到 D:\DQ4_PC_CN）
│  ├─ dq4pc.exe                      sha256 53B5833C…（166,164,582 B）
│  ├─ data\                          与基座逐字节相同（fontdb/font1_8x14/cntext 金币侧车 011B6B49…/nameinput）
│  ├─ gpu_ds.dll / spu_ds.dll / System.Text.Encoding.CodePages.dll / uitranslate.bin
│  ├─ play_cn*.cmd / _dq4env.cmd / save\dq4_cn(.2).mcr   （运行时文件，取自基座包）
│  ├─ README.txt / docs\（本报告 + DEPLOY_ROLLBACK + SHA256SUMS + candidates\ 各候选原始报告）
│  ├─ rollback\dq4pc_final-lite_819DC04E.exe           （合并前 exe，166,131,814 B）
│  ├─ patch\final-ui-all-merge_vs_819DC04E.patch（9 文件，diff + manifest）+ 6 个候选原始补丁
│  ├─ evidence\（smoke JSON/日志/CN 对比/sysmenu probe/source_audit.json）
│  └─ shots\（ev_*.png 最小冒烟证据图）
├─ build\src\                        合并后源码（63 .cs）+ Dq4Pc.FinalUiAllMerge.csproj
├─ out\sc_r2r\dq4pc_merged.exe       = bin\final\dq4pc.exe
├─ states\ / cards\                  冒烟用状态/记忆卡副本（私有副本）
├─ tools\                            合并/构建/组包/冒烟/测量脚本（可复跑）
├─ work\                             全部冒烟 run 目录（run.log + shots）
└─ STATUS.md / REPORT.md
```

**部署**：把 `bin\final\` 内容覆盖到 `D:\DQ4_PC_CN\`（exe 同名替换；`data\` 与基座逐字节相同，
仅 exe 变化）。**本次未部署**。

## 4. 最小冒烟（全部 PASS；命令见 `tools\`，原始数据 `work\smoke`、`work\cn`、`work\runs`）

### 4.1 headless（`tools\smoke_headless.ps1` → `tools\measure_smoke.py`；15/15 PASS）

| 项 | 结论 | 证据 |
|---|---|---|
| 1x 强度页标题停留 10s 稳定 | **PASS**：开页后 f260–f880（≈10.3 s）标题带 **0 px 漂移**；32 帧与 819DC04E 基座标题带 **0 px 差**；标题「强度」ink 起点 x=**28** | `measure.json` A、`shots\ev_stat_title_10s_strip.png` |
| 强度页列表 x=28 左对齐 | **PASS**：title / 成员名（4 字名）/ 全员 行 ink 起点 x=**28 / 28 / 28** | `measure.json` B、`shots\ev_stat_list_1x.png` |
| 1 人野外 HUD / 战斗名字居中 | **PASS**：offset **0.0 / 0.0 px**（名字区中心 216 / 32） | `measure.json` C |
| 4 人野外 HUD 名字居中 | **PASS**：4 列 offset 0/0/0/**−0.5** px；基座同场景 −8/−4/0/−8.5 | `shots\ev_field4p_final_vs_base.png` |
| 4 人战斗 h=64 名字居中 | **PASS**：4 列 offset 0/0/0/**−0.5** px；基座 −8/−4/0/−8.5 | `shots\ev_battle4p_h64_final_vs_base.png` |
| 4 人战斗 h=50（结算/无等级行） | **PASS**：同上（h=50 变体）；基座同样偏差 | `shots\ev_battle4p_h50_final_vs_base.png` |
| 教会 font2（S10） | **PASS**：真实教堂地图 0xEB：`win=S10` 44 行、12px `x=196` 12 行；地图 0x77（非 0xEB，模拟其它章节）同样 44/12 行 → 结构门控地图无关 | `measure.json` F、`shots\ev_church_font2_s10_crop.png` |
| 金币单位 `Ｇ` | **PASS**：unit 字格 (208,80)-(224,91) 与基座 **0 px 差**、整帧 **0 px 差**；`Ｇ` ink 列 run=[209,213]；末帧与 final-lite 金币侧车参考帧 **逐字节相同** | `shots\ev_gold456_final_vs_base.png` |
| F5/F9（quickstate） | **PASS**：`[quickstate-test] FAILS=0`、10 条 PASS、inline FAIL=0、双卡镜像未被写 | `evidence\quickstate_console.txt` |
| 4x 启动一次 | **PASS**：boot 快照 → 标题 3600 帧（DS res4/scanout4，1024×960），exit=0，末帧非黑 | `shots\ev_startup_4x.png` |
| 全部 run exit | **PASS**：17/17 run exit=0 | `evidence\smoke_runs.json` |

### 4.2 窗口（真实 Win32 消息）

| 项 | 结论 | 证据 |
|---|---|---|
| **设置 F10→Down 不弹 Windows 菜单** | **PASS（A/B）**：合并版全程 `GetGUIThreadInfo` flags=**0x0**（menuDetected=false），F10 后面板打开、Down 连续切页（01/02/03 窗口帧 sha 各不相同）、Alt+Enter/F11/F8/Alt+Space/重开 F10 全部 0x0。基座 819DC04E 同流程 F10 后 flags=**0xC**（GUI_INMENUMODE\|GUI_SYSTEMMENU），01–05 帧全部同一 sha（画面被系统菜单冻结） | `evidence\sysmenu_*_summary.json / _menu_probe.txt`、`shots\ev_f10_*.png` |
| **F8 提示 font2** | **PASS**：日志 `[langtoast] font2 12x13 lines=.. text=.. frame=..`（CN↔JP 双向）；强制矢量运行无 font2 行、截图风格不同 | `evidence\f8win_runs.json`、`shots\ev_f8_toast_font2.png / ev_f8_toast_vector.png` |
| **短确认弹窗 font2** | **PASS**：设置面板脚本流跑完 18 帧截图；保存确认框（3 行 band）与动作确认框（4 行 band）的 y 行带 / x ink 范围 / 文字宽度 / 居中量与 dialog-font2-all 候选参考帧**完全一致（maxΔwidth=0, Δcenter=0.0）**，全部在窗内 | `evidence\measure_confirm_console.txt`、`shots\ev_confirm_save_1x.png / ev_confirm_action_1x.png` |

### 4.3 CN 5/5（1x soft，官方 harness 一条）

**PASS 5/5，26.85 s**：`RESULT: PASS (5/5 scenes passed)`，`cn_glyphs_used=1860`；
逐场统计与 final-lite 基线完全一致（lookupCn 88/254/22/486/390）；end frames 精确；
**97/97 PNG 与 final-lite（819DC04E）参考逐字节相同（0 帧差异）** → 合并没有改变这些场景的任何像素。
证据：`evidence\cn_accept_1x_soft_console.txt`、`evidence\cn_vs_final_lite_reference.json`、
`shots\ev_cn_*.png`。

## 5. 环境变量回退（无需换 exe）

| 功能 | 回退开关 |
|---|---|
| CN 文本 pin / 同记录复用 / font1 hold / font1 heal | `DQ4_CNTEXT_PIN=0`、`DQ4_CNTEXT_DEDUP=0`、`DQ4_FONT1ATLAS_HOLD=0`、`DQ4_FONT1ATLAS_HEAL=0` |
| 名字行处理 | `DQ4_NAMECENTER=0`（全部）；`DQ4_NAMELISTALIGN=0`（只关强度页左对齐） |
| Windows 系统菜单守卫 | `DQ4_SYSMENU_GUARD=0` |
| font2 窗口切换 | `DQ4_F2MENU12=0`（全关）；`DQ4_F2MENU12_CHURCH=0`（只关教堂 S10）；`DQ4_F2MENU12_GENDER=0`（只关性别窗 G1） |
| toast / 即时存档提示 / 确认弹窗 | `DQ4_TOAST_FONT2=0`、`DQ4_LANGTOAST_FONT2=0`、`DQ4_QUICKNOTICE_FONT2=0`、`DQ4_PANEL_CONFIRM_FONT2=0` |

## 6. 复跑

```
tools\merge3.py            # win.cs / f2menu12.cs 三方合并（namecenter 为人工合并）
tools\build_exe.ps1 -R2R   # .NET 8.0.428 SC/R2R 重建
tools\assemble_final.ps1   # 组包（exe/data/rollback/patch）
tools\smoke_headless.ps1   # 17 个 headless run（final + 必要 base A/B）
tools\measure_smoke.py     # 15 项像素/日志判定
tools\run_window_menu.ps1  # F10→Down 系统菜单（final / base A/B）
tools\smoke_window_f8.ps1  # F8 toast font2 vs 矢量
tools\run_panel_confirm.ps1 + tools\measure_confirm_run.py  # 确认弹窗 font2
tools\run_cn_accept.ps1    # CN 5/5（1x soft；写 work\cn）
tools\source_audit.py      # 源码树审计 + 合并完整性 + R2R 实证
tools\compose_evidence.py  # 证据图
```

## 7. 回退

1. **整包**：用 `bin\final\rollback\dq4pc_final-lite_819DC04E.exe` 覆盖 `dq4pc.exe`
   （sha256 `819DC04E99376BD528A0BF9C8505B53AEF91725B7641B4409F5548059A0AB8E2`，166,131,814 B）；
   `data\` 与基座相同，无需改动。
2. **单功能**：见 §5 环境变量（全部可运行时切换，已由各候选实测等价）。
3. **源码**：`patch\final-ui-all-merge_vs_819DC04E.patch`（反向应用可回基座源码；
   各候选原始补丁在同目录 `cand_*.patch`）。

## 8. 纪律与边界

- **未部署 live D**：本任务全程只写 `build\tmp\final-ui-all-merge\`。开工/收工的 live 状态：
  `D:\DQ4_PC_CN\dq4pc.exe` = `819DC04E…`（166,131,814 B，LastWrite 2026-12-08 10:18:32）、
  `data\cntext\cntext_inject.bin` = `011B6B49…`（详见 `evidence\live_d_state.json`）。
- 未改 `pcport\src`、`pcport\build\dq4pc.exe`、镜像/BIOS/存档/字库/译文/宽屏、其它 agent 目录；
  测试用状态/记忆卡全部是 `states\`/`cards\` 私有副本，唯一 tag 命名。
- **未跑全矩阵**（按任务要求只做最小冒烟）：无 8x、无长时 FPS、无 388 PNG 全量矩阵、
  无 keybind/panel/nameflow 全量门禁；这些在 6 个候选各自报告中已分别 PASS。
- 3/4 人 HUD/战斗状态为合成状态（RAM 队伍注入）；真实 2 人存档在 name-center-party 候选报告已验证。
- 取名「性别」窗（G1）本条线未重跑取名流程：`f2menu12.cs` 中 G1 与 dialog 候选逐行一致
  （`source_audit.json` feature_markers），但实际像素验证见 dialog-font2-all 候选报告。
- `--quickstate-test` 为无头自测；未做真人窗口 F5/F9 手感复测。
