# 最终候选（M2+M3+M4）—— 逐项验证与证据索引

候选（`bin\final\`）：
- exe `dq4pc.exe` sha256 `6F1330C036899841B5CAF6063061B038D22AC94A49D8F0E2D5D537F2A5059950`，**166,008,934 B**
- `gpu_ds.dll` sha256 `BEF45B16EC0E5309A345BE1A9586A64206DB26EA5E3A8420DC885F35CDBD8D80`，2,268,672 B（M3，未改）
- `spu_ds.dll` sha256 `EF7DBC310F2982A64CC94C5E47694D5E24EA6E69BAED55B74A59B624329F1767`，1,217,536 B（未改）
- `rollback\gpu_ds.dll` sha256 `EC62753439237D2B82E121D0AD7CE781E033B7726BA943D85816B6AB5D75F4B3`（FINAL24/live 官方）

本候选构建根：`build\tmp\final-m2m3m4-merge\`（唯一写入范围）；全部测试使用本目录私有卡/状态/TEMP，
**未碰 live D / 镜像 / BIOS / 用户存档 / 译文 / 字库 / 侧车 / 其它 agent 目录**。

## 1. 源码/合并一致性

| 检查 | 结果 | 证据 |
|---|---|---|
| M4 patch 在 M2+M3 树上 `--check` + apply | **4 文件 0 冲突** | `logs\merge_apply.log` |
| patch 重放树 == 最终 `src\`（全树） | **REPLAY PASS** | 同上 |
| 最终 src vs M2+M3 src | missing=0 / differ=**3** / 新增=**1**（m4perf.cs）→ 恰为 M4 四文件 | `work\mergeaudit\source_diff_audit.json` |
| 最终 vs M4 树 | differ=6 = M2 音频 4 + M3 program.cs + M3 gpu.cs（**2 行注释，无代码**） | 同上 |
| 最终 vs A473 树 | differ=8 + 新增 m4perf.cs（M2 4 + M3 2 + M4 4） | 同上 |
| program.cs 3-way：M3 dither 默认 / shot drain 保留 + M4 埋点 1 行 | **两侧改动都在** | `work\mergeaudit\program_final_vs_m2m3.diff` / `program_final_vs_m4.diff` |
| `win.cs` / `uitranslate.cs` / `m4perf.cs` vs M4 树 | **sha256 逐字节相同** | 同上 |
| M4 4x 零拷贝 | **未带入**（`gpu_ds.cs` 与 M2+M3 逐字节相同） | 同上 |
| nameflow/title/menu/字体/字库/存档源文件 | 与 M2+M3 逐字节相同（不在差异清单） | 同上 |

## 2. 构建

- `build_cs.ps1 -SelfContained -R2R`（dotnet 8.0.428 便携，`Dq4Pc.M2M3M4.csproj`）：
  `[m2m3m4] OK 6F1330C0… 166008934 B`，无 warning / error 输出（`logs\build_sc_console.log`）。
- **可复现**：第二次独立构建（`bin\sc2`）sha256 相同 `6F1330C0…`（`logs\build_sc2_console.log`）。
- 体积相对 M2+M3 exe +16,384 B（新增 m4perf.cs + 3 文件 R2R 代码），合理。

## 3. M4 门禁

| 项 | 判据 | 实测 | 结果 |
|---|---|---|---|
| 扫描器 fast vs legacy 等价 | 同场景 PNG/patch 写地址一致 | 21/21 PNG sha 列表相同、patch 行 sha 相同、patches=10 scans=80 相同 | PASS |
| 扫描开销 | 单次扫描大幅下降 | 6.33–6.54 ms → **0.60–0.93 ms**（~7–10x）；1200 帧墙钟 −0.58 s | PASS |
| **窗口 A/B：15 帧周期尖峰** | legacy 尖峰集中 frame%15==14，fast 无 | legacy >20ms 帧 19–22 个其中 18–21 在 14 槽；fast 0–1 且不在 14 槽 | PASS |
| **窗口 A/B：work p99 改善** | fast 显著低于 legacy | Δwork p99 **−13.11 / −15.54 / −16.85 / −14.55 ms**（1x/1x_gl/4x/8x） | PASS |
| CN 5/5 ×4 档 | 5 场景 PASS | 4 档全 PASS，cn_glyphs=1860 | PASS |
| **CN 388 PNG 同基线** | 97×4 sha256 相同 | **388/388 逐字节相同**（vs M2+M3 基线 manifest） | PASS |
| CN 文本/字体计数 | 计数器相同（fast 字段除外） | 120 项检查 0 差异 | PASS |
| 菜单/场景渲染 367 帧 | 0 差 | 33/65/73/161/35 = **367/367 0 差**（vs FINAL-UI） | PASS |
| panel / name shot / FMV | PASS=172 / 177 / 120 帧 | 全 PASS | PASS |
| FT dump 默认关 | 无 `DQ4_M4_FT_DUMP` 时无开销 | 日志 0 条 `[m4perf]` | PASS |
| 回退开关 | 两个 env 都回到旧行为 | `DQ4_M4_UITRANSLATE_FAST=0` / `DQ4_M4_PAINT_FAST=0` 实测生效 | PASS |

## 4. M3 门禁

| 项 | 实测 | 结果 |
|---|---|---|
| DS4x/8x 首帧 Nx（集成） | **13/13 PASS**（与 M2+M3 集成 summary 逐字段同；DS1x 7/7 帧同、GL4x 参照 1024×960） | PASS |
| dither 默认 psx | DS1x `236DDBDF…`、DS4x `34844E99…`、DS8x `36F9C417…`、soft `81E2CD52…` 与 M3 证据逐字节同；truecolor A/B `43A8F277…` | PASS（5/5） |
| CN 5/5 ×4 档 | 见 §3 | PASS |
| JP 标题 | 5/5 PNG 与 FINAL24 逐字节同；`frames=4321 cycles=2439118402` 同 | PASS |
| F5/F9 + 双卡 | FAILS=0，两卡 sha 不变；GL exit 0；DS/DS4x exit 0xC0000005（FINAL21-24 既有） | PASS |

## 5. M2 门禁

| 项 | 实测 | 结果 |
|---|---|---|
| headless synth | cand/base 均 `A95FFED6…`；`[end] frames=8502 cycles=4799209305` 同 | PASS |
| switch 静音 | **0.51 s ≤ 1 s**、reopens=1、exit=0 | PASS |
| loss 静音 | **0.51 s ≤ 1 s**、WASAPI reopened、reopens=1、exit=0 | PASS |
| buffer_ms | `buffer_ms=200 -> ringMs=200ms latencyMs=100ms` | PASS |
| 无设备启动/插回 | watchdog 持久 + 恢复有声（tap 1,716,524 / 3,818,924 B，idle=0） | PASS |
| F5/F9 真窗口 | saves=3 loads=2、audio state-load flush、stateLoads=1、deviceIdle=0、exit=0 | PASS |
| quickstate/双卡 | FAILS=0、卡 sha 不变（GL exit 0） | PASS |

## 6. 取名 / 标题 / 菜单

| 项 | 实测 | 结果 |
|---|---|---|
| nameflow | PASS=20 FAIL=0 | PASS |
| name8 | PASS=25 FAIL=0（hero vs FINAL24 零回归、mode8 16 字节、7 字拒绝） | PASS |
| ESC/回标题 62 项 | PASS=62 FAIL=0 | PASS |
| 窗口回标题 1x/4x | 2/2 PASS | PASS |
| f2 菜单 P0 | 5/5 PASS（0 差） | PASS |

## 7. 空载 fps 与 GL4x

| 档 | 尺寸 | fps | p95 | drops | 结果 |
|---|---|---:|---:|---:|---|
| DS 1x | 256×240 | 59.9 | 17.63 | 0 | PASS |
| DS 4x | 1024×960 | 59.8 | 17.58 | 1 | PASS |
| DS 8x | 2048×1920 | 60.1 | 17.68 | 1 | PASS |
| GL 1x | 256×240 | 60.0 | 17.58 | 0 | PASS |
| GL 4x 窗口 | — | n/a | — | — | **既有 AV**：A473 基线与本候选同 0xC0000005；按指令不修，仅标注 |

## 8. 包完整性

- 包 133 文件 / 180.7 MB；包内 `dq4pc.exe` = 候选 sha；**62 个运行时文件中 61 个与 M2+M3 包逐字节相同，
  唯一变化 = dq4pc.exe**；data/save/textures/启动器/DLL 全部逐 sha 相同
  （`evidence\package_vs_m2m3.json`）。
- 13 个非 wide 启动器 `--gpu-ds-dither psx`；wide 启动器保持 `truecolor`（未改未测）。
- `SHA256SUMS.txt` 覆盖包内 132 个文件（自身除外），生成时逐文件自校验 **PASS**；
  `candidate.json` 为机器可读候选信息。

## 9. 证据索引（构建根 = `build\tmp\final-m2m3m4-merge\`，包内 `evidence\` 同步存一份）

| 路径 | 内容 |
|---|---|
| `logs\merge_apply.log` | patch check/apply/重放 PASS |
| `work\mergeaudit\source_diff_audit.json` | 逐文件 sha 审计（vs M2+M3 / M4 / A473） |
| `work\mergeaudit\program_final_vs_*.diff` | 3-way program.cs 证据 |
| `work\scan_ab\summary_final.json`、`logs\m4_scan_ab_final.log` | M4 扫描 A/B |
| `work\perf\ab_summary.json`、`logs\win_ab_analyze.log` | M4 窗口 A/B（稳态 p95/p99、frame%15 尖峰） |
| `work\sreg_summary.json`、`logs\run_gate_sreg.out` | 367 帧 0 差 |
| `logs\cn_manifest_cmp.log`、`logs\cn_textstats_cmp.log` | 388 PNG / 120 计数 |
| `work\gate_firstframe_integration\summary.json` | 首帧 13/13 |
| `work\dither\summary.json` | dither 5/5 |
| `work\jp\summary.json`、`logs\jp_cmp.log` | JP 标题 |
| `work\qsave_summary.json` | F5/F9 双卡 |
| `work\m2_audio_summary.json`、`logs\f5f9_final.json` | M2 音频/F5F9 |
| `logs\run_m2_headless.out` | synth/panel/quickstate |
| `work\nameflow*`、`work\gate_title\`、`work\gate_win\`、`work\p0_*` | 取名/标题/菜单 |
| `work\win_fps\summary.json`、`work\gl4x\summary.json` | fps / GL4x 既有 AV |
| `logs\build_sc_console.log`、`logs\build_sc2_console.log` | 两次构建同 sha |
