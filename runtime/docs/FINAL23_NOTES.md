# FINAL23 说明（FINAL22 + audiofix 独立音频输出/预填/重采样反馈）

- 版本：DQ4 PC 重译版 **FINAL23**（个人自用）
- 基座：FINAL22（exe `C7843B69…F7D9` / gpu_ds `A803829C…` / spu_ds `EF7DBC31…` / cntext v160 `94876D87…`）
- 定版 exe：`dq4pc.exe` **`3A04DCA8…158FC1`**（165,623,917 B，SC/R2R .NET 8；= FINAL22 源码 + audiofix audio.cs 22 hunk）
- 包内 `gpu_ds.dll` / `spu_ds.dll` 与 FINAL22/FINAL21 逐字节相同（未改）；`data\` 与 FINAL22 相同
  （cntext v160 / uitranslate 376B / fontdb / nameinput）
- 完整验收：`docs\FINAL23_VERIFICATION.md`；合并明细：`build\tmp\final23merge\MERGE_HUNKS.md`

## 1. FINAL23 相对 FINAL22 的改动（可回退）

### 1.1 audiofix：独立音频输出线程 + 3x2048 预填 + 总量重采样反馈（src\audio.cs 单文件）
- 现象（FINAL21/FINAL22）：waveOut 提交只在模拟线程每个 2048 帧 SPU batch 的 Flush 里调用，
  设备队列稳态只有约 1~1.6 个缓冲（46–74ms）；主线程一旦被 present/GC/加载/转场占用
  >46ms，设备队列断粮、声卡插静音。该类断粮**不计 DevUnderruns/WaveOutDrops**（计数器全 0
  但听感周期性卡顿）；实测 FINAL21 原行为 60s：deviceIdle 420ms、submitGapMax 203ms、qMax 1x。
  另外重采样反馈以单 batch 瞬时占用计算、钳在 +0.5% 上限，稳态单向排水形成约每 8.6s 一次
  "跳过提交"的极限环（FINAL22 的 spunalign 只修了相位/自适应深度，未修输出级）。
- 修复（audiofix）：
  1) **独立输出线程** `dq4-audio-out`（默认 Highest）：模拟线程只把 2048 帧 memcpy 进 ring
     并 `SetEvent`；输出线程在 WOM_DONE 后立即从 ring 补位。模拟线程不再调用任何 winmm API。
  2) **设备队列预填**：ring 达 4 batch 且 Flush 节奏稳定 6 次后，一次性填满
     `devBufferLimit`（默认 3x2048=139ms），多余启动积压丢弃（`startupDrops`，从未播出）。
  3) **重采样反馈**改为 "ring + 设备在途" 总量的 EMA(1/32) 平滑，目标 = 队列+1 batch，
     ±0.5% 钳位（DS MAX_RESAMPLE_ADJUSTMENT）——消除 +0.5% 钳顶单向排水极限环。
  4) 保留 spunalign 的**跨 buffer 连续重采样相位**（每 46.4ms 边界不再重启相位）。
  5) 诊断：5ms 设备位置采样线程（`DQ4_AUDIO_STATS=0` 关闭），`[audio-stat]` 每 5s 一行，
     关闭时 `save\audio_diag.txt` 写 `output:` 行与 `[audio] audiofix stats:` 行
     （deviceIdle / deviceStall / underruns / ringdrops / stalls / queueMax / ratio / startupDrops）。
- 实测（本机 "Senary Audio"）：60s soak native 与 legacy 均 deviceIdle=0ms、underruns=0、
  ringdrops=0、stalls=0、starvedSubmits=0、qMax 3x、submitGapMax 63ms；设备 tap 边界/内部
  样本差 131.5/130.4、孤立 click 0（FINAL22 为 129.8/130.6 无 click 但 deviceIdle 曾>0 的
  快照口径见 FINAL22 文档；FINAL23 的 60s 数据见 FINAL23_VERIFICATION.md）。
- 回退：`set DQ4_AUDIO_OUTPUT=legacy`（恢复 FINAL21/FINAL22 原输出级）；
  `DQ4_AUDIO_BUFFERS=1|2|3|4`（深度）、`DQ4_AUDIO_RESAMPLE=0`、`DQ4_AUDIO_THREAD_PRIORITY=1|0`、
  `DQ4_AUDIO_STATS=0`。
- 取舍（如实）：audiofix 的 thread/prefill 设计**替换了** FINAL22 spunalign 的"宿主卡顿时自适应
  3→4 缓冲"逻辑（该逻辑的目标——抗宿主卡顿——由 139ms 队列 + 独立线程 + ring 实现，经 soak 验证）；
  需要 4x2048 深度可用 `DQ4_AUDIO_BUFFERS=4` 手动指定。audio.cs 之外零改动。

### 1.2 FINAL22 已有特性（本版全部保留、行为未变）
- battlemsg-fix：战斗胜利后消息行旧字形（「伤害！！莱安受」）修复——字形直写 VRAM 后同步发布
  给当前后端（DS PushVramRectOrdered / GL UploadRect）。
- battletrans-fix：战斗转场旋转过长（DS ~7–10.7s）修复——gpu_ds look-ahead cap 默认
  200,000 cycles（~0.35 帧）；CD 命令 94→10、最后 CD 帧 418.5→90.5（~1.7s）。
  回退 `set DQ4_BT_DS_CAPFIX=0`；显式 `DQ4_DS_TIMING_CAP` 优先。
- langtoggle：F8 运行时中日文切换（菜单/HUD/队伍名/设置面板下一帧生效；当前消息保持原语言，
  下一句起新语言）；Ctrl+F8 = 原 displayfx 循环；savestate 记录语言；`--lang cn|jp`、
  `--lang-toggle-frames`、`--lang-lock`；设置面板「游戏→语言」同一机制。
- spunative-align：native SPU 安全性（timer2 IRQ 不投递在 COP2/GTE 指令上，修 `break 7` 崩溃）
  + 设备重采样相位连续 +（被 1.1 取代的）自适应缓冲；native SPU 为默认，legacy 仍可回退。
- shopres-fix：`data\cntext\uitranslate.bin` 376B（17 条），商店数量单位日文残留修复。
- FINAL21 已有：qsave3 读档 pad 中性化、perfcpu2、perfwide2、perfcap2、perfsync2、8x 零拷贝、
  wide6x 崩溃修复、FMV/高倍、菜单高倍回读、CD/BREAK 软跳过等（行为未变）。

## 2. 默认与推荐档位

| 用途 | 启动器 |
|---|---|
| 默认 1x（零回归，native SPU） | `play_cn.cmd` / `play_cn_ds.cmd` |
| 推荐画质档 4x+异步 | `play_cn_quality.cmd` |
| 8x 零拷贝 | `play_cn_8x.cmd` |
| wide 4x / 6x | `play_cn_wide4x.cmd` / `play_cn_wide6x.cmd` |
| wide 零拷贝（opt-in） | `advanced\play_cn_wide4x_zc.cmd` / `play_cn_wide6x_zc.cmd` |
| PGXP / 旧 SPU / FMV 高倍 | `advanced\play_cn_pgxp.cmd` / `play_cn_legacy_spu.cmd` / `play_cn_fmv_hires*.cmd` |

热键：F8 语言切换；Ctrl+F8 displayfx；F2 截图；F3 快进；F5 即时存；F9 即时读；F11 全屏；
ESC 退出确认（默认「否」）。所有启动器 `-dry-run` / `-nopause`。

## 3. 验收（摘要，完整矩阵与证据见 docs\FINAL23_VERIFICATION.md）

- 1x CN 验收 5/5 PASS；1x 像素 vs FINAL21 官方包 **97/97 逐字节相同**、vs FINAL22 官方包 97/97。
- 1x_soft / 4x / 8x / wide4x / wide6x 均 5/5 PASS（结束帧精确、0 halt/unimpl、map/saves 正确）；
  像素 vs FINAL21 官方包：1x_soft 97/97、wide 97/97；4x/8x 96/97（唯一差异 = cap 修复的
  churchesave 1 帧非功能相位差，FINAL22 已披露，与音频改动无关）。
- JP title 5/5 逐字节相同（FINAL21/FINAL22/FINAL23 三方同 cycles）。
- F8 语言切换：menu/battle 双向逐字节收敛（切换前 cn/tj、切换后 jp/tj、cn/tc 全同）；
  且与 FINAL22 同变体逐字节相同。
- 战斗胜利字形：与 FINAL22 逐字节相同；对 FINAL21 只有胜利/结算消息行差异（bbox
  (16,181)-(99,192) 显示「打倒了魔物群！」）。
- 转场：slot0 CD 命令 10 / 最后 CD 帧 90.5（与 FINAL22 相同）；回退开关还原 94/418.5；
  新鲜遇敌逐帧与 FINAL22 相同。
- native break：break_repro_8x native 0 break / legacy 0（与 FINAL22 相同）。
- **音频 60s soak**（native & legacy，window+waveOut）：deviceIdle=0ms、underruns=0、
  ringdrops=0、stalls=0、starvedSubmits=0；设备 tap 无孤立 click。
- qsave3 slot3 真 F9：1x / 8x 零拷贝 map 0xEF pos(-2800,1100)；回退开关复现卡住；
  按住 Up F5→F9 不 re-lock。
- F2 尺寸 4x/8x/wide4x/wide6x 全 PASS；ESC 不退出；双卡全部用例挂双卡；nameflow 6/6。
- 8x 零拷贝**包布局**：F2 2048x1920 + qsave 8x 零拷贝读档 PASS（包布局；裸目录 attach 敏感
  是既有 gpu-ds 问题，非音频回归，见 §5）。
- 性能：1x/4x/8x/wide4x/wide6x 与 FINAL22 同档持平（12s 窗口 A/B，60fps 级）。

## 4. 已知限制（FINAL23）

1. 4x/8x 与 FINAL21 有 **1 帧**（churchesave 存档场景）非功能像素相位差（cap 修复的预期副作用，
   FINAL22 已披露；1x/1x_soft/wide 系列逐字节相同）。要 4x 也 0 差可 `DQ4_BT_DS_CAPFIX=0`。
2. 8x/wide 零拷贝依赖 WGL/驱动（本机 Intel Arc 实测）。零拷贝 attach 对运行目录布局敏感：
   exe 旁没有 data\textures 等包的**裸目录**可能 AV 崩溃（FINAL22/audiofix 候选同现象，静音/音频
   改动无因果）；请用本包布局，异常时 `set DQ4_ZEROCOPY=0`。
3. F8 切换时当前已显示的消息保持原语言（下一句起新语言）——设计行为。
4. native SPU 音色与 FINAL17/legacy 不同（更接近真机）；要旧音色用 `--spu-compat`。
5. 音频修复仅本机 "Senary Audio" device + 1x/4x/8x DS 场景验证；USB/蓝牙/物理声卡切换未实机覆盖。
   现场若仍有异常：先看 `save\audio_diag.txt` 的 `output:` 行与 `[audio] audiofix stats:`；
   deviceIdle 高=设备断粮、underrun 高=合成跟不上、deviceStall 高=驱动停转；用
   `--wav` vs `--wav-device` 区分合成/设备。
6. deviceStall 在安静设备上偶见 20–25ms 单次（position 更新粒度/启动噪声）；deviceIdle=0 才判断音。
7. 未做全流程通关长测；片尾 MDEC 未实机触发（无结局存档）；室内/战斗/世界地图仍自动 4:3。
8. 商店数量单位只覆盖已定位 6 条 HBD 格式串（uitranslate 17 条表）。
9. 本机 Intel Core Ultra 7 155H / Arc iGPU；性能绝对值仅参考。

## 5. 复跑（合并树内）

```powershell
$b = 'D:\dq4-kit\dq4-port\pcport\build\tmp\final23merge'
python "$b\tools\audit_patch23.py" "$b\patch\audiofix_audio_vs_spunalign.patch" $b
python "$b\tools\apply_patch22.py" "$b\patch\audiofix_audio_vs_spunalign.patch" $b
python "$b\tools\verify_final23.py"
powershell -File "$b\build_cs.ps1" -SelfContained -R2R
# 门禁
foreach ($t in '1x','1x_soft','4x','8x','wide4x','wide6x') {
  powershell -File "$b\tools\gate_cn_tier23.ps1" -Tier $t -Tag "cand_$t" }
powershell -File "$b\tools\gate_jp23.ps1"
powershell -File "$b\tools\gate_lang23.ps1"
powershell -File "$b\tools\gate_battlemsg23.ps1"
powershell -File "$b\tools\gate_trans23.ps1"
powershell -File "$b\tools\gate_break23.ps1"
powershell -File "$b\tools\gate_soak23.ps1"
powershell -File "$b\tools\qsave_f9_23.ps1" -Cases 'A,B,C,D'
powershell -File "$b\tools\gate_window23.ps1"
python "$b\tools\nameflow23.py"
powershell -File "$b\tools\perf23.ps1"
powershell -File "$b\tools\gen_sha23.ps1"
```
