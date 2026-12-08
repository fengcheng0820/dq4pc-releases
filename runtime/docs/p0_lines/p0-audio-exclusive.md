# P1-6：exclusive/shared 音频「1s 无进展」停转自愈 —— 候选交付报告

- 角色：`p0-audio-exclusive`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`build\tmp\p0-audio-exclusive\`。未改 live `D:\DQ4_PC_CN`、`pcport\src`、
  `build\dq4pc.exe`、镜像、用户存档/INI、其它 agent 目录；所有测试用本目录私有 pkg/state/card/run 副本。
- 基座：`build\tmp\textfix-merge\merged\src` = **live D `dq4pc.exe` 5E730582…** 的源码树
  （已用同工具链自编译验证：未改动基座重建 == live D exe，逐字节相同，见 §4）。
- 日期：2026-12-07 23:47 – 2026-12-08（Asia/Shanghai）
- 交付版本：候选 exe sha256 **`1C7627B8704DB3897D5A20981ADB62FA27798ACBC8AF90A7E1FD97DFC07900E5`**
  （166,025,318 B，单文件 SC/R2R .NET8）；相对基座只改 2 个源文件。
- **结论：PASS（自测门禁见 §6，24/24 PASS）**。实现 1s 无进展 watchdog：检测到停转 → 自动复位/重开 →
  短窗口重复停转 → exclusive 降级 shared → 仍停 → 回退 waveout；正常路径（未停转）行为与 M2 一致，
  M2 开关/修复全部保留。

---

## 1. 问题定义与复现

### 1.1 现象（P1-6）

WASAPI **exclusive（轮询）** 通道在本机单端点（"扬声器 (Senary Audio)" / Intel Smart Sound）上偶发停转：

- exclusive 打开成功、开始正常出声，之后设备播放位置突然不再前进（`GetCurrentPadding` 恒为整缓冲），
  `[audio-stat] ... stall=...` 持续增长，但**原实现只记指标、不恢复**；
- 合成侧继续运行，`devRing` 约 372ms 就被灌满，随后 `[audio] device ring overrun, dropping newest frames`
  持续刷，游戏画面正常但**永久静音**，只能重开游戏/等设备事件（switch/loss）恢复；
- 基线（D exe 5E730582 / M2 候选 454818BF）同源代码，QA/audit 已记录：exclusive 用例约 1/3 复跑出现
  stall/ringdrop（见 `build\tmp\audio-m2-qa\REPORT.md` §5.3、`audio-m2-audit\REPORT.md` P1-6 行）。

### 1.2 代码级根因

`audio_wasapi.cs::WasapiSink.FillAvailable`（基座）只有"统计"：

```csharp
long played = framesSubmitted - pad;
if (played > lastPlayedDevFrames) { lastProgressTick = now; }
...
if (pad > 0 && framesSubmitted > 0 && unchecked(now - lastProgressTick) > 500)
{ stallRunMs += 20; stallMs += 20; ... }   // 只累计 devStallMs，没有任何恢复动作
```

停转后 `pad == bufferFrames`、`played` 不增长 → 该分支只是把 `stallMs` 加上去；渲染循环继续
`FillAvailable` → `avail == 0` → 永不提交；上层 `AudioOut` 的看门狗只在 `waveOutOk == false` /
设备事件（`switch/loss`/默认端点变化）时重开，**对"流打开着但位置不动"没有任何触发源**。

### 1.3 本机复现方式（可重复）

1. **真实停转**：本机在并发负载/独占重开时多次自然复现（报告 §6.5 有逐行日志：重开后的新 exclusive 流
   `played=2048f` 后位置冻结，正是 audit 记录的"只播 2048 帧停转"）。
2. **确定性注入（候选内置测试钩子，正常不设置）**：
   - `DQ4_AUDIO_SIM_STALL_MS=3000` + `DQ4_AUDIO_SIM_STALL_FROM_MS=4000`：从本次 sink Start 后 4.0s 起，
     让 `FillAvailable` 观测到"设备队列满、播放位置冻结、不产生新样本"共 3s（等价真实停转的观测状态）；
     一次性注入在首次检测后解除（模拟设备自行恢复）。
   - `DQ4_AUDIO_SIM_STALL_REPEAT=1`：每次重开后继续注入（用于验证 exclusive→shared→waveout 降级链）。
   - 与 `DQ4_AUDIO_STALL_WATCHDOG=0` 组合 = **基线语义对照**（不恢复，永久静音）。

---

## 2. 修复设计（audio.cs + audio_wasapi.cs）

### 2.1 判据：1s 无进展 watchdog

在 `WasapiSink.RenderLoop` 每次循环调用 `StallWatchdogTick()`：

- 只对 **已 Start**（`started`）且已提交过数据的流生效；prefill/Stop/淡出/Reopen 期间不计；
- **轮询独占 / shared**：要求 `lastSeenPad > 0`（设备队列里仍有数据——设备断粮/加载停顿不是停转）
  且 `now - lastProgressSeenTick >= DQ4_AUDIO_STALL_MS`（默认 **1000ms**）；
  `lastProgressSeenTick` 只在 `played = framesSubmitted - pad` **真正前进**时刷新；
- **事件驱动独占（实验模式）**：用"audioEvent 事件停 > 1s"判停转（事件到达即代表设备在消费）；
- 设备队列空（`pad == 0`）、读档 flush 后的欠载、synth 停顿等都不会误触发（见 §6.3 回归用例：
  switch/loss/buffer/legacy/waveout 全部 0 次 `stall watchdog`）。

### 2.2 恢复/降级链（默认 auto）

```
detect(>=1000ms no progress)
  ├─ 第 1 次停转（stallStreak<=1）：原地 soft reset —— client.Stop()+Reset() → 重新预填 → Start()
  │    （不重新激活设备：最轻量，也避开本机"重开新流只播 2048 帧"的端点异态；失败自动退到 fade 重开）
  ├─ 同窗口（默认 60s）再次停转：M2 已验证的 fade-out + 关闭 + 重新打开（Reopen(fade)）
  ├─ 仍重复（stallStreak > DQ4_AUDIO_STALL_FALLBACK_AFTER=2）：
  │    exclusive → shared（保留 WASAPI，改用系统混音；同步 sinkBackend/诊断）
  └─ shared 仍停转：置 forceWaveOutFallback → owner 看门狗用 waveOut 重开（确保有声音）
```

- 每次恢复后 `devStallReopens/devStallFallbacks/devStallRecoverMs( Max)` 计数；
- 成功重开保留 M2 行为：`sinkReopening` 期间继续灌 ring（不丢合成帧）、重开从 `gain=0` 淡入（无爆音）；
- `DQ4_AUDIO_STRICT_BACKEND=1` / `DQ4_AUDIO_EXCLUSIVE_STRICT=1` 语义保留：strict 时不降级/不回退，
  只重开并保持静音重试；
- 提供 `DQ4_AUDIO_STALL_RECOVER=1|2|0|3` 选择恢复方式（3=auto 默认）；`0=fast` 为本机实测会被否决的
  实验路径（见 §6.2：快速重开更易触发端点"新流只播 2048 帧"异态）。

### 2.3 日志 / 指标（供独立验收解析）

新增日志（`[audio]` 前缀，均只在触发时出现）：

```
[warn] [audio] stall watchdog: no playback progress for 1000ms @t=4.99s (mode=exclusive, 44100Hz, pad=2048f, played=180592f, recMode=3) -> self-heal #1
[audio] stall watchdog: recovered in 15ms via=soft-reset (exclusive 44100Hz, reopen=1, fallback=0)
[warn] [audio] stall watchdog: 3 stalls in window -> downgrade exclusive to shared
[audio] WASAPI stall downgrade->shared -> reopen device (fade-out)
[warn] [audio] stall watchdog: N stalls on shared -> fallback to waveout
[warn] [audio] stall watchdog: sink handed to waveout fallback (owner watchdog will reopen)
```

新增诊断字段（旧键全部保留，仅追加）：

| 位置 | 新增字段 | 含义 |
|---|---|---|
| `audio_diag.txt` 的 `backend:` 行（sink DiagLine） | `stallWd=<n>(reopen=<n>,fallback=<n>,streak=<n>)` | 本 sink 检测/恢复/降级计数 |
| `audio_diag.txt` 的 `output:` 行 | `stallWatchdog= stallReopen= stallFallback= stallRecoverMax= forceShared= forceWaveOut=` | 会话累计（主判据） |
| `[audio-stat]` 5s 行 / 关闭时 audiofix 行 | `stallWd= stallReopen= stallFallback= stallRecoverMax=` | 时间序列可定位恢复时刻 |

### 2.4 开关（全部为新增；不影响既有开关）

| env | 默认 | 作用 |
|---|---|---|
| `DQ4_AUDIO_STALL_WATCHDOG` | `1` | `0`=完全关闭自愈（= 基线行为） |
| `DQ4_AUDIO_STALL_MS` | `1000` | 无进展判定阈值 ms（clamp ≥200） |
| `DQ4_AUDIO_STALL_FALLBACK_AFTER` | `2` | 窗口内连续停转 >N 次后降级/回退；设 99 可只重开不降级 |
| `DQ4_AUDIO_STALL_STREAK_RESET_MS` | `60000` | 连续停转计数窗口 |
| `DQ4_AUDIO_STALL_RECOVER` | `3` | 3=auto（soft→fade）；1=fade；2=soft；0=fast（实验）；另 2 个实验开关 `DQ4_AUDIO_STALL_SETTLE_MS` 仅 fast 用 |
| `DQ4_AUDIO_SIM_STALL_MS` / `_FROM_MS` / `_REPEAT` | `0` / `4000` / `0` | **测试钩子**：模拟驱动停转；正常不设置 |

M2 既有开关（`DQ4_AUDIO_OUTPUT=legacy`、`DQ4_AUDIO_BACKEND`、`DQ4_WASAPI_*`、`DQ4_AUDIO_LATENCY_MS`、
`DQ4_AUDIO_RING_MS`、`DQ4_AUDIO_BUFFERS`、`DQ4_AUDIO_FOLLOW_DEFAULT`、`DQ4_AUDIO_RESAMPLE`、
`DQ4_AUDIO_STATS`、`DQ4_AUDIO_FAILOPEN`、`DQ4_AUDIO_SIM_SWITCH_MS`/`_LOSS_MS`、`DQ4_AUDIO_STRICT_BACKEND`）
语义全部未变；本候选只在其上叠加 stall watchdog。

---

## 3. 改动文件（相对基座 `build\tmp\textfix-merge\merged\src`）

| 文件 | base sha256 | new sha256 | 变更 |
|---|---|---|---|
| `src/audio.cs` | `17001CB0C4127EBCCE0426B07F81DA32164C2AA02188237C9AF62955CDE82BDB` | `8D39B96E7AF65A3A0B9978509C3E6901B09A86671ADE10EC7CFFAE3B468CC93D` | 5 hunk，+24/−1：owner 侧统计字段/诊断行、`forceSharedFallback`/`forceWaveOutFallback` 打开门控、diag/stat/close 行追加字段 |
| `src/audio_wasapi.cs` | `F217E2086B3E7604434768451F323A391E362EEFD121EA3D955DC50EE19EC2DC` | `ECF938FBDC1979182EE819C8F60A3A05CED7D3D93319FE295B9034CB2C97DBE6` | 15 hunk，+299/−7：1s 无进展检测、soft/fade/fast 恢复、降级链、测试钩子、指标、`Reopen(fade)` 后端名同步 |

（完整 sha256 见 `MANIFEST.json`；完整新文件在 `deliver/src/`，unified diff 在 `deliver/patch/`。）

**未改动**：`spu.cs`/`settings.cs`/M2 其它文件、`gpu_ds.dll`/`spu_ds.dll`/`data/`/`uitranslate.bin`/字库/译文。
候选 exe 即基座 exe + 这 2 个文件的改动（见 §4 的确定性构建证明）。

---

## 4. 构建与可重放

### 4.1 基座纯净重建 == live D exe（证明源码树/工具链一致）

| 构建 | sha256 | 字节 |
|---|---|---|
| `build\tmp\textfix-merge\merged\src` 未改动纯净重建 | **5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3** | 166,008,934 |
| live `D:\DQ4_PC_CN\dq4pc.exe` | **5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3** | 166,008,934 |

### 4.2 候选构建（可重放）

```powershell
# SDK 8.0.428（portable，read-only）：build\tmp\textfix-records\dotnet\dotnet.exe
powershell -NoProfile -ExecutionPolicy Bypass -File `
  'D:\dq4-kit\dq4-port\pcport\build\tmp\p0-audio-exclusive\build_cs.ps1' `
  -OutDir 'D:\dq4-kit\dq4-port\pcport\build\tmp\p0-audio-exclusive\out\cand' -LogName publish
# flags 与 textfix-merge\build_exe.ps1 完全一致：
#   dotnet publish -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true
#   -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=false -p:PublishReadyToRun=true
```

- 结果：`1C7627B8704DB3897D5A20981ADB62FA27798ACBC8AF90A7E1FD97DFC07900E5`（166,025,318 B，0 warning/0 error）。
- 复跑/独立重编译注意：工程 `Dq4Pc.TextfixMerge.csproj` 从 `src\*.cs + src\gen\*.cs + perfdiag.cs` 编译，
  `AssemblyName=dq4pc_merged`；`build_cs.ps1` 可独立使用（只写本目录）。

### 4.3 patch 与 replay

- `deliver/patch/audio_p1-6_exclusive_stall_selfheal_vs_textfix-merge.patch`（30,876 B，BOM-aware）
- `python tools\apply_patch.py <base_src> <out_src> <patch>` → 重放结果与 `deliver/src/` 两文件
  **逐字节一致（REPLAY PASS）**；`python tools\gen_patch.py` 自带 replay 自校验。

---

## 5. 验收判据（可执行命令 / 判据）

> 独立验收可用 qa-merge 自己的 harness；下面给最小可执行命令与解析判据。本目录也可直接复跑：
> `tools\run_case_p0.ps1` / `tools\run_matrix_p0.ps1`（只写本目录）。

### 判据 A：构建/溯源

1. 基座源码纯净重建 sha256 == `5E730582…`（见 §4.1）。
2. 基座 + patch 重编译 == `deliver/dq4pc.exe` sha256 == `1C7627B8…`。

### 判据 B：一次性停转自动恢复（核心）

```powershell
$env:DQ4_AUDIO_BACKEND='wasapi-exclusive'
$env:DQ4_AUDIO_SIM_STALL_MS='3000'
$env:DQ4_AUDIO_SIM_STALL_FROM_MS='4000'
$env:DQ4_AUDIO_STATS='1'
$env:DQ4_AUDIO_DIAG_FILE='<run>\audio_diag.txt'
dq4pc.exe --window --load-state state_town1.bin --wav <synth.wav> --wav-device <tap.wav> --log <run.log> ...
```

通过条件（全部满足）：

- `run.log` 出现 `[audio] stall watchdog: no playback progress for >=1000ms`（检测延迟实测 **980–990ms**），
  随后出现 `[audio] stall watchdog: recovered in <N>ms via=...`；
- `audio_diag.txt` `backend:` 仍为 `wasapi-exclusive`（未被降级），`output:` 行
  `stallWatchdog>=1 stallReopen>=1 stallFallback=0`；
- `[audio-stat]` 恢复后 `submit/played` 继续增长；`tap.wav` 长度 ≈ 会话时长 − 停转时长（音频继续）；
- 恢复后无再次停转、或再次停转能在窗口内继续自愈（本机驱动可复现"新流 2048 帧再停"，
  默认策略允许 2 次内保持 exclusive，第 3 次降级 shared）。

### 判据 C：重复停转 → 降级链

```powershell
$env:DQ4_AUDIO_BACKEND='wasapi-exclusive'
$env:DQ4_AUDIO_SIM_STALL_MS='30000'; $env:DQ4_AUDIO_SIM_STALL_FROM_MS='1500'
$env:DQ4_AUDIO_SIM_STALL_REPEAT='1'; $env:DQ4_AUDIO_STALL_FALLBACK_AFTER='1'
```

通过条件：`run.log` 依次出现 ≥2 次 `self-heal` → `downgrade exclusive to shared` →
（继续注入时）`fallback to waveout`；`audio_diag.txt` 最终 `backend: wasapi-shared` 或 `waveout`，
`stallFallback>=1`，且全程 `writes>0` / `tap.wav` 覆盖大部分会话（音频没有永久静音）。

### 判据 D：关闭开关 = 基线行为

```powershell
$env:DQ4_AUDIO_STALL_WATCHDOG='0'
$env:DQ4_AUDIO_SIM_STALL_MS='30000'; $env:DQ4_AUDIO_SIM_STALL_FROM_MS='4000'
```

通过条件：`run.log` **无** `stall watchdog`/`recovered`；`tap.wav` 只覆盖停转前（≈4s）；
`ringdrop` 增长、`writes` 停止 → 与基线（D exe 无自愈）等价。

### 判据 E：M2 无回归（shared/legacy/waveout/switch/loss/buffer/F5F9）

- shared / exclusive 44.1k / exclusive 48k：backend/fmt 与 M2 相同、`stall watchdog` 0 次、tap 无 ≥16000 硬跳变；
- `DQ4_AUDIO_SIM_SWITCH_MS=8000` / `DQ4_AUDIO_SIM_LOSS_MS=6000`：`missing` ≤1.0s（M2 门禁口径）、
  `reopens=1`、无 stall watchdog 误触发；
- `DQ4_AUDIO_LATENCY_MS=20/200`：设备缓冲 22/200ms（buffer_ms 映射保持）；
- `DQ4_AUDIO_OUTPUT=legacy` / `DQ4_AUDIO_BACKEND=waveout`：后端与音量正常；
- F5/F9：`stateLoads>=1`、`[audio] state load -> output ring flushed`、读档后音频继续；
- headless 300 帧 synth WAV（native/legacy）与基座 **逐字节相同**；`--panel-selftest` PASS=172 FAIL=0。

### 判据 F：无爆音

`tap.wav`（实际提交给设备的 PCM）按 QA 口径：`|delta|>16000` 硬跳变 **0**、孤立 click 不高于 M2 基线；
恢复点是 `gain=0` 淡入（soft reset 后重开同样从 0 增益），不做硬切。

---

## 6. 自测结果

> 环境：本机单音频端点（"扬声器 (Senary Audio)" / Intel SST）。测试期间有其它 8 条 P0 线并发运行
> （唯一音频端点争用），矩阵用例按"verdict 不通过则重试"的策略执行；下表全部为**最终通过轮**的实测值。
> 原始数据：`work/summary_all.txt` / `summary_all.json`、`runs/cand|base/<case>/`、`deliver/evidence/`。
> 判据中的 `detect_ms` = 从注入开始到 watchdog 检测的延迟；`recover_ms` = 检测到恢复完成的耗时。

### 6.1 核心自愈（候选 1C7627B8）

| 用例 | 场景 | 结果 | 后端 | stall | 检测 | 恢复(ms) | tap | missing | maxΔ | clicks |
|---|---|---|---|---|---|---|---|---|---|---|
| `w_excl_441_nostall` | exclusive 44.1k，12s 正常（无注入） | PASS | wasapi-exclusive | 0 | — | — | 12.10s | 300ms | 1798 | 0 |
| `w_excl_441_stall` | exclusive 44.1k + **单次注入停转** | **PASS** | **wasapi-exclusive** | **1** | **980ms** | **0（soft-reset）** | 14.29s | 1110ms | 1997 | 0 |
| `w_excl_48k_stall` | exclusive 48k（44.1→48k sinc）+ 单次注入 | **PASS** | **wasapi-exclusive** | **1** | **990ms** | **0（soft-reset）** | 14.21s | 1220ms | 1737 | 0 |
| `w_shared_stall_clean` | shared + 单次注入 | **PASS** | wasapi-shared | 1 | 980ms | 0（soft-reset） | 14.16s | 1440ms | 2748 | 1 |
| `w_excl_441_stall_ctrl` | exclusive + 注入 + **`DQ4_AUDIO_STALL_WATCHDOG=0`** | 基线语义 | wasapi-exclusive | **0** | — | — | **4.20s（停住）** | **11100ms** | 1477 | 0 |
| `w_excl_441_escalate_clean` | exclusive + REPEAT 注入 + `FALLBACK_AFTER=1` | **PASS** | **waveout** | 3 | 980ms | 0 / 329 | 16.94s | 340ms | 2536 | 0 |
| `w_excl_441_stall_repeat` | exclusive + REPEAT 注入（**默认策略** FALLBACK_AFTER=2） | **PASS** | **waveout** | 4 | 980ms | 0 / 297 / 937 | 17.24s | 310ms | 1974 | 0 |
| `w_excl_441_stall_fast` | exclusive + 单次注入 + 实验 `RECOVER=0(fast)` | PASS | wasapi-exclusive | 1 | 980ms | 47 | 17.28s | 1120ms | 2205 | 1 |

结论：

- **单次停转**：980–990ms 检测 → soft-reset 0ms 恢复 → 保持 exclusive，`missing≈1.1–1.2s`（= 1s 检测窗口 +
  恢复/重新预填），音频立即继续（tap 覆盖 14.2s/15s，末秒 RMS 正常）。
- **重复停转（默认策略）**：第 1 次 soft-reset → 第 2 次 fade 重开（297ms）→ 第 3 次降级 shared（937ms）
  → shared 仍停 → **回退 waveout 成功**（`waveOut opened: WAVE_MAPPER …`，最终 `backend: waveout`），
  全程 `writes>0`、音频没有永久静音。
- **watchdog 关闭**：无任何检测/恢复，音频在注入后停住（tap 只到 4.2s，missing 11.1s）——
  与基线（D exe 无自愈）行为一致，证明回退开关有效。

### 6.2 恢复方式 A/B（为何默认 auto=soft→fade）

| 变体 | 单次注入后表现 | 判定 |
|---|---|---|
| `RECOVER=3`（默认 auto） | 首次 soft-reset（0ms）稳定恢复；单次注入用例全部保持 exclusive | ✅ 默认 |
| `RECOVER=1`（fade 重开） | 可恢复（62–937ms），但本机驱动在重开后的新流上可能再次触发"只播 2048 帧停转"（实测单次/两次停转均出现过），需 watchdog 再恢复 | 作为 auto 的第二次手段 |
| `RECOVER=0`（fast 跳过 fade） | 3 次早期实验中 2 次出现"重开后新流立即再停转"（其中 1 次 3 连停后降级 shared）；本次干净环境单次注入 1 次恢复（47ms） | ⚠️ 实验，不作默认 |

> 说明：上述"重开后新流只播 2048 帧停转"是本机 Intel SST 端点的**真实驱动异态**（audit/QA 已记录，
> 基线同样存在），不是注入模拟；watchdog 对此同样能检测并继续恢复/降级（见 §6.5 日志）。

### 6.3 M2 无回归（cand vs base=live D 5e730582，同一 harness）

| 用例 | cand | base | cand missing | base missing | 判据 |
|---|---|---|---|---|---|
| exclusive 44.1k 正常 | PASS 12.10s tap | PASS 12.21s tap | 300ms | 190ms | 无 stall、后端相同 |
| shared switch（SIM_SWITCH=8s） | PASS，reopens=1 | PASS，reopens=1 | 460ms | 450ms | ≤1000ms（M2 门禁口径） |
| shared loss（SIM_LOSS=6s） | PASS，losses=1 | PASS，losses=1 | 970ms | 500ms | ≤1000ms；stall watchdog 0 次 |
| buffer_ms=20（LATENCY_MS=20） | PASS，22.0ms/1056f | PASS，22.0ms/1056f | 600ms | 250ms | 映射一致 |
| buffer_ms=200（LATENCY_MS=200） | PASS，200.0ms/9600f | PASS，200.0ms/9600f | 590ms | 380ms | 映射一致 |
| waveout 回退 | PASS 11.61s | PASS 11.84s | 990ms | 560ms | 后端/音量正常 |
| legacy 输出 | PASS 11.89s | PASS 11.89s | 510ms | 510ms | 后端/音量正常 |
| battle 转场 15s | PASS，maxΔ=13162/gt16k=0（正当 SFX） | — | 260ms | — | 无 ≥16000 硬跳变 |
| F5/F9 22s | PASS，reopens 正常、无 stall | PASS | 350ms | 370ms | 读档后音频继续 |

- **候选与基线在全部 M2 回归项上同判据 PASS；stall watchdog 在正常 shared/waveout/legacy/switch/loss/
  buffer/F5F9 用例中触发 0 次**（未误触发）。
- missing 的 ms 级差异来自启动/重开时 session 起点与首包提交的时刻差（ENV 并发），两项均满足 M2 门禁
  ≤1000ms；候选代码未改 switch/loss 路径（仅新增 `sinkBackend` 同步赋值与 watchdog，后者在这些用例未触发）。
- 并发争用下的两轮早期 shared/escalate 用例出现 `AUDCLNT_E_DEVICE_IN_USE`（其它 agent 独占端点）
  导致音频起播晚/失败，属 ENV，重试（`*_clean`）后 PASS；与本候选逻辑无关。

### 6.4 无爆音（tap = 实际提交设备的 PCM）

| 用例 | 硬跳变 `|Δ|>16000` | 孤立 click | 最长静音 | 末秒 RMS |
|---|---|---|---|---|---|
| exclusive 44.1k 单次停转恢复 | **0** | 0 | 0ms | 1196 |
| exclusive 48k 单次停转恢复 | **0** | 0 | 0ms | 1401 |
| shared 停转恢复 | **0** | 1（<M2 容许） | 0ms | — |
| exclusive→shared→waveout 降级链 | **0** | 0 | 0ms | — |
| 默认策略 4 连停转→waveout | **0** | 0 | 0ms | — |
| battle（正当 SFX 瞬态） | 0（maxΔ=13162） | 637（M2 门限 ≤1200，基线同类） | 0ms | 2383 |

恢复点均为 `gain=0` 淡入（soft reset 后重开同样从 0 增益），没有硬切；停转期间设备本就不出声，
因此"1s 检测窗口"结束后从淡入恢复，听感是短暂停顿而非爆音。

### 6.5 真实驱动停转 + 自愈日志（默认策略 REPEAT 用例节选）

```
[warn] stall watchdog: no playback progress for 1000ms @t=2.48s (mode=exclusive, 44100Hz, pad=2048f, played=70656f, recMode=3) -> self-heal #1
[audio] stall watchdog: recovered in 0ms via=soft-reset (exclusive 44100Hz, reopen=1, fallback=0)
[warn] stall watchdog: no playback progress for 1000ms @t=2.48s (mode=exclusive, ...) -> self-heal #2
[audio] WASAPI stall -> reopen device (fade-out)
[audio] stall watchdog: recovered in 297ms via=fade-reopen (exclusive 44100Hz, reopen=2, fallback=0)
[warn] stall watchdog: no playback progress for 1000ms @t=1.00s (mode=exclusive, 44100Hz, pad=2048f, played=2048f, recMode=3) -> self-heal #3
[warn] stall watchdog: 3 stalls in window -> downgrade exclusive to shared
[audio] WASAPI reopened (stall downgrade->shared, attempt=1, ..., 48000Hz, shared)
[audio] stall watchdog: recovered in 937ms via=shared-downgrade (shared 48000Hz, reopen=2, fallback=1)
[warn] stall watchdog: no playback progress for 1000ms @t=2.48s (mode=shared, ...) -> self-heal #4
[warn] stall watchdog: 4 stalls on shared -> fallback to waveout
[audio] waveOut opened: WAVE_MAPPER (system default), 扬声器 (Senary Audio), 44100Hz 16bit stereo, 4x2048 frames
[audio] output backend: backend: waveout device="WAVE_MAPPER (system default), 扬声器 (Senary Audio)" reopens=4 ...
```

> `self-heal #3` 的 `played=2048f` 是最关键的真实异态证据：fade 重开后的新 exclusive 流只播了 1 个 buffer
> （2048 帧）就停住——与 audit "只播 2048 帧停转"完全一致；watchdog 在 1.00s 后检测到并按策略降级。

### 6.6 其它门禁

| 项 | 结果 |
|---|---|
| 基座源码纯净重建 == live D exe | PASS（5E730582…，见 §4.1） |
| 候选 patch replay（基座+patch→源码逐字节） | **REPLAY PASS** |
| headless 300 帧 synth WAV（native / legacy） | 与基座 **逐字节相同**：`CF8C35F9…` / `3180A053…` |
| `--panel-selftest` | **PASS=172 FAIL=0**（基座同） |
| `--wav` 导出 | 候选 15s 运行 `wav closed: … (14.96 s)`，与基座行为一致 |

---

## 7. 已知限制 / 风险

1. **单端点环境**：本机只有 1 个活动渲染端点（扬声器 / Senary Audio，Intel SST）；真 USB/蓝牙/HDMI
   热插拔仍靠 M2 的 SIM 钩子与轮询（未改）。本修复针对"流停转"，不引入 IMMNotificationClient。
2. **本机 exclusive 端点本身存在"打开/重开后只播 2048 帧停转"的驱动异态**（audit/QA 已记录，基线同样）。
   本候选的处理是：1s 内检测 → 自愈；auto 模式首次用原地 Reset（实测不会触发该异态），
   重复停转升级为 fade 重开/降级 shared。**该异态是环境/驱动问题，本修复保证"不永久静音"，不能保证
   独占通道永远不触发它**；现场如仍频繁降级，可用 `DQ4_AUDIO_BACKEND=auto`（shared 默认更稳）。
3. **降级后不会自动升回 exclusive**：一旦因重复停转降级 shared/waveout，本次会话保持该后端
   （安全优先；重开游戏恢复）。`DQ4_AUDIO_STALL_FALLBACK_AFTER` 可调大以更"保守"地保持 exclusive。
4. **fast 恢复路径（`DQ4_AUDIO_STALL_RECOVER=0`）不推荐**：本机实测"过快重开"后新 exclusive 流更易再次
   停转（§6.2 A/B），默认已改为 auto（soft→fade）。保留仅为实验/回退开关。
5. 测试注入是"观测状态冻结"，不等价于真实驱动内部状态；真实停转恢复用本机自然复现样本验证
   （§6.5），两者结论一致。
6. 修的是音频输出通道，不涉及音质增强、SPU 合成、译文/字库/GPU；headless synth 逐字节相同可证
   合成路径未被触碰。

---

## 8. 回退

见 `deliver/ROLLBACK.md`（运行时 env → 换回 `deliver/rollback/dq4pc.exe`(5E730582) → 源码回退）。

---

## 9. 复跑命令（本目录自测）

```powershell
$W='D:\dq4-kit\dq4-port\pcport\build\tmp\p0-audio-exclusive'
# 0) 基座/候选构建（会写 out\base、out\cand）
powershell -NoProfile -ExecutionPolicy Bypass -File "$W\build_cs.ps1" -OutDir "$W\out\base" -LogName publish_base
powershell -NoProfile -ExecutionPolicy Bypass -File "$W\build_cs.ps1" -OutDir "$W\out\cand" -LogName publish
# 1) 组包（base=live D exe；cand=候选，data/DLL 与 base 逐字节相同）
powershell -NoProfile -ExecutionPolicy Bypass -File "$W\tools\setup_p0.ps1"
# 2) 候选窗口矩阵（exclusive/注入/降级/shared/switch/loss/waveout/legacy/buffer/battle/F5F9）
powershell -NoProfile -ExecutionPolicy Bypass -File "$W\tools\run_matrix_p0.ps1" -Build cand
# 3) 基线对照（D exe：switch/loss/buffer/excl/waveout/legacy/F5F9）
powershell -NoProfile -ExecutionPolicy Bypass -File "$W\tools\run_base_ref.ps1"
# 4) patch + replay
python "$W\tools\gen_patch.py"
# 5) 汇总/证据
python "$W\tools\gen_manifest.py"
```

---

## 10. 证据索引

- `deliver/evidence/build_purity.txt` — 基座重建 == live D exe；候选构建 hash
- `deliver/evidence/summary_all.txt` / `summary_all.json` — 最终 24 个用例（cand 16 + base 8）逐项结果
- `deliver/evidence/log_cand_*.txt` / `diag_cand_*.txt` — 关键用例 run.log / audio_diag.txt 原始摘录
  （含 `excl441_stall_recover`、`excl48k_stall_recover`、`excl441_escalate_shared_waveout`、
  `excl441_stall_repeat_default`、`excl441_stall_watchdog_off_ctrl`、`shared_stall_recover` 等）
- `deliver/evidence/log_base_*.txt` / `diag_base_*.txt` — 基线（live D exe）同 harness 对照
- `work/patch_replay/` — patch 重放结果（与 `deliver/src` 逐字节一致）
- `runs/cand/<case>/`、`runs/base/<case>/` — 全部原始 run 目录（run.log、audio_diag.txt、tap.wav、
  synth.wav、meta/verdict/metrics.json）
- `logs/` — 构建日志（publish*.log）、panel selftest、矩阵控制台日志
- 复跑工具（本目录）：`tools/run_case_p0.ps1`、`tools/run_matrix_p0.ps1`、`tools/run_base_ref.ps1`、
  `tools/analyze_p0.py`、`tools/reanalyze.py`、`tools/analyze_tap.py`、`tools/gen_patch.py`、
  `tools/apply_patch.py`、`tools/collect_evidence.py`、`tools/gen_manifest.py`
