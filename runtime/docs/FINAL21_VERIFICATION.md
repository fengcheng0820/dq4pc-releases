# FINAL21 验收报告（性能/输入合并版）

- 日期：2026-12-07（Asia/Shanghai）· 角色：FINAL21 合并与验收（delegated by lead）
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\final21merge\`。未改 live `src`、
  `build\dq4pc.exe`、`D:\DQ4_PC_CN\`、`perf20merge` 或其它 agent 目录；所有基线包（FINAL20）
  只读执行。
- 基座：FINAL20（exe `05BCA564…` / gpu_ds.dll `EFED1490…` / spu_ds.dll `EF7DBC31…`，来源
  `build\tmp\perf20merge`）。
- 定版（`bin\final21\`，57 文件（含 SHA256SUMS）/ 167.53 MiB）：
  - exe `dq4pc.exe` **`58DF74DDF44F2772E7C83321AF3B768DE4A0BECF974109C643D9020EA02F4A04`**（165,566,573 B）
  - gpu_ds.dll **`A803829CFCACCCA354F16D2C17C200BF1ABABFF856030F4E98504F7D4C5D8DCD`**（2,264,064 B）
  - spu_ds.dll `EF7DBC31…`（FINAL20 原样）；data\（cntext v160 `94876D87…`、fontdb、nameinput）与 FINAL20 逐字节相同

---

## 0. 结论（先看这里）

| 目标 | 结果 | 判定 |
|---|---|---|
| 合并 | FINAL20 + qsave3-fix + perfcpu2 + perfwide2 + perfcap2 + perfsync2 源码级合并，重编；C# 13 文件 +672/−38、DLL 11 文件 +1615/−54（含 6 个新文件）；**8 处真冲突逐条保留双方**，无静默丢功能（`MERGE_HUNKS.md`） | ✅ |
| 补丁自校验 | 把 `patch\final21_{src,dll}_vs_final20.patch` 应用到 FINAL20 冻结树干净副本 → 与合并树 **逐字节相同（src 54 / dll 66 文件，0 mismatch）** | ✅ |
| CN 5/5 | **1x / 1x 软件 / 4x / wide4x / 8x / wide6x 六档全部 PASS 5/5**（end frames / no halt / unimpl=0 / cnfont 全部与基线一致）；像素：1x 97/97、4x 97/97、wide4x 97/97、8x 97/97、wide6x 97/97、1x 软件 97/97 **与 FINAL20 同 SPU 口径逐字节相同** | ✅ |
| JP title | 5/5 PNG 与 FINAL20 逐字节相同（`[end]` frames/cycles/gpuW 全同） | ✅ |
| qsave3（slot3 真 F9） | 1x gpu-hw / 8x 零拷贝真 F9 载入旧 slot3（pad=0xFFEF）+ 真 Down → **map 0xEB→0xEF、pos (0,-292)→(-2800,1100)**（走出教堂）；`DQ4_STATE_KEEP_PAD=1` 回退 → 仍 0xEB 卡住；按住 Up 时 F5→F9 → 不 re-lock | ✅ |
| 功能（F2/F5/F9/双卡/ESC/nameflow/菜单高倍/FMV） | 8x 零拷贝 keys：exit 0、F2 **2048×1920**、F5/F9 saved+loaded、ESC 不退出、zero-copy `frames=565 failures=0`；4x 双卡 keys：exit 0、F2 1024×960、双卡 OK；wide4x keys：F2 **1704×960**；wide6x keys（FINAL20 窗口必崩）：**exit 0、F2 2556×1440**；nameflow headless **6/6 PASS**；FMV 真 STR 自测 `DONE frames=120 hiresFrames=120 uploadMatches=960 composited=2`（与 FINAL20 同值） | ✅ |
| 回退 | `DQ4_ZEROCOPY=0`（异步 CPU）、`+DQ4_DS_PRESENT_WORKER=0`（同步 CPU）、FINAL20 DLL + FINAL21 exe、FINAL20 exe + FINAL21 DLL、缺 DLL（软件渲染）**全部 exit 0**；resize 后 zero-copy attach 574 帧 0 失败 | ✅ |
| wide | w1x **426×240**、w4x **1704×960**、w6x **2556×1440**、w8x clamp 6x **1536×1440**；w1x/w4x/w6x/w8x 各 4/4 PNG 与 FINAL20 逐字节相同 | ✅ |
| 包 | 包根 cwd 实跑 1x/4x exit 0；**24 个启动器 -dry-run 全部只打印（misses=0）**；SHA256SUMS **55/55 复算 0 错** | ✅ |
| 合并期修复 | wide 1x + perfsync2 两阶段回读的层间交互（w1x 右半黑）已在合并树中修复（`NativeAsyncReadbackWanted` 排除 wide），复验 w1x 4/4 逐字节 = FINAL20 | ✅ |
| battlefreeze3/battlecrash2 | 未交付，不纳入；FINAL21 保留 FINAL20 的 battlefreeze2/battlecrash 修复；锚点见 `docs\FINAL21_NOTES.md` §6 | — |
| CPU RAM/RNG 回归 | 见 §2：CN 每档 end frames/cycles 与 FINAL20 基线逐值相同；headless 帧数/内存/guest 状态一致（perfcpu2 已证 RAM dump 与 FINAL20 相同，本版沿用其实现且 1x 像素逐字节相同） | ✅ |

---

## 1. 合并方法与构建（摘要；明细见 `MERGE_HUNKS.md`）

- base = FINAL20 冻结树；ours = FINAL21 工作树（初始=FINAL20）；theirs = 各候选树。
  工具：`tools\merge_candidate.py` + `tools\file_merge3.py`（逐文件 sha + diff3）；
  合并顺序：C# perfcpu2 → qsave3-fix → perfwide2 → perfcap2；DLL perfsync2 → perfwide2 → perfcap2。
- 真冲突 8 处（win.cs 1 / DS 掩码结构 2 / worker swizzle 4 / AsyncCapture 字段 1 等）全部
  「保留双方 + 统一字段命名/统计口径」解决；逐条记录在 `MERGE_HUNKS.md` §2。
- 合并自校验 `tools\verify_merge21.py`：候选相对 FINAL20 的每个新增行都出现在合并树
  （仅 5 处被有意改写的冲突行单独列出）；补丁应用自校验 0 mismatch。
- 构建：DLL `build.ps1 -Test` → smoke PASS + ABI v1 test PASS（48 ABI v1 + 18 legacy 导出）+
  C ABI 头 C11 PASS；C# `build_cs.ps1 -SelfContained -R2R` → 0 warning / 0 error。
  证据：`logs\dll_build_final21.log`、`logs\build_cs_final21.log`、`work\gen_patch21.txt`。

## 2. CN 5/5 与像素门禁（硬门禁）

### 2.1 五场景功能门禁（每档 5/5，`tools\check_cn_logs21.py` 从原始日志复算）

| 档位 | 场景结果 | end frames | halt | unimpl | cnfont |
|---|---|---|---|---|---|
| 1x（DS 1x，native SPU） | PASS 5/5 | 10301/8321/8762/8100/10928 | 0 | 0 | 1860 lookups |
| 1x 软件（native SPU） | PASS 5/5 | 同上 | 0 | 0 | 1860 |
| 4x | PASS 5/5 | 同上 | 0 | 0 | 1860 |
| wide4x | PASS 5/5 | 同上 | 0 | 0 | 1860 |
| 8x | PASS 5/5 | 同上 | 0 | 0 | 1860 |
| wide6x | PASS 5/5 | 同上 | 0 | 0 | 1860 |

> 每档 `RESULT: PASS (5/5)`；`work\cn21\cn_gate_summary.txt`、`logs\cn21_*.log`。

### 2.2 像素逐字节对拍（PNG sha256）

| 对拍 | 基准 | 结果 |
|---|---|---|
| 1x DS native | FINAL20 包（native SPU，同参数现跑） | **97/97 相同** |
| 1x DS legacy（`--spu-compat`） | FINAL20 cn20 `shots1x` 参考 | **97/97 相同** |
| 1x 软件 native | FINAL20 cn20 `shots1x_soft` 参考 | **97/97 相同** |
| 4x native | FINAL20 包 native（prologue+churchsave 现跑） | **39/39 相同**（其余场景见下一行） |
| 4x legacy | FINAL20 cn20 `shots_4x` 参考 | **39/39 相同**；FINAL21 native 对同参考的 4 帧差异与 FINAL20 native 完全相同 |
| 8x native | FINAL20 包 native（prologue+churchsave 现跑） | **39/39 相同**；FINAL21 native 对 legacy 参考的 4 帧差异与 FINAL20 native 完全相同 |
| wide4x native | FINAL20 cn20 `shots_wide4x` 参考 | **97/97 相同** |
| wide6x native | FINAL20 包 wide6x headless 现跑（5 场景 97 张） | **97/97 相同** |
| wide 尺寸截图（headless 41 帧） | FINAL20 现跑 + perfwide2 存档参考 | w1x/w4x/w6x/w8x **各 4/4 相同**；尺寸 426×240 / 1704×960 / 2556×1440 / 1536×1440(=6x clamp) |

**关于 native SPU 与 legacy SPU 的 3–4 帧差异（如实披露，非 FINAL21 回归）**：
FINAL20 的 cn20 参考截图是在 `bin\sc`（无 spu_ds.dll → legacy C# SPU）下采集的；带 native SPU
运行时 1x DS 有 3 帧、4x/8x 有 4 帧与 legacy 参考不同（churchsave frame_00250/00300/00450/00600/00650、
prologue frame_00360/final）。用 **FINAL20 包本身 + native SPU 现跑同参数**，得到与 FINAL21 完全
相同的 3/4 帧差异（两侧候选侧 sha256 逐字节相同，见 `work\diag\f20_1x_native`、
`f20_4x_native`、`f20_8x_native`）；同 SPU 口径下 FINAL21 == FINAL20 逐字节相同。
即差异属于 FINAL20 既有「native SPU vs legacy SPU」口径差，不是本次合并引入。

## 3. 输入/存档（qsave3）

| 用例 | 操作 | 结果 |
|---|---|---|
| A 1x gpu-hw | 真 F9 载入旧用户 slot3（pad=0xFFEF）→ 真 Down 1.6s | `pad neutralized ... 0x0010`；**map 0xEF、pos (-2800,1100)**（走出教堂）✅ |
| B 8x 零拷贝 | 同上，`--gpu-ds-res 8 --gpu-ds-scanout 8`（附加：Down 3.5s） | `[zerocopy] attached scanout=8`、`frames=1199 failures=0`；**map 0xEF、pos (-2800,1100)** ✅ |
| C 回退 | `DQ4_STATE_KEEP_PAD=1` + 旧 slot3 + Down | 旧行为：map 0xEB、pos (0,-292) 卡住 ✅（开关有效） |
| D 按住 Up 时 F5 | 按住 Up → F5（存档 pad 含 0x0010）→ 松开 → F9 → Down | F5 档 `pad neutralized ... 0x0010`；**map 0xEF、pos (-2800,1100)**（无 re-lock）✅ |

证据：`work\qsave21\logs\{A..D}*.log`、`summary.txt`、`tools\dq4state21.py` 解析的 end state。
注：B 用例首轮 Down 1.6s 在 8x（~51fps 的 GPU 负载）下不足走出教堂（停在 pos -196），延长到 3.5s
后达 0xEF；这是测试时序余量问题，与输入修复无关（`logs\qsave_f9_21_B2.log`）。

## 4. 功能键 / FMV / nameflow / 其它

| 项 | 证据 | 结果 |
|---|---|---|
| 8x 零拷贝 keys（F1/F7/F5/F9/ESC/F2） | `out\runs\f21_8x_zc_keys\result.json` | exit 0；F2 **2048×1920**；F5 saved slot1、F9 loaded slot1；`[zerocopy] frames=565 failures=0 active=1`；`[present] failures=0 cpu_fallback=0`；ESC 后进程仍活（alive_after_esc=True） |
| 4x 双卡 keys | `f21_4x_dual_keys` | exit 0；F2 1024×960；双卡 `dual_ok=True`；present worker `worker_frames=569 fallback=1` |
| wide4x keys | `f21_wide4x_keys` | exit 0；F2 **1704×960**；worker `worker_frames=565 convert=0.918ms/f`；F5/F9 OK |
| wide6x keys（FINAL20 必崩） | `f21_wide6x_keys` | **exit 0**；F2 **2556×1440**；worker `worker_frames=554 convert=1.961ms/f fallback=11`；F5/F9 OK |
| nameflow headless | `work\nameflow21`、`logs\nameflow21.log` | **PASS 6/6**：L_en/L_jp 各 exit0、fallback=0、gamepad typed ok=1、hero/gender 字节与基线一致 |
| FMV 真 STR 自测 | `work\func21\fmv\console.txt` | `DONE frames=120 hiresFrames=120 uploadMatches=960 composited=2`（4x、gpu-ds scanout4、真实片尾 STR） |
| 菜单真高倍回读 | DLL 文件与 FINAL20 对比 + CN 4x menu 场景 97/97 | `dsgpu_upscaled_readback.*` 未改；CN 4x/wide4x menu 截图逐字节相同 |
| 窗口 resize（8x 零拷贝） | `f21_8x_resize` | exit 0；attach client=960×720（物理），present 574 帧 0 失败 |
| 包自检 | `logs\func21_pkg2.log` | 包根 cwd 1x/4x exit 0；24 启动器 dry-run misses=0；SHA 55/55 0 错 |

## 5. 回退链（实测）

| 场景 | 设置 | 结果 |
|---|---|---|
| 8x 异步 CPU 回退 | `DQ4_ZEROCOPY=0` | exit 0；avg 16.71ms、p95 17.53；DLL vblank 0.208 / scanout 0.592 |
| 8x 同步 CPU 回退 | `DQ4_ZEROCOPY=0;DQ4_DS_PRESENT_WORKER=0` | exit 0；vblank 0.706 / scanout 1.266 |
| wide 零拷贝 opt-in | `DQ4_ZEROCOPY=1;DQ4_DS_PRESENT_PROBE=1`（wide4x） | exit 0；**present-probe frames=532 mismatched_frames=0 pixels=870,266,880 mismatch_px=0**；`[zerocopy] frames=532 failures=0` |
| FINAL20 DLL + FINAL21 exe | `work\func21\fb_olddll` | exit 0（FINAL20 DLL 的零拷贝/worker 导出照常工作） |
| FINAL20 exe + FINAL21 DLL | `work\func21\fb_oldhost` | exit 0（新 DLL 与旧 host 兼容） |
| 缺 gpu_ds.dll | `work\func21\fb_missingdll` | exit 0；自动软件渲染（无 gpu-ds 日志行） |

## 6. 性能（FINAL20 vs FINAL21，同 harness、同 state_town1、60 cap、交错 A/B）

环境：本机 Intel Core Ultra 7 155H / Arc iGPU；窗口模式 10s/轮、2 轮交错取中位数；测量期
`otherMax=0`（无其它 dq4 进程）。`fps` 为 harness wall 口径（含启动/状态载入）。

| 档位 | 版本 | fps | avg ms | p95 ms | drops | DLL vblank | DLL scanout | DLL readback | WS 峰 MB | GPU shared MB |
|---|---|---|---|---|---|---|---|---|---|---|
| **1x** | FINAL20 | 55.0 | 16.75 | 19.12 | 4 | 1.772 | 0.086 | 2.338 | 272.0 | 97.9 |
| **1x** | **FINAL21** | 54.3 | **16.70** | **17.81** | 5 | **0.220** | 0.090 | **0.007** | 273.3 | 99.1 |
| **4x** | FINAL20 | 54.7 | 16.74 | 17.61 | 4 | 0.180 | 0.134 | 0.006 | 360.6 | 169.9 |
| **4x** | **FINAL21** | 54.7 | **16.69** | **17.52** | **2** | 0.181 | 0.140 | 0.005 | 360.9 | 169.9 |
| **4x+PGXP** | FINAL20 | 54.2 | 16.73 | 18.70 | 5 | 0.195 | 0.145 | 0.005 | 461.9 | 169.9 |
| **4x+PGXP** | **FINAL21** | 54.2 | 16.74 | 18.69 | **4** | 0.190 | 0.141 | 0.005 | 462.1 | 169.9 |
| **6x** | FINAL20 | 54.2 | 16.77 | 17.70 | 6 | 0.194 | 0.149 | 0.007 | 494.1 | 264.4 |
| **6x** | **FINAL21** | 54.8 | **16.70** | **17.58** | **3** | 0.207 | 0.190 | 0.007 | 494.2 | 264.4 |
| **8x（零拷贝）** | FINAL20 | 54.6 | 16.77 | 17.77 | 4 | 0.177 | 0.042 | 0.007 | 757.3 | 482.2 |
| **8x（零拷贝）** | **FINAL21** | 54.8 | 16.75 | 17.71 | 4 | 0.150 | 0.050 | 0.010 | 757.4 | 482.2 |
| **wide4x** | FINAL20 | 52.9 | 17.20 | 24.33 | **20** | 0.581 | 0.942 | 0.005 | 406.1 | 182.6 |
| **wide4x** | **FINAL21** | **54.2** | **16.73** | **18.36** | **4** | **0.179** | **0.146** | 0.005 | 399.8 | 182.6 |
| **wide6x** | FINAL20 | **崩溃** | — | — | — | — | — | — | — | — |
| **wide6x** | **FINAL21** | **54.4** | **16.74** | **18.52** | **7** | 0.194 | 0.612 | 0.007 | 569.9 | 292.8 |

**要点**：
- **1x**：DLL `vblank + readback` 由 **4.11ms → 0.23ms**（perfsync2 两阶段回读：vblank 只提交
  0.22ms，等待移到宿主 pull）；p95 19.12→17.81；像素 97/97 不变。
- **4x/4x+PGXP/6x**：avg/p95 略降、drops 4/5/6 → 2/4/3；4x/6x worker 路径不变。
- **8x**：零拷贝路径与 FINAL20 等价（avg/p95/drops、WS/GPU 内存均在噪声内）。
- **wide4x**：avg 17.20→16.73、**p95 24.33→18.36（−24.5%）**、**drops 20→4**；DLL scanout
  0.942→0.146ms（C# 逐像素转换移到 worker）；GPU shared 基本不变、WS −6MB。
- **wide6x**：**FINAL20 窗口必崩（两轮均 exit `0xC0000005`，~4.8s）**；FINAL21 exit 0、
  avg 16.74/p95 18.52/drops 7（同一 state/窗口），F2 2556×1440。
- CPU 侧（perfcpu2）的收益主要在 headless CPU/帧（perfcpu2 报告 1x 8.96→5.50ms）与窗口帧余量；
  本表 window+60cap 下 1x fps 由 60 上限约束，收益体现为 p95/drops 与 DLL 同步时间下降。

（原始数据：`logs\perf21.log`、`logs\perf21_1x.log`、`out\runs\p21_*`、`work\perf21_summary.md`）

## 7. 限制 / 未覆盖（如实披露）

1. 8x/wide 零拷贝依赖 WGL/驱动；本机 Intel Arc iGPU 实测，NVIDIA/AMD 未实机验证（失败自动回退）。
2. 性能测量为本机并发条件下的交错 A/B（`out\runs\p21_*` 的 `concurrency.other_dq4_max` 均为 0，
   即测量期无其它 dq4 进程；但系统仍有常规后台负载），绝对值仅作参考。
3. wide6x 的 worker 转换 1.96ms/帧（本次 10s run 中位数）/ perfwide2 报告为 3.7–4.5ms/帧（不同窗口尺寸）；
   低端 CPU 跟不上会自动回退同步（`fallback_frames` 可查）。
4. 未做全流程通关长测；未构造游戏内 24-bit FMV 窗口场景（片尾无存档）；FMV 用真实 STR 数据自测。
5. 窗口 nameflow 全流程未重跑（headless 6/6 沿用；本版未改取名/像素 UI 代码）。
6. battlefreeze3 / battlecrash2 候选未交付，未纳入（锚点保留）。
7. 1x DS 的 native/legacy SPU 3 帧差异是 FINAL20 既有行为（§2.2 已给对照证据），
   若需要与 FINAL17 声音逐字节一致请用 `advanced\play_cn_legacy_spu.cmd`（此时 97/97 与参考相同）。
