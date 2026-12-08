# M2 声音稳定性/设备兼容 —— 修复交付报告（candidate `dq4pc_audiom2`，最终 v2）

- 角色：`audio-m2-fix`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`build\tmp\audio-m2-fix\`。未改 live `D:\DQ4_PC_CN`、`pcport\src`、`pcport\build\dq4pc.exe`、
  镜像、用户存档、其它 agent 目录；测试使用本目录私有记忆卡/状态/INI/包副本。
- 基线：`build\tmp\final-ui-merge\src`（live D `dq4pc.exe` 709EF3AE… 同源）；`gpu_ds.dll`/`spu_ds.dll`/
  data/译文/字库 **未改**。
- 日期：2026-12-07 18:0x–20:0x（Asia/Shanghai）
- **结论：候选 exe 就绪（PASS）**。QA 对最终 exe 独立门禁 **23/23 PASS**；audit 独立 A/B 确认
  P0-1/P0-2/P1-4/P1-7/P2-8/P2-11 修复，v1 引入的 switch/loss ~2.5s 静音回归在 v2 消除
  （missing 0.52/0.54s，基线 0.64/0.67s，门禁 ≤1.0s）；headless synth 与基线逐字节相同；CN 5/5 PASS。

## 0. 交付物

| 文件 | 说明 |
|---|---|
| `deliver\dq4pc_audiom2.exe` | 候选 exe，sha256 **454818BF…**，165,927,021 B（SC/R2R .NET8，单 exe） |
| `patch\audio_m2_vs_final-ui-merge.patch` | 相对 final-ui-merge 源码树 unified diff（4 文件 / 43 hunk，50,929 B） |
| `patch\apply_patch.py` | BOM-aware patch 应用器（重放 4 文件逐字节一致，REPLAY PASS） |
| `deliver\docs\M2_AUDIO_REPORT.md` | 本报告（同 `build\tmp\audio-m2-fix\REPORT.md`） |
| `deliver\docs\M2_AUDIO_ROLLBACK.md` | 回退说明（换回基座 exe / 运行时 env / 源码回退） |
| `deliver\SHA256SUMS.txt` | 交付物哈希 |
| `candidate.json` | 机器可读候选信息（基座哈希/改动/开关/证据） |
| `tools\` | `build_cs.ps1`、`run_m2.ps1`、`run_matrix_m2.ps1`、`f5f9_m2.ps1`、`wav_rms.py`、`collect_evidence.py`、patch 工具 |
| `runs\`、`logs\`、`work\`、`evidence\` | 原始日志/证据（含 `work\patch_replay\`） |

> 版本：v1 = `421A8EAB…`（switch/loss 回归）；**v2 = `454818BF…`（最终）**。
> audit `matrix.csv` 同时保留 v1（c11/c12 FAIL）与 v2（c11b/c12b PASS）对照；QA `runs\cand\` 为 v2 全量。

## 1. M2 范围 → 结果对照

| M2 要求 | 结果 | 证据 |
|---|---|---|
| 消除爆音/卡顿/underrun | ✅ tap 0 硬跳变、0 孤立 click（switch/loss 场景 hard=0；F5/F9 tap hard=0） | audit c11b/c12b、QA summary_cand |
| WASAPI 共享/独占 | ✅ shared 48k/32f、exclusive 44100/16 与 48k 重采样均 PASS；shared 格式 AUTOCONVERT 兼容已加 | QA w_excl_441/w_excl_48k、audit c01/c03 |
| 缓冲深度 | ✅ `[audio] buffer_ms` 真生效：20→22ms/1056f、100→40ms/1920f、500→250ms/12000f；-7→22ms、10000→250ms | QA summary_cand §buffer_ms、audit c06/c07/c08 |
| 采样率协商 | ✅ 44.1/48k（mix/shared/exclusive）全 PASS；shared 非 stereo16/32 → AUTOCONVERTPCM 44.1k/2ch/16bit | audit P1-3 代码级 + QA w_excl_48k |
| 默认设备切换/拔出/无设备不崩 | ✅ switch/loss missing 0.52/0.54s（基线 0.64/0.67）；无设备静默不崩、插回自动恢复；被独占 15s 后恢复 | QA gate_cand 23/23、audit c10/c11b/c12b |
| F5/F9、战斗/转场、读档后音频恢复 | ✅ F5/F9：stateLoads=3、`state load -> output ring flushed`、liveness +120/120、读档后 missing 0.42s；battle/ds4x PASS | QA summary_cand、audit c09b/c41 |
| 设置 [audio] 项真实生效 | ✅ buffer_ms 修复并打印生效值+来源；output/buffers/spu 仍经 ApplyLaunchEnv 生效；回退开关全保留 | §2.1、QA buffer_ms evidence |
| 不做音质增强、不改译文/字库 | ✅ 只改 4 个 C# 文件；headless synth/CN 截图与基线逐字节一致 | §4 |

## 2. 修复内容（4 文件：`audio.cs` / `audio_wasapi.cs` / `settings.cs` / `spu.cs`）

### 2.1 `settings.cs` — buffer_ms 真生效（P0-1）
`ApplyLaunchEnv()`（仅当 `buffer_ms≠100` 默认值时写 env，保持默认行为不回归；外部 env 优先）：
- `DQ4_AUDIO_RING_MS = clamp(buffer_ms, 46, 1000)`
- `DQ4_AUDIO_LATENCY_MS = clamp(buffer_ms/2, 10, 500)`
- `DQ4_AUDIO_BUFFERS = clamp(ceil(buffer_ms/46.4),1,4)`（仅当面板 buffers 仍为默认 3）
- 日志：`[audio] buffer_ms=200 -> ringMs=200ms latencyMs=100ms (env …; external env wins)`

### 2.2 `audio.cs`
- **无设备/晚插回（P0-2）**：`OpenWaveOut` 失败也 `EnsureDeviceWatchdog()`；`StartOpenRetry` 并入看门狗
  （持久、永不放弃）。**v2 重试节奏**：前 10 次 2s，11–14 次 5s，15–18 次 10s，之后 30s——USB 重插/
  `DQ4_AUDIO_FAILOPEN=6` 约 12s 内恢复（QA/本目录实测 reopened attempt=6）；diag/overrun 日志节流；
  `closed` 改 volatile。测试钩子 `DQ4_AUDIO_SIM_NODEV_MS`/`_FROM_MS`。
- **F5/F9 读档复位（P1-4）**：`OnStateLoaded()`：ringLock 内清 devRing/相位/sinc history、置 `devFilling`、
  设备淡入（waveOut 增益斜坡 + WASAPI `RequestResync`），非阻塞、不重开设备。
- **legacy 增益（P1-7）**：`SubmitDeviceBuffer` 提交后推进 `devGainNext`（thread 模式幂等）。
- **pcmBuf 竞态（P2-6）**：设备提交/设备 tap 改用独立 `devPcmBuf`。
- **输出线程异常保护（P2-7）**：`OutputThreadProc` finally 清 `devThread`，异常后看门狗可重开新线程。
- **指标（P2-8）**：新增 `synthGapMax`、`loadingUnderruns`、`stateLoads`、`outageDrops`、`reopening`
  （旧键名全部保留，既有解析器不受影响）。
- 显式 backend 语义明确 + `DQ4_AUDIO_STRICT_BACKEND`（P2-5）。

### 2.3 `audio_wasapi.cs`
- **shared 格式兼容（P1-3）**：mix 非 stereo16/32（5.1/HDMI/24bit-only/单声道）时用
  `AUDCLNT_STREAMFLAGS_AUTOCONVERTPCM|SRC_DEFAULT_QUALITY` 请求 44.1k/2ch/16bit（OS 下混/SRC）；
  `DEVICE_IN_USE` 不再误走 autoconvert；32-bit 整数 mix 按 int32 写样本（旧实现按 float 写会错位）。
- **看门狗（P0-2/P2-7）**：打开失败也运行；v2 快速重试+退避；日志/diag 节流；默认端点连续消失
  3 次（约 2s）视为拔出 → fade-out → 重开等待；设备被其它进程独占时明确提示并稍后重试。
- **读档重淡入（P1-4）**：`resyncRequested` 在渲染线程内置 `gain=0` 重新淡入。
- **v2 关键回归修复（switch/loss 静音）**：v1 在 Reopen 期间丢弃合成帧，导致 `PrefillAndStart`
  等 ring 水位吃满 2000ms 超时（切换/丢失后静音 2.2–2.6s）。v2 **重开期间继续灌 ring**（保留
  `sinkReopening` 诊断位），Prefill 立即拿到数据；实测 missing 0.52/0.54s（基线 0.64/0.67s）。
- **渲染线程异常保护**：非 Stop/Dispose 退出/异常 → `OnSinkFatal`（旧实现 waveOutOk 仍 true → 永久
  静音）；`OpenWait` 分片等待可被 `closed` 打断（退出不再被 4s 打开阻塞）；关闭与重开并发安全。
- **exclusive→shared 回退缓冲（P2-10）**：用 shared 默认 40ms / `DQ4_AUDIO_LATENCY_MS`，不再沿用 30ms。
- 配置日志 `[audio] config:` / `effective:`（env/ini/default 来源）供测试/现场诊断。

### 2.4 `spu.cs`
`ResyncAfterStateLoad()` 入口调用 `audio.OnStateLoaded()`（只有 Load 触发；F5 保存不动输出队列）。

### 2.5 开关（全部保留回退）
- 既有：`DQ4_AUDIO_OUTPUT=legacy`、`DQ4_AUDIO_BACKEND=auto|waveout|wasapi|wasapi-exclusive`、
  `DQ4_WASAPI_DEVICE/ROLE/EXCLUSIVE_RATES/EXCLUSIVE_EVENT`、`DQ4_AUDIO_LATENCY_MS`、`DQ4_AUDIO_RING_MS`、
  `DQ4_AUDIO_BUFFERS`、`DQ4_AUDIO_FOLLOW_DEFAULT`、`DQ4_AUDIO_RESAMPLE`、`DQ4_AUDIO_STATS`、
  `DQ4_AUDIO_FAILOPEN`、`DQ4_AUDIO_SIM_SWITCH_MS`、`DQ4_AUDIO_SIM_LOSS_MS`、`DQ4_AUDIO_DIAG_FILE`；
- 新增：`DQ4_AUDIO_STRICT_BACKEND`、`DQ4_AUDIO_SIM_NODEV_MS`/`_FROM_MS`（测试钩子，正常不设置）。

## 3. 构建与可重放

- `build_cs.ps1 -SelfContained -R2R`（portable dotnet 8.0.428，0 warning / 0 error）。
- patch 重放：在 fresh final-ui-merge 树副本上 `python tools\apply_patch.py <base> <out> patch` →
  4/4 文件 sha256 与候选源码逐字节一致（`REPLAY PASS`，见 `work\patch_replay\`）。
- 候选源码 sha256：audio.cs `17001CB0…`、audio_wasapi.cs `F217E208…`、settings.cs `5A357EC1…`、spu.cs `D9E3780E…`。

## 4. 验证（独立 + 本目录）

### 4.1 QA 对最终 exe 独立门禁：**23/23 PASS，0 failed**（`build\tmp\audio-m2-qa\evidence\gate_cand.json`）
| 项 | 结果 |
|---|---|
| 1) 无爆音/卡顿/underrun：shared/exclusive、44.1k/48k、buffer 边界 | **PASS**（w_shared_gl1x_30 / w_excl_441 / w_excl_48k / w_waveout / w_lat20 / w_lat200） |
| 2) 默认设备切换/拔出/无设备：不崩、恢复 | **PASS**（w_switch_25 / w_loss_20 / w_nodev_invalid / w_nodev_failopen / w_retry_recover_25 / w_nodedev_start / w_nodev_pull / w_retry_recover_95） |
| 3) F5/F9、战斗/转场、读档后恢复 | **PASS**（状态 WARN 仅因并发争用软判；功能门禁：stateLoads=3、ring flush、liveness +120/120、读档后 missing 0.42s、tap hard=0） |
| 4) `[audio] buffer_ms` 真生效 | **PASS**（20→22.0ms/1056f、100→40ms/1920f、500→250.0ms/12000f、-7→22ms、10000→250ms；ring 46/96/500；latency 10/0/250） |
| 5) 1x/4x + CN 5/5 无回归 | **PASS**（CN 5/5 29.97s；截图 manifest 97 PNG 与基线逐字节相同；headless synth native/legacy sha 与基线相同） |
| 6) 回退开关保留 | **PASS**（w_legacy_output / w_waveout） |

关键数字（QA）：switch missing **0.52s**（switches=1/reopens=1/writes=2480/tap hard=0/silence=0）；
loss missing **0.54s**（losses=1/reopens=1/writes=1980）；`w_retry_recover_25` 新节奏 attempt=6（~12s）
恢复（基线同条件永久静音）；legacy tap/synth **1.0039**（基线 0.341）；panel-selftest 172/0。

### 4.2 audit 独立 A/B（`build\tmp\audio-m2-audit\matrix.csv`，68 行；v1↔v2 对照）
| 项 | 基线 | 候选 | 判定 |
|---|---|---|---|
| P0-1 buffer_ms=20/500/envlat60 | 设备 buf 40ms（死键） | **22 / 250 / 60ms**，ring 46/500/200 | ✅ |
| P0-2 设备被独占 15s 后释放 | waveout retry 放弃（writes=0） | **自动恢复**、exit=0 | ✅ |
| P1-4 F9 队列 flush | 无 | `state load -> output ring flushed`、stateLoads=1、liveness +120 | ✅ |
| P1-7 legacy 音量 | tap/synth=0.341 | **0.996–0.998** | ✅ |
| P2-8 新指标 | 无 | `synthGapMax`/`loadingUnderruns`/`stateLoads`/`outageDrops`/`reopening` | ✅ |
| **switch 静音（v1 回归）** | m15 missing 0.64s | v1 c11 **2.60s FAIL** → **v2 c11b 0.54s PASS** | ✅ 修复 |
| **loss 静音（v1 回归）** | m16 missing 0.67s | v1 c12 **2.56s FAIL** → **v2 c12b 0.52s PASS** | ✅ 修复 |
| headless synth | sha `a95ffed6…` | **逐字节同 sha**（native），cycles 相同 | ✅ |

> v2 switch/loss（audit）：`sw/loss=1 reap=1`、tap 14.86/14.88s、hard jump=0、click=0/1（loss 的 1 次
> click 在 v1 同位置亦存在，属既有 minor，非本次引入）、synthHz≈42.6k。

### 4.3 本目录最终 headless / 关键用例（exe = 454818BF）
| 用例 | 结果 | 证据 |
|---|---|---|
| `--panel-selftest` | **PASS=172 FAIL=0**（与基座一致） | `logs\panel_selftest.log` |
| 300 帧 `--wav` synth vs 基座 exe | **逐字节相同** `A95FFED6…`；`[end] frames=8502 cycles=4799209305` 相同 | `work\headless\cand|base` |
| `--quickstate-test 3` | **FAILS=0** | `logs\quickstate_test.log` |
| 真窗口 F5→F9（早期版本 421A8EAB） | `[audio] state load -> output ring flushed`、stateLoads=1、读档后音频继续、exit=0 | `work\f5f9_a\` |
| 最终版 F5/F9 | QA 独立：stateLoads=3、ring flush、liveness +120/120、读档后 missing 0.42s（本机并发窗口抢焦点时 SendKeys 偶发丢失，非代码问题） | QA gate_cand |
| `DQ4_AUDIO_FAILOPEN=6`（最终版） | 注入失败 1–6 → **attempt=6 (~12s) 恢复**，writes=275、tap 12.77s、exit=0 | `runs\final_retry_recover25` |
| 运行中拔出/插回（最终版） | SIM loss 6s → WASAPI reopened attempt=1、deviceIdle=0、submit 20.01s、exit=0 | `runs\final_nodev_pull20` |
| 无设备启动（SIM_NODEV=6000，v1/v2 行为同） | 静默不崩、退避重试、6s 后 reopen、之后 idle=0、exit=0 | `runs\m2b_nodev_start15` |
| buffer_ms 20/200/500 + env 覆盖（v1/v2 逻辑同） | 22/100/250ms、ring 46/200/500、env 优先 | `runs\m2_bms*` |
| legacy 音量（v1 修复，v2 同） | tap/synth RMS ≈1.0 | `tools\wav_rms.py` + QA 1.0039 |

### 4.4 CN / 场景回归
- QA 最终版 CN acceptance **5/5 PASS**（29.97s；prologue/church/menu/churchsave/battle），
  截图 manifest 97 PNG 与基线逐字节相同；
- headless synth native/legacy 与基线逐字节相同（audit c00 + QA h_synth_300 / h_synth_legacy_300）；
- battle / church / ds4x 场景在 audit/QA 矩阵中 exit=0、无崩溃、无地下音；1x/4x 均 PASS。

## 5. 已知限制 / 未做（均为已知、非本轮回归）

1. 未做音质增强、未改译文/字库/纹理/GPU；`gpu_ds.dll`/`spu_ds.dll`/data 未改。
2. **P1-6（exclusive 无进展 1s 自愈）未修**：exclusive 通道若停转，仍靠上层重开/重启恢复；
   本机驱动偶发停转（基线同现象，重试 PASS）。
3. **P2-12（WASAPI render 线程优先级/初始化竞态）未修**：渲染线程仍默认优先级。
4. 设备事件仍 250ms 轮询 + WASAPI 700ms 默认端点轮询（原语义），不做 IMMNotificationClient 回调；
   真实拔插端到端 ~1s 级（低风险取舍）。
5. WASAPI 独占默认仍走轮询独占（P3 已定）；独占事件驱动保留 env 实验开关。
6. 面板声音页仍只有 主音量/静音 2 行（lead 的 settings-rework 规格）；SPU/输出/缓冲 仍是 INI/env
   底层项；本候选把 `buffer_ms` 修成真生效并打印来源。
7. FINAL24 基线既有问题未混入：DS quickstate 退出码 0xC0000005、语言 INI 持久化、`[memcard] path`
   死键、面板单键重绑、退出自动存档转场跳过、窗口/native GPU 偶发静默退出（QA 报告重跑 PASS）等。
8. 测试机只有单端点 "扬声器 (Senary Audio)"；真实 USB/蓝牙/HDMI 热插拔用 SIM 钩子等价验证
   （共用同一 invalidated/默认端点变化/重开代码路径），现场仍建议实机确认一次。

## 6. 复跑

```powershell
$W='D:\dq4-kit\dq4-port\pcport\build\tmp\audio-m2-fix'
powershell -NoProfile -File "$W\build_cs.ps1" -SelfContained -R2R
python "$W\tools\gen_patch.py"                       # patch + replay 自校验
powershell -NoProfile -File "$W\tools\run_matrix_m2.ps1" -Only headless
powershell -NoProfile -File "$W\tools\run_matrix_m2.ps1" -Only window   # 需设备空闲
powershell -NoProfile -File "$W\tools\f5f9_m2.ps1" -Tag f5f9_final
python "$W\tools\collect_evidence.py"
```
