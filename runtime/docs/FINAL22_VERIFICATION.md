# FINAL22 验收报告（门禁矩阵 + 证据路径）

- 日期：2026-12-07 · 角色：FINAL22 合并/验收（delegated by lead）
- 被测包：`build\tmp\final22merge\bin\final22`（exe `C7843B69…F7D9`，165,591,149 B）
- 对照：
  - **F21 official** = FINAL21 官方包 exe `58DF74DD…`（165,566,573 B，只读引用）
  - **base** = 用 FINAL22 的 csproj/构建环境从 **FINAL21 源码** 重建的对照 exe
    `9E6F76B2…`（165,566,573 B）——用于隔离「合并效果」与「构建环境差异」
- 所有运行写入 `build\tmp\final22merge\work\`；未改 live/D/其它 agent 目录，未改用户存档
  （state/mcr 全为只读副本）。

## 0. 结论总表

| # | 门禁 | 结果 | 关键数字 |
|---|---|---|---|
| 1 | **1x CN 验收 5/5** | **PASS** | 结束帧 10301/8321/8762/8100/10928 全精确；0 halt/unimpl；map 0xEB/0x6C；saves=29；新 S02 |
| 2 | **1x 像素 97/97** | **PASS** | 候选 vs FINAL21 官方包 **97/97 逐字节相同**（同 native SPU 口径） |
| 3 | 1x_soft 5/5 + 像素 | **PASS** | 5/5 PASS；与 FINAL21 官方包 **97/97 相同** |
| 4 | 4x / 8x 5/5 + 像素 | **PASS（1 帧已知差）** | 5/5 PASS（结束帧精确/map 正确）；像素 **96/97**，唯一差异 churchsave f450 属 cap 修复的 1 帧相位差（非功能） |
| 5 | wide4x / wide6x 5/5 + 像素 | **PASS** | 5/5 PASS；**97/97 逐字节相同** |
| 6 | **JP title** | **PASS** | 5/5 逐字节相同；`[end] frames=4321 cycles=2439118402` 三 exe 全同 |
| 7 | **qsave3 slot3（真 F9）** | **PASS 4/4** | A 1x: map 0xEF pos(-2800,1100)；B 8x 零拷贝: 同；C 回退 `DQ4_STATE_KEEP_PAD=1`: map 0xEB 卡住；D 按住 Up F5→F9→Down: map 0xEF |
| 8 | **F8 语言切换（headless + 真窗口）** | **PASS** | headless：menu 切换前 8/8 与纯 CN、切换后 12/12 与纯 JP；battle 切换后 34/34；真窗口 F8: CN→JP(f335)、JP→CN(f495) |
| 9 | **战斗胜利字形** | **PASS** | 候选 vs battlemsg 候选 exe **180/181 逐字节相同**（唯一 DS 1x 4×4px/f10 瞬态，GL 11/11 全同）；胜利行 bbox(16,181)-(99,192) 显示「打倒了魔物群！」（FINAL21 显示旧「伤害！！莱安受」） |
| 10 | **转场** | **PASS** | slot0 重放 CD 命令 **94→10**、最后 CD 帧 **418.5→90.5**；DS4x 同值；`DQ4_BT_DS_CAPFIX=0` 回退 94/418.5；新鲜遇敌 f150 前与基线逐字节相同、f174 起候选已进战斗背景（基线仍在旋转；f190 对照图） |
| 11 | **native 0 break** | **PASS** | `break_repro_8x` DS1x native: **0 break ×1**（基线 8 break）、legacy 0；`frames=14557 cycles=8217135370` 与修复前一致 |
| 12 | **音频 60s soak** | **PASS** | native & legacy 各 60s：fps 60.0、underruns=0 / ringdrops=0 / stalls=0 / waveOut drops=0；tap 边界 vs 内部样本差 **129.8 vs 130.6**（native）/ 128.7 vs 129.1（legacy），isolated clicks=0 |
| 13 | **F2 / ESC / 尺寸** | **PASS** | 4x F2=1024x960、8x=2048x1920、wide4x=1704x960、wide6x=2556x1440；ESC 弹出确认不退出（still_alive） |
| 14 | **nameflow** | **PASS 6/6** | L_en/L_jp：exit=0、fallback=0、gamepad typed ok=1、hero/gender 字节精确 |
| 15 | **双卡** | **PASS** | 全部验收挂 `--memcard`+`--memcard2`；churchsave saves=29、新 S02；qsave 双卡读档正常 |
| 16 | **包/启动器** | **PASS（1 项按设计）** | 包根 cwd 1x GL run exit 0 / 0 halt / 0 unimpl；24 个启动器 -dry-run：23 PASS，`play_cn_framework.cmd` 因未随包提供 `dq4pc_framework.exe` 不可用（与 FINAL21 包行为相同，按设计） |

**总判定：FINAL22 门禁全部通过**；唯一已知差异是 4x/8x 的 1 帧非功能相位差（§3.1）。

## 1. CN 验收（5 场景 × 6 档）

命令：`tools\run_cn_accept.ps1`（FINAL21 同款 5 场景/时间线，native SPU 默认）。
证据：`work\cn22\{cand,base}_<tier>_{shots,logs,run}`、`work\cn22\*_logs\*.log`。

| 档位 | 候选 5/5 | 结束帧（5 场景） | 候选 vs F21 official | 备注 |
|---|---|---|---|---|
| 1x（DS） | PASS | 10301 / 8321 / 8762 / 8100 / 10928 | **97/97** | 逐字节零回归 |
| 1x_soft | PASS | 同上 | **97/97** | 软件渲染 |
| 4x | PASS | 同上 | **96/97** | 唯一差 churchsave/frame_00450（1 帧相位，见 §3.1） |
| 8x | PASS | 同上 | **96/97** | 同上 |
| wide4x | PASS | 同上 | **97/97** | |
| wide6x | PASS | 同上 | **97/97** | |

每档均校验：exit=0、结束帧精确、0 halt、0 unimpl、cnfont active=1；
churchsave RAM `0x800FF960=0xEB`、battle `=0x6C`、新 `BISLPMP86916DQ4-S02` 均在（见
`work\cn22\cand_*\run\ram_*.bin` 与 cards）。

## 2. 语言/战斗/转场/音频/native 专项

### 2.1 F8 运行时 CN<->JP（langtoggle）
- headless（`tools\gate_lang22.ps1`，GL 1x，FINAL21 验收时间线）：
  - menu（state_town1，f160 切换）：切换前 cn vs tj **8/8 相同**；切换后 jp vs tj **12/12 相同**；
    反向 tc：切换后 cn vs tc **12/12 相同**。
  - battle（state_bat_ok，f300 切换）：切换前 cn vs tj **15/15**；切换后 jp vs tj **34/34**、
    cn vs tc **34/34**。
  - 日志：`[lang] mode CN -> JP (hotkey/script)`、`[lang] mode JP -> CN`；JP 模式
    `[lang] runtime language=JP available=1`。
- 真窗口（`tools\gate_window22.ps1`，1x GL，真实键盘消息）：F8 后
  `[lang] hotkey: request -> 日文原文`、`mode CN -> JP (hotkey) toggles=1 frame=335`；
  再按 F8 → `mode JP -> CN toggles=2 frame=495`。证据 `work\win22\f8_1x\window.log`。

### 2.2 战斗胜利字形（battlemsg）
- 输入：`battlemsg-fix\states\state_bat_ok.bin`，DS1x，legacy SPU，1800 帧/每 10 帧截图，
  FINAL21 验收战斗按键节奏（`tools\gate_battlemsg22.ps1`）。
- 结果：
  - 候选 vs battlemsg 候选 exe：**180/181 逐字节相同**；唯一差 `frame_00010` 的 4×4 px（9 px）
    DS 1x 瞬态（GL 渲染下候选/msgfix/基线 11/11 全同 → 与 guest 逻辑无关；CAPFIX=0 复测仍在）。
  - 候选 vs FINAL21 官方：149/181 相同；差异帧 = 胜利/结算消息行（f1500–1790，25 帧）+ f10
    4×4 瞬态 + final.png；battlemsg 修复的预期可见变化。
  - 可视对照：`work\battlemsg22\victory_msg_row_A_B_C.png`（FINAL21 官方 / base / 候选 的 6×
    放大消息行）→ 候选显示「打倒了魔物群！」，另两行仍是旧的「伤害！！莱安受」。
  - 差异 bbox（候选 vs FINAL21 官方, f1560）= **(16,181)-(99,192)**，与 battlemsg 报告一致。

### 2.3 战斗转场（battletrans）
- slot0 转场重放（`battletrans-fix\states\slot0_user.bin`，`DQ4_CDCMDLOG=1`，DS1x，700 帧）：
  | 配置 | CD 命令数 | 最后 CD 命令帧（相对取档） |
  |---|---|---|
  | FINAL21 基线 exe | 94 | 418.5 |
  | **FINAL22 候选** | **10** | **90.5** |
  | 候选 + `DQ4_BT_DS_CAPFIX=0` | 94 | 418.5 |
  | 候选 DS4x | 10 | 90.5 |
- 新鲜遇敌（`state_battle1` + Down 120，逐帧截图）：f0–f150 候选与基线**逐字节相同**；
  f174 起分离；**f190 候选已是战斗背景+怪物，基线仍在旋转特效**；f239 候选显示 CN「史莱姆出现了！」。
  证据：`work\runs\enc_{cand,base}\shots`、`work\trans22_f190_cand_base_f239.png`。
- 日志可见 `[battletrans-fix] gpu_ds timing cap default = 200000 cycles`。

### 2.4 native SPU 安全性（spunative）
- `break_repro_8x` DS1x 60 帧：
  | 构建 | SPU | break 行数 | 结束 |
  |---|---|---|---|
  | FINAL22 候选 | native | **0** | frames=14557 cycles=8217135370 |
  | FINAL22 候选 | legacy | 0 | 同上 |
  | base（FINAL21 源码） | native | **8**（复现） | 同上 |
  | base | legacy | 0 | 同上 |
- native 后端确认：日志 `[spu-native] native SPU backend active (state_v=1)`。

### 2.5 音频 60s soak（native & legacy）
- 窗口 + waveOut（GL1x，`state_town1`，`DQ4_AUDIO_DIAG_FILE` + `--wav-device` tap）：
  | 口径 | fps | avg/p95 | underruns | ringdrops | stalls | waveOut drops |
  |---|---|---|---|---|---|---|
  | native | 60.0 | 16.66ms / 17.51ms | 0 | 0 | 0 | 0 |
  | legacy | 60.0 | 16.66ms / 17.51ms | 0 | 0 | 0 | 0 |
- tap 分析（`spunative-align\tools\analyze_tap.py`，60s 完整 WAV）：
  native 边界 mean 129.82 vs 内部 130.57（max 1049/1598）；legacy 128.69 vs 129.10；
  isolated click candidates = 0（修复前边界 371.2 / max 12969）。
- 证据：`work\soak22\{native_gl,legacy_gl}\{window.log,audio_diag.txt,device_tap.wav}`。

## 3. 像素/功能门禁

### 3.1 4x/8x 唯一已知差异
- `churchesave/frame_00450.png`：候选 vs FINAL21 官方 4x/8x 不同（1024×960 下局部相位差）。
- 归因：battletrans cap 修复让 GPU pacing 在存档场景产生 1 帧相位差（battletrans 报告已披露
  「4x 4/97 帧非功能像素差」；FINAL22 与 FINAL21 同环境下为 1/97）。1x/1x_soft/wide 全档 0 差。
- 若要 4x 也逐字节 0 差：`set DQ4_BT_DS_CAPFIX=0`（代价 = 转场恢复 FINAL21 长转场）。

### 3.2 JP title
- `nexttitleentry\state_title_bootmenu.bin` + `--gpu-hw` 120 帧/4 张截图：
  FINAL21 官方 / base / 候选 **5/5 逐字节相同**，`[end] frames=4321 cycles=2439118402` 全同。

### 3.3 qsave3 / F5/F9 / 双卡 / ESC / F2
- qsave（真窗口真实按键，用户 slot3 只读副本 + 双卡）：
  A 1x GL：F9 → Down 1.6s → **map=0xEF pos(-2800,1100)**（走出教堂）；
  B 8x 零拷贝：同 A；
  C `DQ4_STATE_KEEP_PAD=1` 回退：**map=0xEB pos(0,-292)**（复现旧卡住行为）；
  D 按住 Up → F5 → F9 → Down：**map=0xEF**（不 re-lock）。
  日志含 `pad neutralized on load: dropped stale held buttons 0x0010`。
- F2/ESC（真窗口）：4x 1024×960、8x 2048×1920、wide4x 1704×960、wide6x 2556×1440（见 §4）；
  ESC 后进程仍在（退出确认框，默认「否」）。
- 双卡：所有验收/窗口用例均挂双卡；churchsave saves=29 + 新 S02。

### 3.4 nameflow
- L_en / L_jp 各 2600 帧 headless：6/6 PASS（exit=0、fallback=0、gamepad typed ok=1、
  hero 字节 `828882858140828F` / `82A082A200000000`、gender 0x41/0x81 精确）。

## 4. F2 截图尺寸（真窗口，F2 后读 `[shot]` PNG 尺寸）

| 档位 | 期望 | 实测 |
|---|---|---|
| 4x | 1024×960 | **1024×960 PASS** |
| 8x | 2048×1920 | **2048×1920 PASS** |
| wide4x | 1704×960 | **1704×960 PASS** |
| wide6x | 2556×1440 | **2556×1440 PASS** |

ESC：4x / 8x / wide6x 发送 ESC 后进程仍在（退出确认框，默认「否」；`still_alive=True`）。
证据：`work\win22\f2_*\window.log`（wide4x 的 F2 复测见 `work\win22\f2_wide4x\window.log`）。

## 5. 包与启动器

- 包根 cwd 实测（GL1x，state_town1 +120 帧）：exit=0、0 halt、unimpl=0、
  `[end] frames=8322 cycles=4697602905`。
- 24 个启动器 `-dry-run -nopause`：23 PASS；`play_cn_framework.cmd` 报
  `dq4pc_framework.exe not found`（该 fallback exe 不随包提供；FINAL21 包同样行为）。
- 包内哈希：`data\cntext\cntext_inject.bin` v160 `94876D87…`、
  `uitranslate.bin 7E22C1CB…（376 B）`、`fontdb_font2.bin 117E2300…`、
  `gpu_ds.dll A803829C…`、`spu_ds.dll EF7DBC31…`。

## 6. 证据索引（相对 `build\tmp\final22merge\`）

```
work\cn22\                      CN 验收 6 档 × (候选, 基线) 截图/日志/RAM
work\runs\brk_*\                native/legacy break 复现
work\runs\tr_*                  slot0 转场重放（CD 日志）
work\runs\enc_{cand,base}\      新鲜遇敌逐帧截图
work\runs\bm_*\                 battlemsg A/B（F21官方/base/候选/battlemsg候选）
work\battlemsg22\crops\         胜利消息行裁剪 + victory_msg_row_A_B_C.png
work\lang22\                    F8 切换 4 变体 × menu/battle 截图
work\win22\                     F8 真窗口 / F2 尺寸 / ESC 日志与截图
work\qsave22\                   F5/F9/双卡/回退 4 用例日志 + 结束 state
work\soak22\                    60s native/legacy soak（log/diag/tap）
work\jp22\                      JP title 三方截图
work\nameflow22\                nameflow 6/6
work\pkgroot\                   包根 cwd 冒烟
```
