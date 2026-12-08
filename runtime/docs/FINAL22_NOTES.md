# FINAL22 说明（FINAL21 + battlemsg / battletrans / langtoggle / spunative / shopres）

- 版本：DQ4 PC 重译版 **FINAL22**（个人自用）
- 基座：FINAL21（exe `58DF74DD…` / gpu_ds `A803829C…` / spu_ds `EF7DBC31…` / cntext v160 `94876D87…`）
- 定版 exe：`dq4pc.exe` **`C7843B69…F7D9`**（165,591,149 B，SC/R2R .NET 8；= FINAL21 源码 + 4 个候选补丁）
- 包内 `gpu_ds.dll` / `spu_ds.dll` 与 FINAL21 逐字节相同（未改）；`data\cntext\uitranslate.bin` = 376 B（shopres）
- 完整验收：`docs\FINAL22_VERIFICATION.md`；合并明细：`build\tmp\final22merge\MERGE_HUNKS.md`

## 1. FINAL22 相对 FINAL21 的改动（全部可回退）

### 1.1 战斗胜利消息字形修复（battlemsg-fix）
- 现象：战斗胜利后第 1 行仍显示上一页的「伤害！！莱安受」（或其它旧字形残句），DS/GL 后端下
  结算消息错误；软件渲染正确。
- 根因：CN 消息每页 3 行，第 3 行（V=202）的 7 个字形上传包在「消息页→结算消息」过渡帧未送达 GPU；
  FINAL15 的补偿只写 `p.gpu.vram`（C# 影子），`--gpu-ds` / `--gpu-hw` 下 VRAM 权威在 native/GL，
  影子直写不可见。
- 修复：`font_service.cs OnMsgGlyphUpload` 写影子后，把同一件 128B/4×16 单元显式发布给当前后端：
  DS → `gpu.Ds.PushVramRectOrdered(x,v,4,rows)`；GL → `gpu.Hw.UploadRect(x,v,4,rows)`；
  soft 不变。数据与游戏本该发送的上传包逐字节相同（幂等）。覆盖**所有 font2 宽窗消息**
  （对话/旁白/教会/商店/旅馆提示/战斗全部消息/结算），不只战斗。
- 回退：无开关（纯修复；soft 路径零改动）。

### 1.2 战斗转场旋转特效过长修复（battletrans-fix）
- 现象：`--gpu-ds` 下战斗转场旋转 5–10s（FINAL21 DS 实测 639 帧 ≈10.7s / QA；slot0 重放 418.5 帧 ≈7s）。
- 根因：gpu_ds.dll 的 GPU 命令 look-ahead（`DQ4_DS_TIMING_CAP` 默认 2 帧 = 1,128,960 cycles）在转场
  「一帧显示列表需数帧 GPU 时间」时被顶满；guest 显示派发器 `0x800A1B54→0x800A1C28` 每回调前轮询
  GPUSTAT.26，于是每派发等 1–2 帧 → 主循环 ~20Hz → 战斗数据 CD 读取碎成 28 组（94 命令）。
- 修复：host 在加载 DLL 前把 `DQ4_DS_TIMING_CAP` 默认设为 **200,000 cycles（≈0.35 帧）**。
  正常场景 GPU 负载远低于 cap，逐帧画面不变；只限制超载场景的 look-ahead。
- 效果：slot0 重放 CD 命令 **94→10**、最后 CD 命令帧 **418.5→90.5**；新鲜遇敌旋转→战斗背景
  **~f174**（FINAL21 远大于此）；转场≈1.7s，接近 pSX 原版下界（78–81 帧）。**gpu_ds.dll 未改**。
- 回退：`set DQ4_BT_DS_CAPFIX=0`（恢复 FINAL21 的 2 帧默认）；显式 `DQ4_DS_TIMING_CAP=<cycles>` 优先。

### 1.3 运行时中日文切换（langtoggle）
- F8 = 中文 ⇄ 日文原文（运行时，不重启、不丢进度）；Ctrl+F8 = 原 displayfx 预设循环（保留）。
- 生效时机：菜单/HUD/队伍名/设置面板等每帧重绘文本**下一帧**生效；当前正在显示的消息保持原语言，
  下一句起新语言（避免当前消息缓冲编码不一致）。
- 实现（`langtoggle.cs` + 10 文件）：CN 模式 = 侧车文本注入 + 直印静态串改写 + 队伍名懒注入 +
  窗口样式表 2/3/6 切 font2。切换 = 在帧边界**可逆**地开关这 4 项；切回日文时按「当前 RAM 内容仍
  等于 CN 写入值」逐条校验后写回日文原始字节（防场景重载误写）。JP 模式不卸载 FontService
  （当前 CN 消息继续正确渲染，新日文文本全 pass-through）。
- CLI：`--lang cn|jp`（启动语言）、`--lang-toggle-frames N[,N…]`（自动化脚本帧）、`--lang-lock`（禁用热键）。
- savestate meta 记录 `lang=cn|jp`；F9 读档按存档语言切模式（旧档无该键 = 保持当前模式）。
- 设置面板「游戏→语言」= F8 同一机制（关闭面板后下一帧生效）。
- 回退：直接使用 FINAL21 的启动器/不加 F8 即可；默认 CN 路径与 FINAL21 逐像素相同。

### 1.4 native SPU 安全性 + 音频质量（spunative-align）
- 根因：native SPU + DS GPU 下，若 timer2 IRQ 恰好在 guest 执行 COP2/GTE 指令（如 `MVMVA`）时投递，
  scph1001 BIOS 异常处理器会把 EPC+=4 跳过该 GTE 指令 → 后续 `SWC2` 写入过期 MAC → `a0=0` →
  PSY-Q 除零检查 `break 7`（用户看到的战斗崩溃；`break_repro_8x` native 8 break / legacy 0）。
- 修复 1（`core.cs`/`interp.cs`）：IRQ 仍按原粒度在指令边界投递，唯一例外是「下一条指令是
  `(word>>24)&0xFE==0x4A` 的 COP2 命令」时延后到该指令执行完的下一个边界（延迟 ≤1 条指令）。
  `break_repro_8x`：native **8→0 break**（3/3），legacy 仍 0；结束周期/frames 与修复前一致。
- 修复 2（`audio.cs`）：设备重采样相位跨 2048 帧 buffer 连续携带（原来每个 buffer 从 0 重启相位，
  每个 46.4ms 边界丢/重采样 ≈(ratio-1) 个样本 → 周期性 click；设备 tap 边界/内部样本差均值
  371.2/225.7、边界 max 12969 → 修复后 226.2/227.8、max 2265）。另：宿主卡顿时自适应把输出深度
  3→4 个 2048 帧缓冲（+46ms 延迟换抗卡顿；显式 `DQ4_AUDIO_BUFFERS` 时不改）。
- 默认：**native SPU 默认可用**（FINAL22 主启动器不再强制 legacy）；legacy 回退：
  `--spu-compat` / `set DQ4_SPU_COMPAT=1` / 移走 `spu_ds.dll` / `advanced\play_cn_legacy_spu.cmd`。
- 说明：native 与 legacy 音色不同（native = DuckStation spu.cpp/真机行为，混响与 voice-IRQ 更正确）。
  要 FINAL17 逐字节声音请用 legacy。

### 1.5 商店数量单位日文残留（shopres-fix，数据-only）
- `data\cntext\uitranslate.bin` 226 B（11 条）→ **376 B（17 条）**：新增 6 条 HBD 数量单位格式串覆盖，
  商店购买列表的「个/枚/本…」不再显示日文「こ」；JP 模式不加载该表，零影响。
- 回退：用 FINAL21 的 226 B 表替换即可。

### 1.6 FINAL21 已有特性（本版沿用）
qsave3 读档 pad 中性化、perfcpu2 CPU 优化、perfwide2 wide BGRA 直出、perfcap2 wide 零拷贝 opt-in、
perfsync2 1x 两阶段回读、8x 零拷贝、wide6x 崩溃修复、FMV/高倍、菜单高倍回读、CD/BREAK 软跳过、
legacy 默认回退等（详见 FINAL21_NOTES，行为未变）。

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

## 3. 验收（摘要，完整见 docs\FINAL22_VERIFICATION.md）

- **1x CN 验收 5/5 PASS**（结束帧 10301/8321/8762/8100/10928 全精确、map 0x6C/0xEB、
  saves=29、新 S02、0 halt/unimpl）；与 FINAL21 官方包截图 **97/97 逐字节相同**。
- 4x / 8x 5/5 PASS、结束帧精确；与 FINAL21 官方包 **96/97**（唯一差异 = churchesave 存档场景
  1 帧非功能相位差，cap 修复的预期副作用）；wide4x / wide6x **97/97 逐字节相同**。
- **JP title 5/5** 与 FINAL21 逐字节相同（cycles 全同）。
- **qsave3 slot3 真 F9**：1x GL / 8x 零拷贝读旧 slot3 → map 0xEF、pos(-2800,1100)；
  回退 `DQ4_STATE_KEEP_PAD=1` 仍卡住；按住 Up F5→F9 不 re-lock。
- **F8 切换**：menu/battle 均「切换前 = 纯 CN、切换后 = 纯 JP」逐字节一致（双向）。
- **战斗字形**：胜利消息行 bbox(16,181)-(99,192) 与 battlemsg 候选一致（「打倒了魔物群！」）。
- **转场**：slot0 CD 命令 10 / 帧 90.5（FINAL21 94 / 418.5；回退开关有效）；新鲜遇敌 f174 进战斗背景。
- **音频 60s soak**（native & legacy，window+waveOut）：fps 60.0、underruns=0 ringdrops=0
  stalls=0 drops=0；设备 tap 边界/内部样本差 129.8/130.6（无 click）。
- **native 0 break**（`break_repro_8x` 3/3；基线 8 break）；legacy 0。
- **nameflow 6/6 PASS**；F2 截图尺寸（4x/8x/wide4x/wide6x）与 ESC 确认、双卡均 PASS。

## 4. 已知限制（FINAL22）

1. 4x/8x 与 FINAL21 有 **1 帧**（churchesave 存档场景）非功能像素相位差（cap 修复的预期副作用；
   1x/1x_soft/wide 系列逐字节相同）。若要求 4x 也逐字节 0 差，可 `DQ4_BT_DS_CAPFIX=0`（转场恢复
   FINAL21 长转场）。
2. F8 切换时当前已显示的消息保持原语言（下一句起新语言）——设计行为。
3. native SPU 默认后音色与 FINAL17/legacy 不同（更接近真机）；要旧音色用 `--spu-compat`。
4. 音频自适应缓冲在宿主卡顿后才升到 4×2048（+46ms 延迟）；显式 `DQ4_AUDIO_BUFFERS` 时不自动升。
5. 8x/wide 零拷贝依赖 WGL/驱动（本机 Intel Arc 实测；失败自动回退）；未在 NVIDIA/AMD 实机验证。
6. 未做全流程通关长测；片尾 MDEC 未实机触发（无结局存档）；室内/战斗/世界地图仍自动 4:3。
7. 商店数量单位修复只覆盖已定位的 6 条 HBD 格式串（`uitranslate.bin` 17 条表）；未见其它日文残留
   的直接证据（若用户再遇到，按 shopres-fix 报告的生成脚本新增表项即可，无需重编 exe）。
8. 本机为 Intel Core Ultra 7 155H / Arc iGPU；性能绝对值仅参考。

## 5. 复跑（合并树内）

```powershell
$b = 'D:\dq4-kit\dq4-port\pcport\build\tmp\final22merge'
python "$b\tools\apply_patch22.py" "$b\patch\battlemsg_font_service_vs_final21.patch" $b
python "$b\tools\apply_patch22.py" "$b\patch\battletrans_gpu_ds_capfix_vs_final21.patch" $b
python "$b\tools\apply_patch22.py" "$b\patch\langtoggle_vs_final21.patch" $b
python "$b\tools\apply_patch22.py" "$b\patch\spunative_align_vs_final21.patch" $b
python "$b\tools\verify_merge22.py"
powershell -File "$b\build_cs.ps1" -SelfContained -R2R
powershell -File "$b\tools\gate_cn_tier22.ps1" -Tier 1x -Tag cand_1x
python "$b\tools\nameflow22.py"
powershell -File "$b\tools\gate_break22.ps1"
powershell -File "$b\tools\gate_trans22.ps1"
powershell -File "$b\tools\gate_battlemsg22.ps1"
powershell -File "$b\tools\gate_lang22.ps1"
powershell -File "$b\tools\gate_soak22.ps1"
powershell -File "$b\tools\qsave_f9_22.ps1" -Cases A,B,C,D
powershell -File "$b\tools\gate_jp22.ps1"
```
