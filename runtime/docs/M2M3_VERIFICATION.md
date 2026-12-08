# M2+M3 统一候选 —— 逐项验证与证据索引

候选（`bin\final\`）：
- exe `dq4pc.exe` sha256 `1F8B1A1FDECD673515C5A33D70BAE6DB326849A3FC4FE08F5DCB1B3A4FD0C5A4`，165,992,550 B
- `gpu_ds.dll` sha256 `BEF45B16EC0E5309A345BE1A9586A64206DB26EA5E3A8420DC885F35CDBD8D80`，2,268,672 B
- `spu_ds.dll` sha256 `EF7DBC310F2982A64CC94C5E47694D5E24EA6E69BAED55B74A59B624329F1767`（未改）
- `rollback\gpu_ds.dll` sha256 `EC62753439237D2B82E121D0AD7CE781E033B7726BA943D85816B6AB5D75F4B3`（FINAL24 官方）

本候选构建根：`build\tmp\m2m3-merge\`（写入范围）；测试全部使用本目录私有卡/状态/TEMP，未碰 live D。

## 1. 源码一致性（逐 sha256，`work\source_diff_audit.json` 口径）

| 文件 | 本候选 src | M3 树 | M2 post |
|---|---|---|---|
| audio.cs | 17001CB0C412… | B6923C15C6D4（=final-ui） | **一致** |
| audio_wasapi.cs | F217E2086B3E… | EE8F9B6AF7BC（=final-ui） | **一致** |
| settings.cs | 5A357EC19A45… | E32412950CD9（=final-ui） | **一致** |
| spu.cs | D9E3780E3487… | D8088E2F6EAD（=final-ui） | **一致** |
| nameinput.cs | FEE6181737D5… | 相同 | 未改 |
| nametitlereturn.cs | E9A8B95DB5C0… | 相同 | 未改 |
| f2menu12.cs | 61BC746E25F3… | 相同（menu-layout-fix） | 未改 |
| program.cs | 744F57059E9B… | 相同（M3 dither 默认 / shot drain） | 未改 |
| gpu.cs / gpu_ds.cs / win.cs | 2417FCB4… / 4324E509… / 69562097… | 相同 | 未改 |

- 全树：`src\` 60 文件 vs `work\m3_src_ref\` 60 文件，missing=0，**differ=4（恰为 M2 四文件）**。
- Patch 重放：`work\patch_replay\` 4/4 文件 == `src\`（REPLAY PASS）。

## 2. 构建

`build_cs.ps1 -SelfContained -R2R`（dotnet 8.0.428 便携版，`Dq4Pc.M2M3.csproj`）：
`[m2m3] OK 1F8B1A1F… 165992550 B`，publish 日志 0 warning / 0 error（`logs\publish_sc.log`）。

## 3. M2 音频门禁（本候选 exe，窗口/headless）

| 项 | 判据 | 实测 | 结果 |
|---|---|---|---|
| headless synth | 与 final-ui 基线 sha 逐字节同 | cand/base 均 `A95FFED6…`，`[end] frames=8502 cycles=4799209305` 同 | PASS |
| switch 静音 | missing = session − submitted/44100 ≤ 1.0s | **0.48s**（15.4−14.92），switches=1 reopens=1 | PASS |
| loss 静音 | ≤ 1.0s | **0.52s**（15.4−14.88），losses=1 reopens=1 | PASS |
| buffer_ms | ini buffer_ms=200 生效 | `ringMs=200ms latencyMs=100ms` | PASS |
| 无设备恢复 | watchdog 持久 + 设备恢复后有声 | `persistent watchdog retry enabled` → `device reopened after loss/absence`，tap 1.77MB，idle=0ms | PASS |
| 拔插恢复 | 恢复、不崩 | WASAPI reopened(loss)，tap 3.82MB，idle=0ms exit=0 | PASS |
| F5/F9 读档 flush | flush 日志 + 读取后继续 | saves=3 loads=2，`state load -> output ring flushed (dropped 0f); device fade-in armed`，stateLoads=1 idle=0ms exit=0 | PASS |
| quickstate/双卡 | FAILS=0、卡 sha 不变 | GL 0；DS/DS4x exit 0xC0000005（FINAL21-24 既有 headless AV）；FAILS=0 双卡不变 | PASS |

## 4. M3 画面门禁

| 项 | 判据 | 实测 | 结果 |
|---|---|---|---|
| 首帧矩阵（证据口径） | cand f0=Nx；decimate(cand f0)==stock f0 maxd 0；后续帧逐字节同 | 13/13 PASS（church/menu/battle/title × DS4x/8x + DS1x 4/4 + GL4x 参照） | PASS |
| 首帧矩阵（集成口径） | 同上，候选 exe `--shot` drain | 13/13 PASS | PASS |
| dither 默认 psx | 默认帧 == M3 证据图 | DS1x `236DDBDF…`、DS4x `34844E99…`、DS8x `36F9C417…`、soft `81E2CD52…` 全同；truecolor A/B `43A8F277…` 同旧证据 | PASS |
| CN 5/5 ×4 档 | 5 场景 PASS、无 halt/未实现 | DS1x/4x/8x/soft 均 RESULT: PASS（5/5），cn_glyphs=1860；97/97 尺寸正确 | PASS |
| JP 标题 | 与 FINAL24 逐字节同 | 5/5 same，`[end] frames=4321 cycles=2439118402` | PASS |
| F5/F9 双卡 | FAILS=0、卡不变 | FAILS=0，卡不变；DS 退出码为既有基线 | PASS |

## 5. 取名 / 标题 / 菜单

| 项 | 实测 | 结果 |
|---|---|---|
| nameflow（20 检查） | PASS=20 FAIL=0（typed EN/JP、空名默认男女、预填男女、mode8 fail-safe） | PASS |
| name8（25 检查） | PASS=25 FAIL=0（hero vs FINAL24 零回归、mode8 8 槽 write bytes=16、7 字拒绝） | PASS |
| ESC/回标题（62 检查） | PASS=62 FAIL=0（ESC/手柄取消同进程回标题、双卡、取消阶梯、回标题后 Down+Circle 再开、无快照降级、boot 回退；最终帧==基线、卡不变、无写名/建书） | PASS |
| 窗口回标题 1x/4x | 2/2 PASS（request→loaded title→done→window resync→closed；卡不变、无写） | PASS |
| f2 P0 0 差 | 5/5 checks PASS：battle 100f=0差、item 44f=0差、fullcmd vs FINAL-UI 36f=0差、fullcmd 12px 判别、speed 180f=0差 | PASS |
| panel selftest | PASS=172 FAIL=0 | PASS |

## 6. 空载窗口 fps（60fps 上限，13s；等静默后逐格）

| 档 | 尺寸 | fps | p95 | drops | 结果 |
|---|---|---:|---:|---:|---|
| DS 1x | 256×240 | 59.9 | 18.06 | 4 | PASS |
| DS 4x | 1024×960 | 60.2 | 18.10 | 2 | PASS |
| DS 8x | 2048×1920 | 60.0 | 17.87 | 2 | PASS |
| GL 1x | 256×240 | 60.0 | 17.67 | 3 | PASS |
| GL 2x | 512×480 | 60.0 | 17.62 | — | PASS（补充） |
| soft 1x | 256×240 | 60.1 | 17.64 | 2 | PASS |
| GL 4x 窗口 | — | n/a | — | — | 既有崩溃：基线 A473 与候选同 0xC0000005（`work\gl4x\summary.json`）；headless GL4x 正常 |

soft 无放大（仅 1x）；GL 4x 为 1x 最近邻放大（架构），且窗口 4x 路径基线即崩。

## 7. 证据索引（候选构建根 = `build\tmp\m2m3-merge\`）

| 路径 | 内容 |
|---|---|
| `work\source_diff_audit.json` | 逐文件 sha256 差异审计 |
| `work\patch_replay\` | patch 重放 4 文件 |
| `logs\publish_sc.log` | 构建日志 |
| `work\headless\`、`logs\quickstate_test.log`、`logs\panel_selftest.log` | M2 headless/quickstate/panel |
| `runs\m2c_*\`、`work\m2_audio_summary.json` | M2 switch/loss/buffer/nodev 原始运行 + 解析 |
| `work\f5f9_m2m3b\`、`logs\f5f9_m2m3b.json` | 真窗口 F5/F9 |
| `work\gate_firstframe_evidence\`、`work\gate_firstframe_integration\` | M3 首帧矩阵（含逐 run 截图） |
| `work\dither\` | dither 默认/A-B 帧 |
| `work\cn\`、`logs\cn_m3_*.log`、`work\cn_tiers_summary.json` | CN 4 档 |
| `work\jp\`、`logs\jp_cmp.log` | JP 标题 |
| `work\qs_*\`、`work\qsave_summary.json` | F5/F9 quickstate |
| `work\nameflow\`、`work\nameflow8\`、`work\gate_title\`、`work\gate_win\` | 取名/标题/窗口回标题 |
| `work\p0_*`、`work\p0_verify.json` | f2 菜单 P0 |
| `work\win_fps\summary.json`、`work\gl4x\summary.json` | 空载 fps / GL4x 基线 A-B |
| 包 `evidence\` | 上述关键 summary + dither 证据图 5 张 |
