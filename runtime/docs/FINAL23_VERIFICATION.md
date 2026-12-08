# FINAL23 验收报告（门禁矩阵 + 证据路径）

- 日期：2026-12-07 · 角色：FINAL23 合并/验收（agent `final23merge`，delegated by lead）
- 被测包：`build\tmp\final23merge\bin\final23`（exe `3A04DCA8…158FC1`，165,623,917 B；58 文件）
- 对照：
  - **F21 official** = FINAL21 官方包 exe `58DF74DD…`（只读引用）
  - **F22 official** = FINAL22 官方包 exe `C7843B69…`（只读引用；FINAL23 的直接基座）
  - **audiofix cand** = audiofix 候选 exe `02DDEF22…`（FINAL21+spunalign+audiofix，音频行为等价对照）
- 所有运行写入 `build\tmp\final23merge\work\`；未改 live `src\`/`D:\DQ4_PC_CN\`/`build\dq4pc.exe`/
  `final22merge\`/`audiofix\`/其它 agent 目录（state/mcr 全为只读副本或私有拷贝）。

## 0. 结论总表

| # | 门禁 | 结果 | 关键数字 |
|---|---|---|---|
| 1 | **合并 22/22 hunk** | **PASS** | 全部 offset 0、0 rejected/0 fuzz；audio.cs 去 BOM 正文 == audiofix 候选 `0620CBE9…`；其余 54 源文件逐字节 == FINAL22 |
| 2 | **构建** | **PASS** | SC/R2R，0 warning / 0 error；exe `3A04DCA8…158FC1`（165,623,917 B） |
| 3 | **1x CN 97/97** | **PASS** | vs FINAL21 官方 **97/97**；vs FINAL22 官方 **97/97** 逐字节相同 |
| 4 | **CN 6 档 5/5** | **PASS 30/30 场景检查** | 1x/1x_soft/4x/8x/wide4x/wide6x 全 PASS；结束帧 10301/8321/8762/8100/10928 全精确；0 halt/unimpl；map 0xEB/0x6C；saves=29；新 S02 |
| 5 | 像素 vs FINAL21（全档） | **PASS（1 已知差）** | 1x/1x_soft/wide4x/wide6x **97/97**；4x/8x **96/97**（唯一差 = FINAL22 已披露的 churchesave f450 1 帧 cap-fix 相位差，非音频） |
| 6 | **音频 60s soak（native/legacy）** | **PASS** | 双后端 deviceIdle=**0ms**、underruns=0、ringdrops=0、stalls=0、starvedSubmits=0、qMax=3x、submitGapMax=63ms、fadeins=0；fps 59.7–60.0 |
| 7 | **设备 tap click** | **PASS** | native 边界/内部 delta 均值 **130.5/130.5**（max 1019/1715）；legacy 134.6/129.0（max 1094/1677）；孤立 click **0**；delta>16000 **0** |
| 8 | **JP title** | **PASS** | 5/5 逐字节相同（vs FINAL21 与 FINAL22）；三方 `frames=4321 cycles=2439118402` 全同 |
| 9 | **F8 语言切换** | **PASS** | headless menu/battle 双向逐字节收敛（7/7、11/11、14/14、33/33）；4 变体 ×2 场景 vs FINAL22 各 22/22、51/51 相同；真窗口热键 CN→JP f316 → JP→CN f506 |
| 10 | **战斗胜利字形** | **PASS** | 候选 vs FINAL22 **181/181** 逐字节相同；vs FINAL21 差异集合与 FINAL22 控制组完全一致（32 帧：f1500–1790 + f10 瞬态 + final.png）；胜利行 bbox **(16,181)-(98,191)** 显示「打倒了魔物群！」 |
| 11 | **转场** | **PASS** | slot0 CD 命令 **10** / 最后 CD 帧 **90.5**（= FINAL22；FINAL21 94/418.5）；`DQ4_BT_DS_CAPFIX=0` 回退 94/418.5；DS4x 同 10/90.5；新鲜遇敌 241/241 帧 == FINAL22 |
| 12 | **native break** | **PASS** | break_repro_8x native **0 break** / legacy 0；`frames=14557 cycles=8217135370`（F22 同） |
| 13 | **合成回归（音频不改合成）** | **PASS** | 300 帧 `--wav`：FINAL23 == FINAL22 == audiofix 候选 `D07F9107…6B18`（882,040 B）；FINAL21 对照 `3684DA86…`；`cycles=4799209337` |
| 14 | **qsave3 slot3 真 F9** | **PASS 4/4** | A 1x: map=0xEF pos(-2800,1100)；B 8x 零拷贝: 同（`[zerocopy] attached … scanout=8`）；C `DQ4_STATE_KEEP_PAD=1`: map=0xEB(0,-292) 复现卡住；D 按住 Up → F5 → F9 → Down: map=0xEF |
| 15 | **F2 / ESC / 尺寸** | **PASS** | 4x=1024x960、8x=2048x1920、wide4x=1704x960、wide6x=2556x1440；ESC 后 4 档进程均仍存活（退出确认默认「否」） |
| 16 | **8x 零拷贝 包布局** | **PASS** | 包布局窗口：`[gpu-ds] present: zero-copy GPU present attached (scanout=8x)`，F2=2048x1920，qsave 8x 读档 PASS；裸目录 attach 敏感为既有问题（见 §9） |
| 17 | **双卡** | **PASS** | 所有验收/窗口用例挂 `--memcard`+`--memcard2`；churchsave saves=29 + 新 S02；qsave 双卡读档正常 |
| 18 | **nameflow** | **PASS 6/6** | L_en/L_jp：exit=0、fallback=0、gamepad typed ok=1、hero/gender 字节精确 |
| 19 | **包/启动器** | **PASS（1 项按设计）** | 包根 cwd 1x GL：exit=0 / 0 halt / 0 unimpl / `frames=8322 cycles=4697602905`（= FINAL22）；24 个启动器 -dry-run 23 PASS，`play_cn_framework.cmd` 需自备 framework exe（与 FINAL22 相同，按设计） |
| 20 | **性能无回归** | **PASS** | 12s 窗口 A/B vs FINAL22：5 档全部 60fps 级、0 drop、avg 16.66–16.67ms、p95/max 噪声级；1x 反序复测两版同 60.0/16.67/17.50 |

**总判定：FINAL23 门禁全部通过。** 与 FINAL22 的差异只在 `src\audio.cs` 音频输出级（22 hunk），
其余行为/像素/性能全部保持；唯一已知的 4x/8x 1 帧相位差是 FINAL22 已披露的 cap-fix 副作用。

## 1. 合并/构建

- 补丁 `audiofix_audio_vs_spunalign.patch`（41,297 B，1 文件 22 hunk）对 FINAL22 `src\audio.cs`
  （= spunalign candidate 同 sha `EC5B49C4…`）逐 hunk 精确应用：**22/22 offset 0，0 rejected，0 fuzz**。
- 应用结果 `src\audio.cs`（含 FINAL22 树既有 UTF-8 BOM）文件 sha `41FEC0AE…988FB`（80,428 B）；
  **去 BOM 正文 sha `0620CBE9…7C81` == audiofix 候选 `src\audio.cs`**（80,425 B，语义逐字节等价）。
- 与 FINAL22 源码树对拍：**只有 audio.cs 不同**，其余 54 个 .cs/gen 文件逐字节相同
  （core/interp/font_service/gpu_ds/langtoggle 单独校验相同）→ 无静默丢功能。
  唯一被替换的既有行为是 FINAL22 spunalign 的"宿主卡顿自适应 3→4 缓冲"，由 audiofix 的
  固定 3×2048 预填 + 独立输出线程 + ring 取代（`DQ4_AUDIO_BUFFERS=4` 仍可手动 4 深度），
  见 `MERGE_HUNKS.md` §3.1。
- 构建：`build_cs.ps1 -SelfContained -R2R`（便携 .NET 8.0.428）→ **0 warning / 0 error**；
  `dq4pc_final23.exe` `3A04DCA89490F405D7454A8D85FEAD2C6A5F9FBD6E451FFF5989CA412F158FC1`，
  165,623,917 B（FINAL22 exe 165,591,149 B，+32,768 B = 新增音频输出级代码）。
- 包内 DLL/数据未改：gpu_ds.dll `A803829C…`、spu_ds.dll `EF7DBC31…`、cntext v160 `94876D87…`、
  uitranslate 376 B `7E22C1CB…`、fontdb_font2 `117E2300…` — 与 FINAL22 包逐字节相同。

## 2. CN 验收（6 档 × 5 场景）

命令：`tools\gate_cn_tier23.ps1 -Tier <tier> -Tag cand_<tier>`（`run_cn_accept.ps1` 同 FINAL21
5 场景/时间线，native SPU 默认）。证据：`work\cn23\cand_<tier>_{shots,logs,run}`。

- 六档 `RESULT: PASS (5/5 scenes passed)`，总耗时 37.6/32.2/40.7/49.8/41.3/44.8 s。
- 30/30 场景检查（`tools\cn_checks23.py` → `logs\cn_scene_checks23.txt`）：
  结束帧 10301/8321/8762/8100/10928 全精确、halt=0、unimpl=0、cnfont active=1、0 gpudma-abort；
  churchsave map=0xEB saves=29 新 S02、battle map=0x6C。
- 像素（`tools\cmp_png.py`，97 张 PNG）：
  | 档位 | vs FINAL21 官方 | vs FINAL22 官方 |
  |---|---|---|
  | 1x | **97/97** | **97/97** |
  | 1x_soft | **97/97** | **97/97** |
  | 4x | 96/97（churchsave/frame_00450） | **97/97** |
  | 8x | 96/97（同上） | **97/97** |
  | wide4x | **97/97** | **97/97** |
  | wide6x | **97/97** | **97/97** |
  证据：`logs\cn_pixel23.log`、`work\cn23\cand_<tier>_shots`。

## 3. 音频 60s soak（native & legacy）+ tap

- 运行器：`tools\gate_soak23.ps1`（真窗口 GL1x、state_town1、`--wav-device` tap、
  `DQ4_AUDIO_DIAG_FILE`；等待其它 dq4 进程空闲后开始；60s 自动关窗）。
- 结果（`work\soak23\{native_gl,legacy_gl}\`）：

| 口径 | SPU | fps | underruns | ringdrops | stalls | starvedSubmits | **deviceIdle** | qMax | submitGapMax | ratio 范围 |
|---|---|---|---|---|---|---|---|---|---|---|
| native_gl | native | 59.7 | **0** | **0** | **0** | **0** | **0ms（maxRun 0）** | 3x | 63ms | 0.99793–1.00042 |
| legacy_gl | legacy C# | 59.9 | **0** | **0** | **0** | **0** | **0ms（maxRun 0）** | 3x | 63ms | 0.99606–1.00005 |

- 两跑均：`[audio] device queue primed: 3x2048 frames (139ms; startupDrops=8189; ~420ms after audio open)`；
  `waveOut stats: writes=1286 dones=1286 drops=0`；session 60.1s；deviceStall 35/20ms（单次
  position 更新粒度，安静设备既有现象，非断音）。
- **tap click 分析**（`tools\tap23.py` + spunative-align `analyze_tap.py`，bundled python/numpy）：
  | 跑 | 边界 delta 均值 | 内部 delta 均值 | 边界 max / 内部 max | 孤立 click | delta>16000 |
  |---|---|---|---|---|---|
  | native_gl | **130.54** | **130.48** | 1019 / 1715 | **0** | **0** |
  | legacy_gl | 134.63 | 128.98 | 1094 / 1677 | **0** | **0** |
  证据：`logs\tap23.log`、`work\soak23\*\device_tap.wav`（10,534,956 B / 59.72s）。

## 4. 头部专项（JP / F8 / battlemsg / 转场 / break / 合成）

- **JP title**（`tools\gate_jp23.ps1`）：F21 official / F22 official / FINAL23 各 5 张截图逐字节相同；
  `[end] frames=4321 cycles=2439118402` 三方全同。证据 `work\jp23\*`。
- **F8**（`tools\gate_lang23.ps1` + `gate_window23b.ps1`）：
  - headless：menu 切换前 cn vs tj 7/7、切换后 jp vs tj 11/11、cn vs tc 11/11；
    battle 14/14、33/33、33/33；且 4 变体 × 2 场景 vs FINAL22 `work\lang22` 全相同（22/22、51/51×4）。
  - 真窗口（包布局 1x GL，真实键盘）：`[lang] mode CN -> JP (hotkey) toggles=1 frame=316`、
    `mode JP -> CN (hotkey) toggles=2 frame=506`。
  - 证据：`work\lang23\*`、`work\win23b\f8_1x\window.log`、`logs\headless_summary23.txt`。
- **战斗胜利字形**（`tools\gate_battlemsg23.ps1`）：候选 vs FINAL22 **181/181** 逐字节相同；
  候选 vs FINAL21 差异 32 帧（f1500–1790 消息/结算 + f10 4×4px DS 瞬态 + final.png），
  与 FINAL22 控制组差异集合**完全相同**；f1560 差异 bbox **(16,181)-(98,191)**；
  可视化 `work\battlemsg23\victory_msg_row_F21_F22_F23.png`（F21 行旧「伤害！！莱安受」，
  F22/F23 行「打倒了魔物群！」）。
- **转场**（`tools\gate_trans23.ps1`）：slot0 重放（700 帧 DS1x）：候选 10 命令 / 最后 CD 帧 90.5，
  FINAL22 同 10/90.5，`CAPFIX=0` 回退 94/418.5，候选 DS4x 10/90.5；新鲜遇敌 241/241 帧 == FINAL22。
  证据 `work\runs\tr_*`、`work\runs\enc_{cand,f22}`。
- **native break**（`tools\gate_break23.ps1`）：cand native/legacy、F22 native/legacy 均 **0 break**，
  `frames=14557 cycles=8217135370` 四方全同。证据 `work\runs\brk_*`。
- **合成回归**（`tools\synth23.ps1`，300 帧 `--wav`，soft renderer）：FINAL23 == FINAL22 == audiofix
  候选 `D07F9107…6B18`（882,040 B，`cycles=4799209337`）；FINAL21 对照 `3684DA86…`
  → 音频改动不改变 SPU/CPU/存档行为。证据 `work\synth23\*`。

## 5. qsave3 / F2 / 双卡 / nameflow

- **qsave3 slot3 真 F9**（`tools\qsave_f9_23.ps1` + `qsaveA_robust23.ps1`；私有测试 bin 镜像包布局，
  双卡，真实键盘）：
  - A 1x GL：F9 → Down 1.6s → **map=0xEF pos(-2800,1100)**。
    首次跑 A 因窗口焦点竞争 F9 未送达（end map=0x05，日志无 `[quick] loaded`）；用
    `qsaveA_robust23.ps1`（前台校验 + F9 重试）复跑一次即 PASS（`[quick] loaded slot 3` 出现后按 Down）。
  - B 8x 零拷贝：`[zerocopy] attached … scanout=8`、`frames=1244 failures=0`，**map=0xEF pos(-2800,1100)**。
  - C `DQ4_STATE_KEEP_PAD=1` 回退：**map=0xEB pos(0,-292)**（复现旧卡住）。
  - D 按住 Up → F5 → F9 → Down：**map=0xEF**（不 re-lock）。
  证据：`work\qsave23\logs\*.log`、`summary.txt`。
- **F2 / ESC**（`gate_window23b.ps1`，包布局真窗口）：F2 尺寸 4x 1024×960、8x 2048×1920、
  wide4x 1704×960、wide6x 2556×1440 全 PASS；ESC 后 4 档全部 `still_alive=True`。
  证据 `work\win23b\f2_*\window.log`。
- **双卡**：上述所有用例均 `--memcard`+`--memcard2`；CN churchsave saves=29 + 新 S02。
- **nameflow**（`tools\nameflow23.py`）：6/6 PASS（exit=0、fallback=0、gamepad typed ok=1、
  hero `828882858140828F`/`82A082A200000000`、gender 0x41/0x81）。证据 `work\nameflow23\*`。

## 6. 包 / 启动器 / 性能

- 包根 cwd 1x GL 冒烟（`tools\pkg_smoke23.ps1`）：exit=0、0 halt、unimpl=0、
  `[end] frames=8322 cycles=4697602905`（与 FINAL22 验收同值）。
- 启动器 `-dry-run -nopause`（`tools\dryrun_launchers23.ps1`）：24 个启动器 23 PASS；
  `play_cn_framework.cmd` 报 `dq4pc_framework.exe not found`（该 fallback exe 不随包提供，
  FINAL21/FINAL22 包同样行为，按设计）。`_dq4env.cmd` 为共享环境脚本（非启动器）。
- 性能（`tools\perf23.ps1`，12s 真窗口 A/B，state_town1，fps 上限 60，F22 先跑 / F23 后跑）：

| 档位 | 版本 | fps | avg ms | p95 ms | max ms | drops |
|---|---|---|---|---|---|---|
| 1x | FINAL22 | 60.0 | 16.66 | 17.56 | 17.73 | 0 |
| 1x | **FINAL23** | 60.3 | 16.67 | 17.58 | 17.96 | 0 |
| 4x | FINAL22 | 60.2 | 16.67 | 17.57 | 18.26 | 0 |
| 4x | **FINAL23** | 59.8 | 16.67 | 17.51 | 18.08 | 0 |
| 8x | FINAL22 | 59.8 | 16.67 | 17.59 | 22.87 | 0 |
| 8x | **FINAL23** | 59.7 | 16.67 | 17.98 | 18.20 | 0 |
| wide4x | FINAL22 | 59.9 | 16.66 | 17.55 | 17.94 | 0 |
| wide4x | **FINAL23** | 60.2 | 16.67 | 17.57 | 17.95 | 0 |
| wide6x | FINAL22 | 60.0 | 16.67 | 17.55 | 18.38 | 0 |
| wide6x | **FINAL23** | 60.0 | 16.67 | 17.58 | 18.13 | 0 |
| 1x 反序 | FINAL23 先 | 60.0 | 16.67 | 17.50 | 18.08 | 0 |
| 1x 反序 | FINAL22 后 | 60.0 | 16.67 | 17.50 | 18.13 | 0 |

**解读**：两版同档持平，avg 相同（16.66–16.67ms），差值全在 p95/max 噪声内，0 drop。
audio.cs 是输出级改动（音频线程独立后，模拟线程反而少做 winmm 调用），不触碰渲染主路径，
与实测一致。

## 7. 8x 零拷贝（包布局）与裸目录说明

- 包布局 8x（`gate_window23b.ps1`）：`[gpu-ds] present: zero-copy GPU present attached
  (hwnd=…, vsync=0, scanout=8x)`，F2 = 2048×1920，ESC 存活；qsave B 用例 8x 零拷贝读档
  map=0xEF（`[zerocopy] attached`、`frames=1244 failures=0`）。→ **包布局验收 PASS**。
- 另一次早期窗口跑（cwd=空临时目录、exe 仍在包内）8x 在写日志前退出（无 window.log）——
  与 audiofix/spunative-align 报告记录的 `gpu-ds` 零拷贝 attach 对运行目录/时序敏感同类；
  随后用 FINAL22/FINAL23 两版在裸 cwd 复测均存活（F23 甚至拿到 2048×1920 F2）。
  该现象**非音频回归**（两版渲染栈逐字节相同；FINAL22 基座同样暴露于该类问题），按任务要求
  以**包布局**为准，异常时 `DQ4_ZEROCOPY=0` 回退。如实记录，不计入 FINAL23 失败。

## 8. 证据索引（相对 `build\tmp\final23merge\`）

```
logs\audit_patch23.log / apply_patch23.log / verify_final23.log     合并与构建
logs\cn_tiers23.log / cn_scene_checks23.txt / cn_pixel23.log        CN 6 档 + 像素
work\cn23\cand_<tier>_{shots,logs,run}                               CN 截图/日志/RAM
work\soak23\{native_gl,legacy_gl}\{window.log,audio_diag.txt,device_tap.wav}
logs\tap23.log                                                       tap click 分析
work\jp23\{f21official,f22official,cand}\shots                       JP title
work\lang23\<scene>\<variant>\{shots,run.log}                        F8 headless
work\win23b\f8_1x\window.log                                          F8 真窗口
work\runs\bm_* / work\battlemsg23\                                  战斗字形 + 裁剪图
work\runs\tr_* / work\runs\enc_* / work\trans22*.png                转场
work\runs\brk_*                                                      native break
work\synth23\*\synth.wav                                             合成回归
work\qsave23\logs\* / summary.txt                                    qsave3
work\win23b\f2_*\window.log                                          F2/ESC/8x 包布局
work\nameflow23\*                                                    nameflow
work\pkgroot23\ / logs\pkg_smoke23.log / logs\dryrun_launchers23.log 包/启动器
work\perf23\*.log                                                   性能
```

## 9. 已知限制 / 未覆盖（FINAL23）

1. 4x/8x 与 FINAL21 有 1 帧（churchesave f450）非功能像素相位差 — FINAL22 cap-fix 的预期
   副作用；1x/1x_soft/wide 全档 0 差。要 4x 也 0 差可 `DQ4_BT_DS_CAPFIX=0`（牺牲转场修复）。
2. 8x/wide 零拷贝依赖 WGL/驱动（本机 Intel Arc）；attach 对运行目录/时序敏感（§7）。
3. 音频修复在本机 "Senary Audio" + 1x/4x/8x DS 场景验证；USB/蓝牙/物理声卡切换未实机覆盖。
4. 未在用户 live `D:\DQ4_PC_CN\` 上替换实测（纪律：不改 live/D）；请 lead/用户替换后实机确认，
   重点：卡顿/爆音是否消失、战斗转场、F8、胜利消息。
5. 未做全流程通关长测；片尾 MDEC 未实机触发（无结局存档）。
6. 音频修复的 deviceStall 在安静设备偶见 20–35ms 单次（position 更新粒度），deviceIdle=0 为判据。
7. 性能为 12s 窗口短测（本机 Core Ultra 7 155H / Arc iGPU），绝对值仅参考。
