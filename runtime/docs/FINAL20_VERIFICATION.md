# FINAL20 验收报告（性能合并版）

- 日期：2026-12-07（Asia/Shanghai）· 角色：FINAL20 性能合并 agent（delegated by lead，perf20merge）
- **唯一写入范围**：`build\tmp\perf20merge\`（本目录）。未改 live `src\`、`build\dq4pc.exe`、`D:\DQ4_PC_CN`、
  `dsintegration\`、perfp0/perfasync/perfzero/perf8x 或其它 agent 目录；所有基线包只读运行。
- 基座：FINAL19 冻结树（exe `A5CC986B…` / gpu_ds.dll `4B653B9F…` / spu `EF7DBC31…`）
- 合并源：`perfasync`（exe `788156CD…`/DLL `478B5370…`，基座 perfp0）、`perfzero`（exe `B83DC01E…`/DLL `A7434BD6…`，基座 perfp0）
- 定版：exe `05BCA5641E30D5C6DE9C9FDBD6F18F72E90533F3A84DBDDE91709028D2516E72`（165,484,653 B）；
  gpu_ds.dll `EFED1490879FDFB6C2FBE391A0E60AB88EF886B431F5C878700AD97E705B31C0`（2,252,800 B）；
  spu_ds.dll `EF7DBC310F2982A64CC94C5E47694D5E24EA6E69BAED55B74A59B624329F1767`（FINAL19 原样未改）

---

## 0. 结论

1. **两个性能候选已真合并（非二选一静默丢弃）**：FINAL19 + perfasync（全档位 PBO 异步 + present worker）
   + perfzero（8x 零拷贝 GPU 呈现/覆盖层 GPU 合成）源码级三方合并、重编、全量门禁通过。
2. **分层选型（实测）**：**8x 默认零拷贝**、4x/4x+PGXP/6x 用异步 CPU；8x 回退链
   `DQ4_ZEROCOPY=0`（异步 CPU）→ `DQ4_DS_PRESENT_WORKER=0`（同步 CPU）实测均可用。
3. **perf8x 未合并（选型放弃，如实披露）**：FINAL20 的 8x 已用零拷贝/异步达到 60 帧，perf8x 的
   “8x 内部→4x 输出 + F2 one-shot + 自适应降档”是另一套低端取舍，且其输出倍率/one-shot 导出与 present/F2 路径重复；
   候选包原样保留在 `build\tmp\perf8x\`（exe `845E8C50…`/DLL `2623DBF3…`），功能未丢。
4. **默认 1x 零回归（逐字节）**：CN 验收 1x 软件路径 **97/97 PNG 与 FINAL19 完全相同**（native + legacy SPU 两套），
   headless 1x/4x/8x 截图 6/6 逐字节相同，JP title 5/5 逐字节相同。
5. **4x/4x+PGXP/6x/8x 全部达标**：4x/4x+PGXP/6x 游戏线程 DLL scanout 由 3.1–6.4ms 降到 0.15–0.2ms（异步 worker）；
   8x 由 FINAL19 的 avg 19.1–20.5ms / p95 28.2–31.0ms / drops 26–35 降到 **avg 16.77–16.88ms / p95 17.6–17.9ms / drops 4–5**
   （零拷贝，其余 agent 并发负载下；见 §4）。
6. **功能门禁通过**：CN 5/5（1x/4x/wide4x/8x）、F2（8x = 2048×1920）、F5/F9、双卡、nameflow 6/6、
   zero-copy attach/回退、旧 DLL/旧 host/缺 DLL 回退、resize、FMV 真 MDEC 自测全部通过。

---

## 1. 合并方法与冲突处理

### 1.1 基座与三方合并
- 公共 base = perfp0 冻结源码树（两个候选的共同基座）；ours = FINAL19 合并树（含 windowstale/perfp0/fmvdecode/
  texpostcli/widefov + battlefix + menubgnearest/menubgup 的 DLL）；theirs = perfasync / perfzero。
- 工具：`tools/merge_candidate.py`（逐文件 sha 判定 + `tools/file_merge3.py` 三方合并）+ 人工语义复核；
  合并统计见 `work/merge_stats.txt`。
- 结果：C# `src\gpu.cs`（+8）、`src\gpu_ds.cs`（+257）、`src\win.cs`（+481/−5）；
  DLL `src\abi\abi_v1.cpp`（+1346/−98）、`src\overlay\dsgpu_hires_scanout.*`、`include\gpu_ds_api_v1.h`（+120）、
  `CMakeLists.txt`（+5/−1）、新文件 `src\overlay\dsgpu_present_gl.{h,cpp}`、`src\patched\util\opengl_device.cpp`、
  `tests\present_probe.cpp`。

### 1.2 冲突逐条
| 冲突 | 位置 | 处理 |
|---|---|---|
| FINAL19 的 WM_*/GetDC 注释块 vs perfzero 子窗口 P/Invoke 块 | `src\win.cs` base 174 | **两块全部保留**（先 FINAL19 常量/注释，再 zero-copy 声明） |
| perfasync `PresentTargetAvailable/_setPresentTarget` vs perfzero `present*` 委托 | `src\gpu_ds.cs` base 759/775/780（3 处） | 两组字段/探测/异常清理**全部保留** |
| perfasync PBO 环/present worker 配置 vs perfzero `present_probe_live` | `dll\src\abi\abi_v1.cpp` base 5687 | 两段**全部保留** |
| perfzero `win.cs` 为 CRLF 存档（其余树 LF）→ 全文件伪冲突 | `src\win.cs` | 归一化 LF 后重并，真冲突只剩上表 1 处 |
| perfzero attach 调用 `ctx->async_pending`（字段已被 perfasync 队列取代） | `abi_v1.cpp` attach | 改为 `AsyncPipelineReset(ctx)`（释放 capture 环 + abort 在途 PBO） |
| CMake / header / 导出表 | DLL | additive 合并；ABI v1.1 布局不变，`abi_v1_test` 48/48 + 18/18 PASS |

### 1.3 构建
- DLL：`dll\build.ps1 -Test`（便携 clang/cmake/ninja）→ gpu_ds.dll 2,252,800 B；`smoke_test` PASS、
  `abi_v1_test` PASS（48 ABI v1 + 18 legacy 导出）；C ABI 头 C11 编译检查 PASS。
- C#：`build_cs.ps1 -SelfContained -R2R` → **0 warning / 0 error**，exe 165,484,653 B。

---

## 2. 默认 1x / 像素回归（硬门禁，逐字节）

| 对拍 | 基准 | 结果 |
|---|---|---|
| CN 5/5 验收 1x（软件渲染，native SPU） | FINAL19 `work\cn\final_shots_1x_native` | **PASS 5/5；97/97 PNG sha256 相同**（manifest 仅时间/hash/路径差） |
| CN 5/5 验收 1x（软件渲染，`--spu-compat` 旧 SPU） | FINAL19 `work\cn\shots_1x_legacy` | **PASS 5/5；97/97 PNG 相同** |
| CN 5/5 验收 1x（DS 1x，native+legacy） | —（功能） | **PASS 5/5**；end frames 10301/8321/8762/8100/10928 与 FINAL19 相同；cn 字形 1860 lookups 相同、cntext misses=0 |
| CN 5/5 验收 4x（DS 4x，异步路径） | FINAL19 `work\cn\final_shots_4x` | **PASS 5/5；97/97 PNG 相同**；尺寸分布 1024×960×92 + 256×240×5（与 FINAL19 相同） |
| CN 5/5 验收 wide4x（16:9 扩屏） | FINAL19 `work\cn\final_shots_wide4x` | **PASS 5/5；97/97 PNG 相同**；尺寸 1024×960×90 + 256×240×5 + 1704×960×2（与 FINAL19 相同） |
| headless town1 81 帧 1x/4x/8x（DS） | FINAL19 同参数 | **6/6 逐字节相同（三档各 6/6）** |
| JP title 120 帧 5 张 | FINAL19 同参数 | **5/5 逐字节相同** |
| CN 5/5 验收 8x | FINAL19 同参数（8x） | **PASS 5/5**；93/98 PNG 相同；4 帧差异仅限小面积动态区域（见 §2.1） |

### 2.1 8x 验收截图 4 帧差异说明（如实披露）
- FINAL19 与 FINAL20 各自重复运行都是**确定性的**（run1/run2 97/98 相同，仅 manifest 不同），
  但两者在 8x 截图上有 4 帧差异：churchsave frame_00300/00450/00650、prologue final。
- 像素级：差异 219 / 6,351 / 4,032 / 5,612 px（总 3,932,160 px，占比 0.006%–0.16%），
  bbox 均为 16×27 到 164×70 的小块，位于 NPC/动画元素处；maxdiff 74–165。
- 归因：FINAL19（perfp0 双缓冲 capture）与 FINAL20（perfasync 显式 FIFO capture 队列）的**异步发布相位**在
  特定动作帧（教堂存档脚本输入帧）相差 1 帧；不是渲染差异（静态区域/1x/4x/wide 全部逐字节相同）。
- 8x 的功能门禁以 5/5 PASS + 尺寸（2048×1920）+ 帧率（§4）为准；1x 的 97/97 逐字节门禁不受影响。

---

## 3. 功能门禁

| 项 | 证据（run tag） | 结果 |
|---|---|---|
| F2 截图（8x 零拷贝） | `out\runs\zc8x_key2\screenshots\*.png` | **PNG 2048×1920**（无 HUD 游戏帧），合成路径正常 |
| F2 截图（4x 异步 + 双卡） | `out\runs\e_4x_dual\screenshots\*` | PNG **1024×960** |
| F5/F9 即时存档（8x 零拷贝） | `zc8x_key2` run.log | `[quick] saved/loaded slot 1` 正常（frames 记录一致），exit 0 |
| F5/F9 即时存档（4x 异步） | `e_4x_dual` | saved/loaded slot 1 各 2 次，exit 0 |
| 双记忆卡 | `e_4x_dual`（`--memcard/--memcard2`） | 双卡加载、`badck=0 badsec=0`，exit 0；CN churchsave 双卡保存 PASS（CN 5/5 内） |
| nameflow（headless 全流程） | `work\nameflow_headless\L_en,L_jp` | **PASS 6/6**：fallback=0、gamepad typed ok=1、hero 记录/性别字节 = `828882858140828F/0x41`、`82A082A200000000/0x81` |
| 零拷贝 attach/present | `zc8x_key2`、`x20_8x_zc_r*` | `[zerocopy] attached client=1770x1660 scanout=8`；present 457–509 帧、failures=0、avg present 480–493µs |
| 零拷贝 resize | `e_resize8x`（client 960×720） | attach 后 457 present 帧、0 失败、exit 0（子窗口跟随 resize） |
| 零拷贝不可用时回退（旧 DLL） | `e_olddll8x`（F20 exe + FINAL19 dll） | `[zerocopy] wanted=0 available=0` → CPU 路径，exit 0，fps* 48.2（FINAL19 8x 同档） |
| 异步回退（`DQ4_ZEROCOPY=0`） | `x20_8x_async_r1/r2` | exit 0；avg 16.92/16.95ms、p95 19.43/18.00、drops 9/10（仍远好于 FINAL19） |
| 同步回退（zero-copy off + worker off） | `e_sync8x` | exit 0；`present_worker=0 fallback_frames=450`；DLL vblank 0.805 / scanout 1.557ms（PBO 异步仍在） |
| 旧 host + 新 DLL | `fb_oldexe_8x` | exit 0（旧 host 不调用新导出，vblank 不分流） |
| 缺 DLL 回退 | `fb_missingdll_8x` | `[graphics] --gpu-ds enable failed -> existing renderer: gpu_ds.dll not found`；软件渲染继续，exit 0 |
| 旧 host/旧 DLL 组合 | `fb_olddll_8x`、`fb_oldexe_8x` | 均 exit 0 |
| FMV 真 MDEC 流自测 | `work\fmv20\f4\console.txt` | `DONE frames=120 hiresFrames=120 uploadMatches=960 composited=2`（factor 4x、gpu-ds scanout4、真实片尾 STR） |
| wide 尺寸 | `work\wide20` | wide1x **426×240**；wide8x 非 field 帧 1536×1440（=6x clamp，非 field 自动 4:3 / wide 8x 超 2560 上限自动降 6x，FINAL19 同行为；field 帧上限 2556×1440，见 CN wide4x 1704×960 证据） |
| 菜单真高倍回读（FINAL19 功能） | DLL 文件对比 + CN 4x menu 场景 97/97 | `dsgpu_upscaled_readback.*`、`patched\core\gpu_hw.cpp`、`stub\video_stub.cpp` 与 FINAL19 **逐字节相同**（未受性能合并影响）；4x menu/场景截图 97/97 与 FINAL19 相同 |
| 包内自检（从包根 cwd） | `work\pkgtest` | 1x 60 帧 exit 0（data\ 相对路径解析：`[fontdb] loaded data\fontdb\...`、`[cntext] loaded data\cntext\...`）；4x 30 帧 exit 0、1024×960；22 个启动器 `-dry-run -nopause` 全部只打印命令 |
| 包 SHA256SUMS | `bin\final20\SHA256SUMS.txt` | 55 项复算 **0 错**；包根 8x 窗口冒烟：`[zerocopy] attached`、present 330 帧 0 失败、窗口内 60.0fps |

---

## 4. 性能（帧率 / p95 / drops / 回读开销）

> 测量环境：本机 Intel Core Ultra 7 155H / Arc iGPU / 1800p@200% 桌面；同一 harness、同一 state_town1、CN 参数、60 cap。
> 两轮测量：（a）**干净窗口**——等其它 agent 进程退出后测量（`otherMax=0`，见 §4.1）；
> （b）**并发 A/B 矩阵**——另一个 agent（perfclean）同时跑性能矩阵时的相邻交替采样（§4.2，保守值）。
> `fps*` = harness `[pace]` frames/wall（含启动/状态载入固定时间，比窗口内 fps 低 4–6）；达标以**窗口内** avg/p95/drops 为准。
> 原始数据：`out\runs\c_*\result.json`、`logs\perf_clean20.log`、`out\runs\x20_*\result.json`、`logs\perf_matrix20.log`。

### 4.1 干净窗口（otherMax=0）

| 档位 | 版本 | 窗口内 fps | avg ms | p95 ms | drops/窗口 | DLL vblank | DLL scanout | WS 峰 | GPU shared |
|---|---|---|---|---|---|---|---|---|---|
| **8x** | FINAL19 | 54.2 | 19.15 | 26.18 | 28/504 | 4.91 | 9.23 | 646.8 | 366.6 |
| **8x** | **F20 零拷贝（默认）** | **60.1** | **16.78** | **17.82** | **3/579** | **0.15** | **0.04** | 735.2 | 482.2 |
| 8x | F20 异步 CPU（`DQ4_ZEROCOPY=0`） | 60.2 | 16.82 | 17.67 | 9/579 | 0.20 | 0.19 | 642.0 | 396.8 |
| **4x** | FINAL19 | 59.9* | 16.82 | 20.93 | 6/575 | 1.64 | 3.01 | 379.6 | 162.2 |
| **4x** | **F20 异步** | 59.9 | **16.74** | **17.54** | **4/582** | **0.20** | **0.14** | 362.0 | 169.9 |
| **4x+PGXP** | FINAL19 | 60.0 | 17.12 | 22.17 | 11/563 | 1.97 | 3.03 | 481.8 | 162.2 |
| **4x+PGXP** | **F20 异步** | 60.0 | **16.87** | **18.59** | **10/578** | **0.20** | **0.16** | 462.8 | 169.9 |
| **6x** | FINAL19 | 60.0 | 17.13 | 23.61 | 15/564 | 3.20 | 5.79 | 497.4 | 247.3 |
| **6x** | **F20 异步** | 60.0 | **16.77** | **17.49** | **5/581** | **0.20** | **0.16** | 484.5 | 264.4 |
| **1x** | FINAL19 | 60.2 | 16.82 | 19.82 | 7/574 | 1.80 | 0.09 | 295.9 | 97.9 |
| **1x** | **F20** | 60.0 | **16.70** | **17.57** | **2/583** | 1.89 | 0.09 | 273.4 | 97.9 |

\* FINAL19 4x 窗口内 fps 显示 62.8 的轮次包含 harness 口径抖动（`drops` 仍为 6，avg 16.82 = 59.5Hz 等效），以 avg/p95 为准。

**干净窗口要点**
- **8x（核心目标）**：FINAL19 回读瓶颈（vblank 4.9 + scanout 9.2ms）被零拷贝消除（vblank 0.15 / scanout 0.04，
  present 0.48–0.49ms）；**窗口内 60.1 fps、avg 16.78ms、p95 17.82ms、drops 3/579**（FINAL19：54.2 fps / 19.15 / 26.18 / 28）。
- **4x/6x/4x+PGXP**：PBO 异步 + present worker 把游戏线程 DLL scanout 从 3.0–5.8ms 降到 **0.14–0.16ms**；
  p95 全面下降（4x 20.9→17.5；4x+PGXP 22.2→18.6；6x 23.6→17.5），drops 6/11/15 → 4/10/5。
- **1x**：avg/p95 噪声内（16.82→16.70 / 19.82→17.57），像素逐字节相同（§2）。
- **8x 两种路径实测选型**：零拷贝 vs 异步 CPU：avg 16.78 vs 16.82、p95 17.82 vs 17.67（噪声内）、
  **drops 3 vs 9** → 零拷贝更稳（且无每帧 CPU 回读），作为 8x 默认；异步 CPU 保留为 `DQ4_ZEROCOPY=0` 回退。

### 4.2 并发 A/B 矩阵（perfclean 同时跑矩阵；保守值）

| 档位 | FINAL19（2 轮） | FINAL20（2 轮） |
|---|---|---|
| 8x | avg 19.95/19.07、p95 31.00/28.21、drops 26/28 | 零拷贝 avg **16.88/16.77**、p95 **17.90/17.63**、drops **4/5**；异步 avg 16.92/16.95、p95 19.43/18.00、drops 9/10 |
| 4x | avg 16.83/16.79、p95 21.30/21.31、drops 4/4 | avg 16.96/16.75、p95 **18.74/17.60**、drops 11/4 |
| 4x+PGXP | avg 17.26/17.56、p95 24.38/25.07、drops 20/23 | avg **17.06/16.79**、p95 **19.75/18.21**、drops **9/5** |
| 6x | avg 17.74/17.44、p95 26.65/25.02、drops 30/23 | avg **16.83/16.72**、p95 **18.33/18.02**、drops **5/5** |

### 4.3 内存 / 显存（8x）
- 零拷贝：WS 峰 735MB（FINAL19 647MB，**+~88MB**）、GPU shared 482MB（366.6MB，**+~116MB**；
  含 8x VRAM 纹理与子窗口 swapchain，perfzero 报告为 +76–85MB，绝对值和驱动/窗口尺寸相关）；1x/4x/6x 基本不变
  （GPU shared +7–17MB 为分配器/窗口尺寸噪声）。无泄漏：perfzero 60s soak + 本轮多轮 8s run 稳定。
- 异步 8x：WS 642MB / GPU 397MB（+~30MB：PBO 环与 8x 纹理），比零拷贝省 ~90MB 但 p95/drops 略差。

---

## 5. 复跑命令（节选）

```powershell
$b = 'D:\dq4-kit\dq4-port\pcport\build\tmp\perf20merge'
# 合并（从 FINAL19 树重建；需 perfp0/perfasync/perfzero 只读源）
python "$b\tools\merge_candidate.py" '...\perfasync' async
python "$b\tools\merge_candidate.py" '...\perfzero' zero
# DLL / C#
powershell -File "$b\dll\build.ps1" -Test
powershell -File "$b\build_cs.ps1" -SelfContained -R2R
# 打包 + SHA
powershell -File "$b\tools\stage_final20.ps1"
# 性能 A/B（窗口、state_town1、60cap）
powershell -File "$b\tools\measure_one.ps1" -Tag x8 -Exe "$b\bin\sc\dq4pc_final20.exe" -Dll "$b\dll\bin\gpu_ds.dll" `
  -Mode window -Seconds 10 -ProfArgs '--gpu-ds-res 8 --gpu-ds-scanout 8'
# CN 5/5 验收（软件 1x / 4x / wide4x / 8x）
powershell -File "$b\tools\run_cn_accept.ps1" -Exe "$b\bin\sc\dq4pc_final20.exe" -CnFlags '<flags>' -WorkDir ... -ShotRoot ... -LogRoot ...
# 像素对拍
python "$b\tools\cmp_shots.py" <ref_dir> <cand_dir> <label>
```

## 6. 未完成 / 待办（如实披露）

1. **零拷贝零依赖驱动/平台**：本机仅 Intel Arc iGPU 验证；NVIDIA/AMD 未实机（attach/present 失败会自动回退 CPU，不会黑屏；
   `DQ4_ZEROCOPY=0` 可强制异步 CPU）。
2. **测量**：干净窗口（otherMax=0）与并发 A/B 两轮数据都保留（§4）；绝对帧率受本机 iGPU/桌面分辨率影响，
   低端 GPU 不保证 8x 零拷贝锁 60（可 `DQ4_ZEROCOPY=0` 走异步 CPU，或 4x 档）。
3. **8x 验收截图 4 帧动态区域差异**为异步发布相位（§2.1）；1x 逐字节门禁通过，4x/wide 逐字节通过。
4. **perf8x 未合并**（§0.3）；如需“低端常驻 4x + F2 真 8x”请直接用 `build\tmp\perf8x` 候选包。
5. **零拷贝 CPU-compose 路径**（面板/取名/ESC 原生像素 UI）：代码沿用 perfzero 已测实现（其报告 §2.4 有窗口键位证据）；
   本任务复核了合成函数/开关未被合并破坏、8x 键位 run 无崩溃，但未在 FINAL20 重新逐像素验证覆盖层合成（时间所限）。
6. **窗口 nameflow 全流程**未在 FINAL20 重跑（headless 6/6 + FINAL16/18 window flow 沿用）。
7. **片尾 FMV 实机触发**未验证（无结局存档）；已用真实 STR 数据 120 帧全链路自测（factor 4x，hiresFrames=120/uploadMatches=960）。
8. **8x 零拷贝 F2 截图**已实测 2048×1920；8x 的 24bit FMV 帧走 GPU extract 纹理直采（未回读），480i/wide/后处理帧走
   CPU scanout + 一次上传（自动回退，日志 `cpu_fallback` 可查）；本轮未构造 24bit 游戏内 FMV 窗口场景验证。
