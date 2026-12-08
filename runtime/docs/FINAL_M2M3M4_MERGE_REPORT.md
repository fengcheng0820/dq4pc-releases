# REPORT · 最终候选：M2(声音) + M3(画面) + M4(性能) 合并（final-m2m3m4-merge）

- 角色：`final-m2m3m4-merge`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`build\tmp\final-m2m3m4-merge\`。未改 live `D:\DQ4_PC_CN` / `pcport\src` /
  `pcport\build\dq4pc.exe` / 镜像 / BIOS / 用户存档 / 译文 / 字库 / 侧车 / 其它 agent 目录。
- 日期：2026-12-07 20:2x–21:0x（Asia/Shanghai）
- 范围遵循用户指令：**wide / 16:9 不测、不改**（wide 启动器保持 `truecolor` 原样；M4 新 fast path
  全部带 `!wide` 条件，对 wide 帧不生效）。
- 判定：**最终候选就绪**（3-way 合并可重放、构建可复现、M4/M3/M2/取名/标题/菜单门禁全绿；
  M4 的 15 帧周期性尖峰在窗口 A/B 中消失，work p99 改善 13.1–16.9 ms；4x 零拷贝按指令不默认开）。

---

## 0. 一句话结论

在 **M2+M3 统一树**（`build\tmp\m2m3-merge\src`，exe `1F8B1A1F…` / 165,992,550 B，gpu_ds.dll
`BEF45B16…`）上，应用 **M4 性能候选**的 4 个文件改动（新增 `m4perf.cs`，改 `uitranslate.cs` /
`win.cs` / `program.cs`），得到最终候选：

- **exe**：sha256 `6F1330C036899841B5CAF6063061B038D22AC94A49D8F0E2D5D537F2A5059950`，
  **166,008,934 B**（SC/R2R .NET 8 单文件；同一源码树两次独立构建 sha 相同；构建日志 0 warning / 0 error）
- **gpu_ds.dll**：`BEF45B16EC0E5309A345BE1A9586A64206DB26EA5E3A8420DC885F35CDBD8D80`（M3 候选原样，**未改**）
- **spu_ds.dll**：`EF7DBC310F2982A64CC94C5E47694D5E24EA6E69BAED55B74A59B624329F1767`（**未改**）
- **13 个非 wide 启动器**：`--gpu-ds-dither psx`（与 M2+M3 包逐字节相同，**未改**）；
  wide 启动器保持 `truecolor`（**未改、未测**）
- **包**：`bin\final\`（exe+DLL+15 启动器+data 侧车+save 双卡/标题快照+docs/patch/evidence/SHA/回退）

关键 3-way 点：**M3 在 `program.cs` 的 DS dither 默认 psx 与 `--shot` drain 改动全部保留**，
M4 在 `program.cs` 只新增 1 行 `M4Perf.Install()`；`win.cs`/`uitranslate.cs` 在 M2+M3 树中与 A473
基座逐字节相同，M4 patch 逐 hunk **0 冲突**应用；合并后源码相对 M2+M3 树**恰好 4 个文件**差异。

---

## 1. 输入 / 基座

| 层 | 来源 | sha256 / 大小 |
|---|---|---|
| M2+M3 统一树 | `build\tmp\m2m3-merge\src`（60 文件 = FINAL-NAME-MENU A473 60 文件 + M3 program.cs 两处 + M3 gpu.cs 两行注释 + M2 音频 4 文件） | exe `1F8B1A1F…` / 165,992,550 B |
| M3 gpu_ds.dll | `build\tmp\m2m3-merge\bin\final\gpu_ds.dll` | `BEF45B16…` / 2,268,672 B（legacy 读档首帧 Nx 修复） |
| M4 补丁 | `build\tmp\m4-perf-opt\patch\m4_perf_opt_vs_A4739735.patch` | 28,363 B / 4 文件 / 20 hunks（vs A473 final-name-menu 树） |
| M4 基线 exe | A4739735 | 165,976,166 B |
| A473 源码树（M4 patch 基座） | `build\tmp\final-name-menu-merge\src` | 60 文件 |
| fina-ui 基线 exe（M2 音频 A/B / SREG 参考） | `build\tmp\final-ui-merge\bin\final-ui\dq4pc.exe` | `709EF3AE…` |
| FINAL24 基线 exe（JP 标题参考） | `build\tmp\final24merge\bin\final24\dq4pc.exe` | `085D4B5F…` |

## 2. 合并操作与可重放（3-way）

1. `src\` = `m2m3-merge\src` 完整副本（60 文件，含 `src\gen\` 2 文件）。
2. 用 M4 自带 `apply_patch.py` **先 --check 后应用** 到 `src\`：4 文件全部逐 hunk 命中，
   **0 冲突 / 0 上下文失配**（`logs/merge_apply.log`）。
3. 3-way 核对（`work/mergeaudit/`）：
   - `final program.cs` vs `m2m3 program.cs`：**只多 1 行** `M4Perf.Install()`（diff 612 B，
     `program_final_vs_m2m3.diff`）；
   - `final program.cs` vs `m4 program.cs`：差异**恰好 = M3 的 program.cs 改动**（DS dither 默认 psx
     + `DrainDsBeforeShot` 定义与 4 处调用，`program_final_vs_m4.diff`）→ 两方改动都保留；
   - `win.cs` / `uitranslate.cs` / `m4perf.cs` 与 M4 候选树 **sha256 逐字节相同**；
   - 全树审计（`work/mergeaudit/source_diff_audit.json`）：
     vs M2+M3 树 missing=0 / **differ=3 + 新增 1（恰为 M4 四文件）**；
     vs M4 树 differ=6 = M2 音频 4 文件 + M3 `program.cs` + M3 `gpu.cs`（**2 行注释，无代码**）；
     vs A473 树 differ=8 + 新增 m4perf.cs = M2 4 + M3 program.cs + M3 gpu.cs 注释 + M4 4。
4. `gpu_ds.cs` 与 M2+M3 树逐字节相同 → **M4 的 4x 零拷贝改动未被带入**（该改动在 M4 内已回退），
   默认 4x 路径与 M2+M3 完全一致；`DQ4_ZEROCOPY=0/1` 既有语义不变。
5. 构建：`build_cs.ps1 -SelfContained -R2R`（便携 dotnet 8.0.428，`Dq4Pc.M2M3M4.csproj`，
   AssemblyName/RootNamespace 与 M2+M3 相同）→ `6F1330C0…` / 166,008,934 B。
6. `bin\sc2\` 为**第二次独立构建**，sha256 同样 `6F1330C0…`（构建可复现）。
7. 包内 exe 仅改名（`dq4pc_merged.exe` → `dq4pc.exe`，sha 不变）；gpu_ds/spu_ds/data/启动器
   全部取 M2+M3 包原样（逐 sha 核对相同，见 `evidence/gates_summary.json`）。

## 3. M4 性能收益（fast vs legacy A/B，最终 exe 自 A/B）

### 3.1 headless 扫描器等价性 + 开销（`tools_m4/m4_scan_ab.ps1`，state_town1，1200 帧 soft）

| 变体 | exit | PNG 21 张 sha 列表 | patch 行 sha | patches/scans | lastScanMs |
|---|---|---|---|---|---|
| fast（默认） | 0 | `486A46C3…`（2 次相同） | `99B908C2…`（2 次相同） | 10 / 80 | **0.60 / 0.93 ms** |
| legacy（`DQ4_M4_UITRANSLATE_FAST=0`） | 0 | `486A46C3…`（2 次相同） | `99B908C2…`（2 次相同） | 10 / 80 | **6.33 / 6.54 ms** |

→ fast 与旧扫描器**像素/命中/写入地址逐字节一致**；单次扫描 **6.3–6.5 ms → 0.60–0.93 ms（约 7–10x）**；
1200 帧墙钟 5.57 s → 4.99 s（−0.58 s，约 −0.48 ms/帧均摊）。

### 3.2 真实窗口逐帧 A/B（`tools_m4/m4_final_win_ab.ps1`；4:3；13 s；稳态 = 剔除载入后前 120 帧；每格 2 轮取干扰最少的一轮）

| 场景/档 | work p95 (fast / legacy) | work p99 (fast / legacy) | Δwork p99 | interval p99 (fast/legacy) | >20ms 帧 (fast/legacy) | legacy 尖峰按 frame%15 | fast 尖峰 |
|---|---|---|---|---|---|---|---|
| town 1x-GL | 7.87 / 14.57 ms | **9.28 / 24.82 ms** | **−15.54 ms** | 17.64 / 25.00 ms | **0 / 20** | `{14: 20}` | `{}` |
| town 1x-DS | 10.81 / 17.46 | **12.10 / 25.21** | **−13.11** | 17.64 / 25.35 | **1 / 22** | `{14: 21, 8: 1}` | `{11: 1}` |
| town 4x-DS | 6.40 / 14.47 | **7.24 / 24.09** | **−16.85** | 18.14 / 24.28 | **1 / 19** | `{14: 18, 13: 1}` | `{11: 1}` |
| town 8x-DS | 7.59 / 16.03 | **9.73 / 24.28** | **−14.55** | 18.05 / 24.50 | **1 / 20** | `{14: 19, 13: 1}` | `{13: 1}` |

- **15 帧周期尖峰**：legacy 的 >20ms 帧 **18–21/21–22 个集中在 `frame%15==14`**（即每一次 uitranslate
  全 RAM 扫描帧）；fast 组 **0–1 个且不在 14 槽**（散在 8/11/13，属环境/载入噪声）→ **周期尖峰消失**。
- work p99 改善 **−13.1 ~ −16.9 ms**，work p95 改善 **−6.7 ~ −8.4 ms**，interval p99 改善 **−6.1 ~ −7.7 ms**。
- 帧间隔 p95 稳定在 17.5–17.8 ms（60fps cap），fast 组 0–1 drops/13s；`fps=59.8–60.3`。
- UI 合成单次拷贝（M4-2）小正收益：4x `paint p50 2.39→2.07 ms`、`p99 5.92→5.12 ms`；1x 差异在噪声内。
- 逐帧 `DQ4_M4_FT_DUMP` CSV 与分析：`work/perf/ft_fast_*_t*.csv`、`work/perf/ab_summary.json`、
  `logs/win_ab_analyze.log`。

### 3.3 M4 功能/像素门禁

| 门禁 | 结果 |
|---|---|
| CN 5/5 × {DS1x, DS4x, DS8x, soft1x}（出货默认 dither） | **4 档全 PASS（5/5）**，`cn_glyphs=1860`；总耗时 34.3/36.4/47.8/25.2 s |
| **CN 截屏 388 张 vs M2+M3 基线** | **97/97 × 4 档 = 388/388 PNG sha256 逐字节相同**（`logs/cn_manifest_cmp.log`） |
| CN 文本/字形/uitranslate 计数器 vs 基线 | **120 项检查 0 差异**（只允许 M4 新增 fastscans/fast/lastScanMs 字段；`logs/cn_textstats_cmp.log`） |
| 菜单/场景渲染回归 vs FINAL-UI 参考 | S1/S3/S10/status/battle **33/65/73/161/35 = 367/367 帧 0 差**（`work/sreg_summary.json`） |
| `--panel-selftest` | **PASS=172 FAIL=0** |
| `--name-input-shot` | **PASS=177 FAIL=0**，72 PNG |
| FMV hi-res 自检（真实片尾 STR，4x scanout） | `frames=120 hiresFrames=120 uploadMatches=960 composited=5`，0 fail |
| FT dump 默认关 | 不设 `DQ4_M4_FT_DUMP` 时日志 **0 条 `[m4perf]`**（每帧仅 1 个 static bool） |
| fast 回退开关 | `DQ4_M4_UITRANSLATE_FAST=0` 回 6.3–6.5 ms/次；`DQ4_M4_PAINT_FAST=0` 回双拷贝；组合 = M2+M3 行为 |
| wide | 不测不改；M4 fast path 全部 `!wide` 门控；wide 启动器仍 `truecolor` |
| **4x 零拷贝** | **未启用**（M4 内已回退；`gpu_ds.cs` 与 M2+M3 逐字节相同），默认 4x 与 M2+M3 一致 |

## 4. M3 门禁（M2+M3 行为保留）

| 门禁 | 实测 | 证据 |
|---|---|---|
| **DS4x/8x 读档首帧 Nx（集成口径）** | **13/13 PASS**：stock/cand f0 均为 1024×960 / 2048×1920，后续 6 帧逐字节同；DS1x 7/7 帧全同；GL4x 参照 1024×960 | 与 M2+M3 集成 summary **逐字段相同**（`gate_firstframe_integration_summary.json`） |
| **DS dither 默认 psx** | 默认 dither 标题帧与 M3 冻结证据 **逐字节相同**：DS1x `236DDBDF…`、DS4x `34844E99…`、DS8x `36F9C417…`、soft1x `81E2CD52…`；显式 truecolor A/B `43A8F277…` | `dither_summary.json` + evidence PNG 5 张 |
| CN 5/5 × 4 档 | 见 §3.3（同一 exe 同时覆盖 M3 门禁） | `logs/run_gate_cn.out` |
| **JP 标题** | 5/5 PNG 与 FINAL24 参考**逐字节相同**；`[end] frames=4321 cycles=2439118402` 两侧相同 | `jp_title_summary.json`、`jp_cmp.log` |
| **F5/F9 + 双卡（quickstate 3 renderer）** | **FAILS=0**、两卡 sha 不变；GL exit=0；DS/DS4x exit `0xC0000005`（FINAL21-24 **既有** headless AV，M2+M3 基线相同） | `qsave_summary.json` |

## 5. M2 门禁（M2+M3 行为保留）

| 门禁 | 实测 | 证据 |
|---|---|---|
| headless synth 逐字节基线 | 候选/base 均 `A95FFED6…`；`[end] frames=8502 cycles=4799209305` 相同 | `m2_headless_synth.log` |
| **switch 静音**（SIM_SWITCH 6 s，15 s 窗） | **missing 0.51 s ≤ 1 s**、reopens=1 switches=1、exit=0 | `m2_audio_summary.json` |
| **loss 静音**（SIM_LOSS 6 s） | **missing 0.51 s ≤ 1 s**、WASAPI reopened(loss)、reopens=1 losses=1、exit=0 | 同上 |
| buffer_ms 真生效（ini `buffer_ms=200`） | `[audio] buffer_ms=200 -> ringMs=200ms latencyMs=100ms` | 同上 |
| 无设备启动→晚插回 | watchdog persistent → 设备恢复有声，tap 1,716,524 B、idle=0 ms、exit=0 | 同上 |
| 拔出+插回 | loss reopen 恢复、tap 3,818,924 B、idle=0 ms、exit=0 | 同上 |
| **F5/F9 真窗口按键** | saves=3 loads=2、`[audio] state load -> output ring flushed … fade-in armed`、stateLoads=1、deviceIdle=0 ms、exit=0 | `f5f9_final.json` |
| panel/quickstate | PASS=172 FAIL=0；quickstate FAILS=0 exit=0 | 见 §3.3 |

## 6. 取名 / 标题 / 菜单回归

| 门禁 | 实测 |
|---|---|
| nameflow 矩阵（EN/JP 输入、空名默认男女、预填、mode8 fail-safe） | **PASS=20 FAIL=0** |
| name8（hero 4 字 vs FINAL24 零回归、mode8 8 槽写 16 字节、7 字拒绝） | **PASS=25 FAIL=0** |
| ESC/回标题 62 项（键盘/手柄/双卡/取消阶梯/回标题后再开/无快照降级/boot 回退） | **PASS=62 FAIL=0**（最终帧 == 基线、卡 sha 不变、无写名/建书） |
| 窗口回标题 1x / 4x | **2/2 PASS**（request→loaded title→done→resync→closed、卡不变、无写） |
| f2 菜单 P0 排版（vs 关闭 S2 / vs FINAL-UI） | **5/5 PASS**：battle 100 帧 0 差、item 44 帧 0 差、fullcmd vs FINAL-UI 36 帧 0 差、fullcmd 12px 判别、speed 180 帧 0 差 |

## 7. 空载窗口 fps（真实窗口 60fps 上限，13 s/格，无输入）

| 档 | 帧尺寸 | fps | p95 ms | drops |
|---|---|---:|---:|---:|
| DS 1x | 256×240 | **59.9** | 17.63 | 0 |
| DS 4x | 1024×960 | **59.8** | 17.58 | 1 |
| DS 8x | 2048×1920 | **60.1** | 17.68 | 1 |
| GL 1x | 256×240 | **60.0** | 17.58 | 0 |

（M4 A/B 的 fast 组：1x-GL 60.0–60.3、DS1x 60.0–60.1、4x 59.9–60.0、8x 59.8–60.0，尺寸全部正确。）

- **GL 4x 窗口 AV：既有缺陷，非本候选引入**。`--gpu-hw-res 4` 窗口模式在 **A473 基线 exe 与本候选
  上均 exit `0xC0000005`（-1073741819）**、无 pace/end 行（`gl4x_window_baseline.json`）；
  GL4x headless 参照正常（首帧矩阵 1024×960 PASS）。按指令**不修**，仅标注。
- soft 后端无 scanout 放大（仅 1x）；GL 4x/8x 为 1x 最近邻放大（架构既有）。

## 8. 包（`bin\final\`）

- **133 文件 / 180.7 MB**；骨架 = M2+M3 包（109 文件 / 180.7 MB，其中 data/save/textures/启动器/
  DLL 全部原样保留）；exe 替换为最终候选 `6F1330C0…`；
- **包 vs M2+M3 包逐 sha 核对**：62 个运行时文件中 **61 个逐字节相同，唯一变化 = `dq4pc.exe`**
  （`evidence\package_vs_m2m3.json`）；新增 41 个 docs/evidence/patch 文件；
- `docs\`：本报告、`FINAL_M2M3M4_VERIFICATION.md`、`FINAL_M2M3M4_DEPLOY_ROLLBACK.md`，以及
  M2+M3 历史文档与上游 `UPSTREAM_M2_AUDIO_*` / `UPSTREAM_M3_GFX_OPT_REPORT` /
  `UPSTREAM_M4_PERF_REPORT` / `UPSTREAM_M4_PERF_ROLLBACK`；
- `patch\`：`m2m3m4_vs_m2m3_src.patch`（最终候选 vs M2+M3 树，4 文件全量 diff）、
  `m4_perf_opt_vs_A4739735.patch`（M4 原始补丁）、`apply_patch.py` + M2+M3 历史 patch；
- `evidence\`：M4 A/B 数据（scan/窗口/analyze）、CN 388/367 manifest 对比、文本计数对比、
  M3 首帧/dither/JP/qsave、M2 audio/synth/f5f9、nameflow/name8/title/P0、idle fps、GL4x 既有 AV、
  源码审计、`package_vs_m2m3.json`、`gates_summary.json`、构建日志；
- `rollback\gpu_ds.dll` = 官方 FINAL24/live `EC627534…`（仅回退 DLL 时覆盖即可，fail-open）；
- `SHA256SUMS.txt` 覆盖包内全部 132 个文件（自身除外）并在生成时自校验 PASS；`candidate.json` 机器可读。

## 9. 已知问题 / 限制（如实披露，均非本合并引入）

1. **DS 读档后 f1–f2 仍有 1–2 帧不完整**（f0 已完整且 Nx，f3/f4 起正常）——M3 既有。
2. **GL 4x 窗口 `0xC0000005`**——A473 基线同样崩溃（§7）；GL4x 为最近邻放大而非真 4x。
3. **4x 零拷贝未默认开**：M4 线实测 attach/resize 竞态下条件性不稳定（基线 exe 同条件也崩），
   按 lead 指示回退；后续 DLL 侧加固项（attach 前尺寸连续稳定 N 帧 / OnResize 显式重连 / 长压测）。
4. F9 后音频有 1 次瞬态 click（与 M2 基线相同）；M2 exclusive 1s 自愈与渲染线程优先级未做。
5. **wide/16:9 未测未改**（用户指令暂停）；M4 新路径对 wide 帧不生效。
6. 标题快照 `save\states\title_game_{cn,jp}.bin` 必须随包（本包已含，与上游逐字节同）。
7. 未跑全流程通关长测；门禁范围 = 本任务要求（M4 性能 A/B + M3/M2 + 取名/标题/菜单 + fps）。
8. 窗口性能测量为共享机器（测量期逐轮记录 foreign=0），绝对墙钟尾部可能受外部负载影响；
   主证据用逐帧 work 分布与 `frame%15` 尖峰结构。

## 10. 复跑（本目录）

```powershell
$M='D:\dq4-kit\dq4-port\pcport\build\tmp\final-m2m3m4-merge'
powershell -NoProfile -File "$M\build_cs.ps1" -SelfContained -R2R
# M4 perf
powershell -NoProfile -File "$M\tools_m4\m4_scan_ab.ps1" -Frames 1200 -Repeat 2 -Tag final
powershell -NoProfile -File "$M\tools_m4\m4_final_win_ab.ps1"
# M4 functional / pixel
powershell -NoProfile -File "$M\tools\gate_cn_m3.ps1"
python "$M\tools_m4\m4_cmp_manifest.py" "$M\work\cn\m3_1x_shots\manifest.txt" "$M\work\cn_baseline_m2m3\m3_1x_shots_manifest.txt"
powershell -NoProfile -File "$M\tools_m4\gate_sreg.ps1"
powershell -NoProfile -File "$M\tools_m4\m4_gates_misc.ps1" -Exe "$M\pkg\dq4pc.exe"
# M3
powershell -NoProfile -File "$M\tools\gate_firstframe.ps1" -OutTag '_integration'
powershell -NoProfile -File "$M\tools\gate_dither_final.ps1"
powershell -NoProfile -File "$M\tools\gate_jp_m3.ps1"
powershell -NoProfile -File "$M\tools\gate_qsave_m3.ps1"
# M2
powershell -NoProfile -File "$M\tools\run_matrix_m2.ps1" -Only headless
powershell -NoProfile -File "$M\tools\m2_audio_gates.ps1"
powershell -NoProfile -File "$M\tools\f5f9_m2.ps1" -Tag f5f9_final
# name / title / menu
python -X utf8 "$M\tools\nameflow_merge.py"
python -X utf8 "$M\tools\nameflow8_merge.py"
python -X utf8 "$M\tools\gate_title_final.py"
powershell -NoProfile -File "$M\tools\verify_p0.ps1"; python -X utf8 "$M\tools\compare_p0.py"
powershell -NoProfile -File "$M\tools\gate_win_final.ps1"
# fps / GL4x / package
powershell -NoProfile -File "$M\tools\fps_probe_final.ps1"
powershell -NoProfile -File "$M\tools\gl4x_probe.ps1" -Tag gl4x_final
powershell -NoProfile -File "$M\work\build_package_final.ps1"
```

## 11. 证据索引（构建根 = `build\tmp\final-m2m3m4-merge\`；包内另存 `evidence/`）

| 路径 | 内容 |
|---|---|
| `work\mergeaudit\source_diff_audit.json` | 最终树 vs M2+M3 / M4 / A473 逐文件 sha 审计 |
| `work\mergeaudit\program_final_vs_*.diff` | program.cs 3-way 证据 |
| `work\scan_ab\summary_final.json`、`logs\m4_scan_ab_final.log` | M4 扫描器 fast/legacy 等价 + 开销 |
| `work\perf\ab_summary.json`、`logs\win_ab_analyze.log`、`work\perf\ft_*.csv` | M4 窗口逐帧 A/B |
| `work\sreg_summary.json`、`logs\run_gate_sreg.out` | 菜单/场景 367 帧 0 差 |
| `logs\cn_manifest_cmp.log`、`logs\cn_textstats_cmp.log` | CN 388 PNG / 120 文本计数 |
| `work\cn_tiers_summary.json`、`logs\run_gate_cn.out` | CN 4 档 5/5 |
| `work\gate_firstframe_integration\summary.json` | M3 首帧 13/13 |
| `work\dither\summary.json` + evidence PNG | M3 dither psx 5/5 |
| `work\jp\summary.json`、`logs\jp_cmp.log` | JP 标题 5/5 |
| `work\qsave_summary.json` | F5/F9 双卡 FAILS=0 |
| `work\m2_audio_summary.json`、`logs\f5f9_final.json` | M2 音频 / F5F9 |
| `work\headless\`、`logs\run_m2_headless.out` | synth sha / panel / quickstate |
| `work\nameflow*`、`work\gate_title\`、`work\gate_win\`、`work\p0_*` | 取名/标题/菜单 |
| `work\win_fps\summary.json`、`work\gl4x\summary.json` | 空载 fps / GL4x 既有 AV |
| `work\source_diff_audit.json`（包内 evidence） | 包与 M2+M3 包逐 sha 相同清单 |
| `logs\build_sc_console.log`、`logs\build_sc2_console.log` | 两次构建（同 sha） |
