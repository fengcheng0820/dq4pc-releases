# REPORT · M2(声音) + M3(画面) 统一候选合并（m2m3-merge）

- 角色：`m2m3-merge`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`build\tmp\m2m3-merge\`。未改 live `D:\DQ4_PC_CN` / `pcport\src` / `pcport\build\dq4pc.exe` / 镜像 /
  BIOS / 用户存档 / 译文 / 字库 / 侧车 / 其它 agent 目录。
- 日期：2026-12-07 20:0x–20:3x（Asia/Shanghai）
- 判定：**候选就绪**（合并可重放、构建可复现、M2/M3/取名/标题/菜单门禁全绿；空载 fps 见 §6）。

---

## 0. 一句话结论

在 **M3 画面候选树**（FINAL-NAME-MENU A473 源码 + M3 `program.cs`；gpu_ds.dll = `BEF45B16…`）上，
应用 **M2 音频 patch**（4 文件：`audio.cs`/`audio_wasapi.cs`/`settings.cs`/`spu.cs`，对 M3 树逐 hunk 干净），
构建统一候选：

- **exe**：sha256 `1F8B1A1FDECD673515C5A33D70BAE6DB326849A3FC4FE08F5DCB1B3A4FD0C5A4`，165,992,550 B
  （SC/R2R .NET 8 单文件，0 warning / 0 error）
- **gpu_ds.dll**：sha256 `BEF45B16EC0E5309A345BE1A9586A64206DB26EA5E3A8420DC885F35CDBD8D80`，2,268,672 B（M3 候选原样）
- **13 个非 wide 启动器**：`--gpu-ds-dither truecolor` → `psx`（与 M3 候选一致）
- **包**：`bin\final\`（109 文件 / 180.7 MB：exe+DLL+13 启动器+data 骨架+save 标题快照+docs/patch/evidence/SHA/回退）

源码差异收敛为 **恰恰 4 个文件**（全树 60 文件逐 sha256 核对），`nameinput.cs`/`nametitlereturn.cs`/`f2menu12.cs`/
`program.cs`/`gpu.cs`/`gpu_ds.cs`/`win.cs` 等 M3/nameflow/title/菜单文件**逐字节未动**。

---

## 1. 输入 / 基座

| 层 | 来源 | sha256 / 大小 | 说明 |
|---|---|---|---|
| M3 源码树 | `build\tmp\m3-gfx-opt\src`（60 文件） | — | = FINAL-NAME-MENU A473 树 + M3 `program.cs` 两处（dither 默认 / `--shot` drain） |
| M3 gpu_ds.dll | `build\tmp\m3-gfx-opt\bin\final\gpu_ds.dll` | `BEF45B16…` / 2,268,672 B | legacy 首帧 Nx 修复（+1 C++ hunk vs FINAL24 `EC627534…`） |
| M2 patch | `build\tmp\audio-m2-fix\patch\audio_m2_vs_final-ui-merge.patch` | 50,929 B / 43 hunk / 4 文件 | 相对 final-ui 709 树；4 文件在 M3 树中与 final-ui 逐字节相同 |
| M2 基线 exe（音频 A/B 用） | `build\tmp\final-ui-merge\bin\final-ui\dq4pc.exe` | `709EF3AE…` | headless synth 基线 sha `A95FFED6…` 来源 |
| FINAL24 基线 exe（name8/JP 对照） | `build\tmp\final24merge\bin\final24\dq4pc.exe` | `085D4B5F…` | name8 hero 回归 / JP 标题对照 |
| A473 基线 exe（P0/首帧证据/GL4x 对照） | `build\tmp\m3-gfx-opt\bin\ref\dq4pc_ref_A4739735.exe` | `A4739735…` | 只读引用 |

## 2. 合并操作与可重放

1. `src\` = `m3-gfx-opt\src` 完整副本（60 文件）；`work\m3_src_ref\` 为原始副本，供逐文件 sha 审计与 patch 重放。
2. 用 M2 自带 BOM-aware `apply_patch.py` 在 `src\` 就地应用 patch：输出 `applied audio.cs / audio_wasapi.cs /
   settings.cs / spu.cs`，**0 冲突 / 0 上下文失配**。
3. 逐文件核对（`work\source_diff_audit.json` 口径）：
   - `src\` vs `m3_src_ref\`：60/60 文件存在，**differ = 恰好 4**（audio.cs、audio_wasapi.cs、settings.cs、spu.cs）；
   - 这 4 个文件 sha256 与 `audio-m2-fix\src` 的 M2 最终版本**逐字节相同**：
     `audio.cs 17001CB0…` / `audio_wasapi.cs F217E208…` / `settings.cs 5A357EC1…` / `spu.cs D9E3780E…`；
   - M3/nameflow/title/菜单关键文件与 M3 树逐字节相同（`nameinput.cs FEE61817…`、`nametitlereturn.cs E9A8B95D…`、
     `f2menu12.cs 61BC746E…`、`program.cs 744F5705…`、`gpu.cs 2417FCB4…`、`gpu_ds.cs 4324E509…`、`win.cs 69562097…`）。
4. patch 重放自校验：在 `work\m3_src_ref` 上重放 `bin\final\patch\m2m3_vs_m3_gfx_opt_src.patch` →
   4/4 文件 sha256 与 `src\` 逐字节一致（`work\patch_replay\`，REPLAY PASS）。
5. 构建：`build_cs.ps1 -SelfContained -R2R`（便携 dotnet 8.0.428，`Dq4Pc.M2M3.csproj`，AssemblyName/RootNamespace
   与 M3 相同，仅 `src\` 内容 +4 文件差异）→ **`1F8B1A1F…` / 165,992,550 B，0 warning / 0 error**。
6. 包内 exe 仅改名（`dq4pc_merged.exe` → `dq4pc.exe`，sha 不变）；gpu_ds.dll / spu_ds.dll 直接取 M3/既有二进制。

## 3. 包（`bin\final\`）

- 骨架 = FINAL-NAME-MENU 包（84 文件：data/fontdb+cntext+nameinput 侧车、save 双卡 + `title_game_{cn,jp}.bin` 标题快照、
  textures 骨架、build/tmp/nameint 卡）；**替换** exe、gpu_ds.dll；**改** 13 个非 wide 启动器 dither→psx；
- 新增 `docs\`：本报告、`M2M3_VERIFICATION.md`、`M2M3_DEPLOY_ROLLBACK.md`、上游 `UPSTREAM_M2_AUDIO_REPORT.md` /
  `UPSTREAM_M2_AUDIO_ROLLBACK.md` / `UPSTREAM_M3_GFX_OPT_REPORT.md` / `UPSTREAM_M3_GFX_DEPLOY_ROLLBACK.md`、
  `README_FINAL_NAME_MENU.txt`（历史 README）；
- 新增 `patch\`：`m2m3_vs_final_name_menu_a473.patch`（vs 部署基线 A473 的 5 文件全量 diff）、
  `m2m3_vs_m3_gfx_opt_src.patch`（本次 M2 增量 4 文件）、M2 原始 patch、M3 两份 patch、`apply_patch.py`；
- 新增 `evidence\`：dither 1x/4x/8x/soft 证据图 5 张、首帧矩阵 summary 2 份、M2 音频/quickstate/fps/GL4x/CN/P0 summary、
  `source_diff_audit.json`、`gates_summary.json`、`logs\`（CN/JP/首帧/panel/quickstate/f5f9/构建）；
- 新增 `rollback\gpu_ds.dll`（官方 FINAL24 `EC627534…`）+ `rollback\README.txt`；
- `SHA256SUMS.txt` 覆盖包内全部文件（108 条）并自校验 PASS；`README.txt` 为 M2+M3 统一候选新头；`candidate.json` 机器可读。
- 包内**不含**：镜像/BIOS/用户存档/译文/字库源数据（data 侧车为既有只读副本，未改）。

## 4. 门禁结果（全部在 `build\tmp\m2m3-merge` 执行，日志/证据在 `work\`、`logs\`、包 `evidence\`）

### 4.1 M2 音频键门禁（真实窗口 + headless，私有卡）

| 项 | 结果 | 证据 |
|---|---|---|
| headless synth 逐字节基线 | ✅ 候选/基线 `sha=A95FFED6…`（300 帧 town1 soft CN `--wav`），`[end] frames=8502 cycles=4799209305` 相同 | `work\headless\`、`logs\` |
| switch 静音（SIM_SWITCH 6s，15s 窗） | ✅ **missing 0.48s**（session 15.4s − submitted 14.92s ≤1s）、reopens=1 switches=1、exit=0 | `work\m2_audio_summary.json`、`runs\m2c_switch15` |
| loss 静音（SIM_LOSS 6s） | ✅ **missing 0.52s**、WASAPI reopened(loss) attempt=1、reopens=1 losses=1、exit=0 | `work\m2_audio_summary.json`、`runs\m2c_loss15` |
| buffer_ms 真生效（ini `buffer_ms=200`） | ✅ `[audio] buffer_ms=200 -> ringMs=200ms latencyMs=100ms` | `runs\m2c_bms200_10` |
| 无设备启动→晚插回 | ✅ 启动即无设备（SIM_NODEV 6s）→ `persistent watchdog retry enabled` → 设备恢复 → tap 1.77 MB、idle=0ms、exit=0 | `runs\m2c_nodev_start15` |
| 拔出+插回（FROM/MS/LOSS 各 6s） | ✅ 恢复（WASAPI reopened(loss)）、tap 3.82 MB、idle=0ms、exit=0 | `runs\m2c_nodev_pull20` |
| F5/F9 读档管线 flush + 淡入（真窗口真按键） | ✅ saves=3 loads=2、`[audio] state load -> output ring flushed (dropped 0f); device fade-in armed`、stateLoads=1、deviceIdle=0ms、exit=0 | `logs\f5f9_m2m3b.json`、`work\f5f9_m2m3b\run.log` |
| `--quickstate-test 3` | ✅ FAILS=0（3 renderer；DS/DS4x 退出码 0xC0000005 为 FINAL21-24 既有 headless AV，测试本身 FAILS=0） | `logs\quickstate_test.log`、`work\qsave_summary.json` |
| `--panel-selftest` | ✅ PASS=172 FAIL=0 | `logs\panel_selftest.log` |

### 4.2 M3 画面键门禁

| 项 | 结果 | 证据 |
|---|---|---|
| **DS4x/8x 读档首帧 Nx**（证据口径：A473 ref exe 无 `--shot` drain + stock `EC627534` vs cand `BEF45B16`） | ✅ **13/13 PASS**：church/menu/battle/title × DS4x/8x：stock f0=256×240，cand f0=1024×960 / 2048×1920，**decimate(cand f0)==stock f0 逐像素 maxd 0**，其后 6 帧逐字节同；DS1x 4/4 全帧同；GL4x 参照 1024×960 | `work\gate_firstframe_evidence\summary.json`、`logs\gate_firstframe_evidence.log` |
| 同一矩阵集成口径（候选 exe `--shot` drain） | ✅ **13/13 PASS** | `work\gate_firstframe_integration\summary.json` |
| **DS dither 默认 psx** | ✅ 默认（不传 `--gpu-ds-dither`）标题帧与 M3 证据图**逐字节相同**：DS1x `236DDBDF…`、DS4x `34844E99…`、DS8x `36F9C417…`、soft1x `81E2CD52…`；显式 `--gpu-ds-dither truecolor` 与旧 truecolor 证据图逐字节同（`43A8F277…`，A/B 可判别）；ROI 指标：psx uniq=207/grad≈3.99 vs truecolor 152/0.34 | 包 `evidence\dither_title_*.png`、`work\dither\` |
| **CN 5/5 × 4 档**（DS1x / DS4x / DS8x / soft1x，出货默认 dither） | ✅ 4 档全部 **5/5 PASS**（prologue/church/menu/churchsave/battle），cn_glyphs=1860；截屏尺寸 97/97 每档正确：256×240 / 1024×960 / 2048×1920 / 256×240 | `logs\cn_m3_*.log`、`work\cn\`、`work\cn_tiers_summary.json` |
| **JP 标题**（FINAL24 官方 exe vs 候选，GL） | ✅ 5/5 PNG **逐字节相同**；`[end] frames=4321 cycles=2439118402` 一致 | `logs\jp_cmp.log`、`work\jp\` |
| **F5/F9 + 双卡**（`--quickstate-test 3`，GL/DS1x/DS4x） | ✅ FAILS=0、两卡 sha 不变、GL exit=0；DS exit=0xC0000005（FINAL21-24 既有基线） | `work\qsave_summary.json` |

### 4.3 取名 / 标题 / 菜单回归

| 项 | 结果 | 证据 |
|---|---|---|
| nameflow 矩阵（EN/JP 输入、空名默认男女、预填、mode8 fail-safe） | ✅ **20/20 PASS** | `work\nameflow\` 逐例 stdout |
| name8（hero 4 字 vs FINAL24 零回归 + mode8 8 槽 16 字节写 + 7 字拒绝） | ✅ **25/25 PASS** | `work\nameflow8\` |
| ESC / 同进程回标题（ESC、手柄取消空名、双卡、取消阶梯、回标题后再开取名、无快照降级、boot 回退） | ✅ **62/62 PASS**（T1 最终帧 == 基线、卡不变、无写名/建书；T2 回标题后 Down+Circle 再开覆盖层） | `work\gate_title\` |
| 窗口回标题 1x / 4x（真实窗口 ESC → 同进程载入标题 → window resync → 关闭） | ✅ **2/2 PASS**（卡不变、无写、无 FAIL） | `work\gate_win\summary.json` |
| f2 菜单 P0 排版（`DQ4_F2MENU12` 默认 vs `=0`，及 vs FINAL-UI 默认） | ✅ 5/5 PASS：早期战斗 100 帧 0 差、道具+说明 44 帧 0 差、速度提示 180 帧 0 差、完整 6 指令窗 vs FINAL-UI 36 帧 0 差、6 指令窗确为 12px | `work\p0_verify.json` |
| `--panel-selftest` | ✅ PASS=172 FAIL=0 | `logs\panel_selftest.log` |

## 5. 首帧/尺寸关键证据（节选）

- 首帧：`work\gate_firstframe_evidence\runs\ff_*_stock|_cand\shots\`（stock f0 256×240；cand f0 Nx；`ffcheck.py` 逐帧报告在日志）。
- CN 截屏尺寸分布：`m3_1x` 97×256×240、`m3_4x` 97×1024×960、`m3_8x` 97×2048×1920、`m3_1x_soft` 97×256×240
  （即 legacy 读档首帧 1x 已在出货路径消失）。
- dither 证据：包 `evidence\dither_title_ds1x_psx_cand.png` 等 5 张与 M3 证据（`m3-gfx-opt\bin\final\evidence\`）
  逐字节相同（sha 见 §4.2）。

## 6. 空载窗口 fps（真实窗口 60fps 上限，13s/格，逐格等静默后测）

| 后端/档 | 帧尺寸 | fps | p95 ms | drops |
|---|---|---:|---:|---:|
| DS 1x | 256×240 | 59.9 | 18.06 | 4 |
| DS 4x | 1024×960 | **60.2** | 18.10 | 2 |
| DS 8x | 2048×1920 | **60.0** | 17.87 | 2 |
| GL 1x | 256×240 | 60.0 | 17.67 | 3 |
| GL 2x（补充，`--gpu-hw-res 2`） | 512×480 | 60.0 | 17.62 | — |
| soft 1x | 256×240 | 60.1 | 17.64 | 2 |
| GL 4x 窗口（`--gpu-hw-res 4`） | — | **n/a：既有崩溃** | — | — |

- **GL 4x 窗口说明（如实披露）**：`--gpu-hw-res 4` 窗口模式在**基线 A473 exe 与本候选上都 0xC0000005**
  （`work\gl4x\summary.json`：base_a473 exit=-1073741819、cand_m2m3 exit=-1073741819；`--scale-filter nearest|linear` 及 2x 对照：
  2x 正常 60.2/60.0）。→ **既有缺陷、非本候选引入**；GL 4x 在 headless 路径正常（首帧矩阵 GL4x 参照 1024×960 PASS）。
  M3 设计上 GL 4x 本就是"1x 最近邻放大"，不是真 4x 渲染。
- soft 后端无 scanout 放大（仅 1x），4x/8x 不适用于 soft（源码 `gpuHwRes` 仅硬件路径 1..4，soft 原生 256×240）。
- 证据：`work\win_fps\summary.json`、`work\gl4x\summary.json`。

## 7. 风险 / 限制

1. **启动器必须成对更新**：live D 的 DS 启动器显式 `--gpu-ds-dither truecolor` 会覆盖 exe 新默认；
   本包已把 13 个非 wide 启动器改 psx。wide 启动器未改（宽屏暂停）。
2. 读档后 DS f1–f2 仍有 1–2 帧不完整（M3 既有；f0 已完整且 Nx，f3/f4 起正常）。
3. GL 4x 窗口既有崩溃（基线同，见 §6）；GL 4x 为 1x 最近邻放大而非真 4x（架构差异）。
4. 标题快照必须随包（`save\states\title_game_{cn,jp}.bin`，本包已含、与上游逐字节同）。
5. F9 后音频瞬态 1 次 click（与 M2 基线同）；M2 的 exclusive 1s 自愈、渲染线程优先级为已知未做项。
6. 本包未发布/未部署；未改 live D / 镜像 / 存档 / 译文 / 字库；gpu_ds.dll 为 DuckStation 派生（CC BY-NC-ND，个人本地自用）。
7. 与 M4 的关系：本候选是"音频+画面"统一基座，M4 性能候选可在其上继续合并；本轮不等待/不含 M4。

## 8. 复跑（本目录）

```powershell
$M='D:\dq4-kit\dq4-port\pcport\build\tmp\m2m3-merge'
powershell -NoProfile -File "$M\build_cs.ps1" -SelfContained -R2R
# M2
powershell -NoProfile -File "$M\tools\run_matrix_m2.ps1" -Only headless -Exe "$M\bin\sc\dq4pc_merged.exe"
powershell -NoProfile -File "$M\tools\m2_audio_gates.ps1"
powershell -NoProfile -File "$M\tools\f5f9_m2.ps1" -Tag f5f9_m2m3b -Exe "$M\bin\sc\dq4pc_merged.exe"
# M3
powershell -NoProfile -File "$M\tools\gate_firstframe.ps1" -Exe "$M\..\m3-gfx-opt\bin\ref\dq4pc_ref_A4739735.exe" -OutTag '_evidence'
powershell -NoProfile -File "$M\tools\gate_firstframe.ps1" -OutTag '_integration'
powershell -NoProfile -File "$M\tools\gate_cn_m3.ps1"
powershell -NoProfile -File "$M\tools\gate_jp_m3.ps1"
powershell -NoProfile -File "$M\tools\gate_qsave_m3.ps1"
# 取名/标题/菜单
$PY='<python>'
& $PY -X utf8 "$M\tools\nameflow_merge.py"
& $PY -X utf8 "$M\tools\nameflow8_merge.py"
& $PY -X utf8 "$M\tools\gate_title_final.py"
powershell -NoProfile -File "$M\tools\verify_p0.ps1"; & $PY -X utf8 "$M\tools\compare_p0.py"
powershell -NoProfile -File "$M\tools\gate_win_final.ps1"
# fps / 出包
powershell -NoProfile -File "$M\tools\fps_probe_m2m3.ps1"
powershell -NoProfile -File "$M\work\build_package.ps1"
```
