# FINAL21 说明（机制 / 开关 / 合并选型 / 已知边界）

- 基座：FINAL20（exe `05BCA564…` / gpu_ds.dll `EFED1490…` / spu_ds.dll `EF7DBC31…`）。
- FINAL21 = FINAL20 + 5 个已完成候选的源码级合并（全部逐 hunk 记录在 `MERGE_HUNKS.md`）：
  qsave3-fix（输入中性化）、perfcpu2（CPU 重编译热点）、perfwide2（wide BGRA 直出/worker +
  wide6x 崩溃修复）、perfcap2（wide 零拷贝 GPU present opt-in + present 微优化）、
  perfsync2（1x native 扫描输出两阶段回读）。
- 未纳入：perf8x（FINAL20 已选型放弃，保持）、battlefreeze3 / battlecrash2（**尚未交付**，见 §6 锚点）、
  以及 FINAL20 包里已有的全部功能（perfzero 8x 零拷贝、perfasync 4x/6x 异步 PBO/worker、
  windowstale、FMV、texpost、wide FOV、菜单高倍回读、CD/BREAK 修复等）。

## 1. 合并结构（C# 源码树 / DLL 源码树）

C#（`src\`，相对 FINAL20 的增量）：

| 来源 | 文件 | 变化 |
|---|---|---|
| perfcpu2 | `core.cs` `gpu.cs` `gpu_ds.cs` `interp.cs` `nextcpu_loop.cs` `program.cs` `recomp_runtime.cs` `win.cs` + 新 `cpuopt.cs` `pc2prof.cs` | tick merge / hook fast path / GPUSTAT 忙等环 / 剖针 |
| qsave3-fix | `pad.cs` `savestate.cs` `win.cs` | 读档 pad 中性化 + 输入层差分缓存作废 |
| perfwide2 | `win.cs` `ws.cs` | wide 帧 BGRA gating（`DQ4_WIDE_BGRA`）、`PaintNotice(bgra)` |
| perfcap2 | `win.cs` | wide expand 帧零拷贝 gating（`Ws.DsWideCullPatch`） |

唯一真冲突（win.cs `CaptureDisplay` 的 BGRA 直出条件）：perfwide2 与 perfcap2 各有一版
gating。**解决 = 采用 perfwide2 的更宽条件**（`!GpuDs.WideRequested && (wideBgraAllowed || !Ws.Requested)`），
它包含 perfcap2 的 `(!Ws.Requested || Ws.DsWideCullPatch)` 情形；perfcap2 的
`zeroCopyWanted` / `ZeroCopyRequestedHint` 的 `DsWideCullPatch` 放行保留。两侧注释合并保留。

DLL（`dll\`，相对 FINAL20 的增量）：

| 来源 | 文件 | 内容 |
|---|---|---|
| perfsync2 | `src\abi\abi_v1.cpp`、`src\patched\core\gpu_hw.cpp`（+`gpu_hw.h`/`gpu_hw_shadergen.h` 副本）、新 `src\overlay\dsgpu_native_readback.{h,cpp}`、`CMakeLists.txt` | 1x native scanout 两阶段回读 |
| perfwide2 | `src\abi\abi_v1.cpp`、`src\overlay\dsgpu_hires_scanout.{h,cpp}` | worker wide 掩码 + 亮度计数口径 |
| perfcap2 | `src\abi\abi_v1.cpp`、`src\overlay\dsgpu_hires_scanout.{h,cpp}`、`src\overlay\dsgpu_present_gl.{h,cpp}` | wide GPU present 行遮罩、overlay 包围盒裁剪、wide worker 接入 |

重叠冲突解决（8 处，详见 `MERGE_HUNKS.md` §2）：
1. `DsGpuPresentMask` 结构体：取 **perfwide2 字段集**（`enabled/top/bottom/scale/display_y/
   vram_height/sane_stats`），perfcap2 的 `active/output_scale` 命名调整为该字段集（`enabled/scale`）。
2. `SwizzleRgbaToBgraStats`：perfwide2 的**统计口径**（wide 运行 plain 计数、非 wide 2^32-count）
   与 perfcap2 的**行掩码**合并为同一函数；`MaskHidesRow` 辅助函数被并进主循环（单一实现，无重复）。
3. worker 提交：perfwide2 的 `AsyncCapture.wide_mask`（完整结构体）取代 perfcap2 的
   `bool wide_mask + wide_top/wide_bottom`（三字段删除），`SubmitPresent(..., &entry.wide_mask)` 常传。
   4:3 帧在 wide 运行中 `enabled=0` 但 `sane_stats=1`，因此 worker 统计口径与 FINAL20 的
   C# 纯计数一致（这是逐帧像素/闪帧抑制判据一致的关键）。
4. `async_worker_frame`：取 `!present_force_sync && WideWorkerAllowed(ctx)`（perfwide2 的
   `DQ4_DS_WIDE_WORKER=0` 回退 + perfcap2 的 wide 放行）。
5. `ResolvePresentSource`：保留 perfcap2 的 wide 放行（present 着色器掩码），present probe /
   PresentFrameInternal / gpu_ds_present_probe 的 mask 参数全部保留。
6. `frame_sane_stats`（perfwide2）与 `ConvertFrameToBgraAndStats(sane_counts)`（F2/drain 同步
   转换口径）保留；perfcap2 的 synchronous 分支不需要额外字段。
7. `gpu_ds_vblank` / `ProduceScanoutFrame`：perfsync2 的 native_async 分支与 perfcap2 的
   capture/worker 改动天然分层（前者只在 `scanout==1 && host_pulled_since_vblank` 时生效），
   合并后无交叉冲突；`NativeAsyncReadbackWanted()` 明确排除 `opt_scanout_scale>=2` / present /
   legacy snapshot / show-vram。
8. present_gl：perfcap2 单方改动（perfsync2/perfwide2 未动），整文件取 perfcap2 版本。

ABI/文件格式：无变化（无新增导出、无结构布局改动、savestate 格式仍 v1）；`abi_v1_test`
48 ABI v1 导出 + 18 legacy 导出全 PASS，C ABI 头 C11 编译通过。

## 2. 新增/修改的开关（全部默认开=新路径，置 0 回 FINAL20）

| 开关 | 作用 |
|---|---|
| `DQ4_STATE_KEEP_PAD=1` | 保留旧语义：读档恢复存档内 pad.buttons（不中性化） |
| `DQ4_CPU_OPT=0` | 关闭 perfcpu2 全部 CPU 优化 |
| `DQ4_CPU_TICKMERGE=0` / `DQ4_CPU_HOOKFAST=0` / `DQ4_NEXT_LOOP_GW=0` | 分项关闭 |
| `DQ4_WIDE_BGRA=0` | wide 帧回 FINAL20 的 C# RGBA→BGRA 逐像素路径 |
| `DQ4_DS_WIDE_WORKER=0` | wide 帧仍 BGRA 直出但转换回同步物化 |
| `DQ4_DS_NATIVE_ASYNC=0` | 1x native scanout 回 FINAL20 同步回读 |
| `DQ4_ZEROCOPY=1` | 强制零拷贝：8x（原有）+ wide4x/6x（FINAL21 新增 opt-in） |
| 原有 FINAL20 开关 | `DQ4_DS_PRESENT_WORKER` / `DQ4_DS_ASYNC_SCANOUT` / `DQ4_DS_PBO` / `DQ4_DS_ASYNC_LATENCY` / `DQ4_DS_VRAM_READ` / `DQ4_DS_UPSCALED_READBACK` 等全部保留 |

## 3. 性能选型（保持 FINAL20 分层，不改变默认档位规则）

| 档位 | 默认路径 | 回退 |
|---|---|---|
| 1x | native CPU scanout + perfsync2 两阶段回读 | `DQ4_DS_NATIVE_ASYNC=0` |
| 4x / 4x+PGXP / 6x | perfasync 异步 PBO + present worker（FINAL20） | `DQ4_DS_ASYNC_SCANOUT=0` 等 |
| 8x 窗口 | perfzero 零拷贝 GPU 直呈（FINAL20） | `DQ4_ZEROCOPY=0` → 异步 CPU |
| wide4x / wide6x 窗口 | **FINAL21：DLL BGRA 直出 + present worker**（FINAL20 是 C# 逐像素） | `DQ4_WIDE_BGRA=0` → FINAL20 行为 |
| wide4x / wide6x + `DQ4_ZEROCOPY=1` | **FINAL21 opt-in：GPU 直呈 + 着色器行掩码**（默认关） | 去掉 env 即回 worker 路径 |
| F2 / 面板 / 取名 / ESC / 480i / postfx | FINAL20 原 CPU 路径 | — |

## 4. FINAL20 内置功能保持

perfzero 8x 零拷贝、perfasync 4x/6x 异步 PBO/worker、windowstale、FMV（含 24bit extract 直采）、
texpost、wide FOV（426×240 / 1704×960 / 2556×1440 / clamp 规则）、菜单真高倍回读
（`dsgpu_upscaled_readback.*` 与 FINAL20 逐字节相同）、CN 字库/文本、双卡、nameflow、
CD/BREAK 修复、qsave3 输入修复。**没有删除任何 FINAL20 启动器或功能。**

## 5. 已知限制

1. 8x / wide 零拷贝依赖 WGL/驱动，本机 Intel Arc 实测；NVIDIA/AMD 未实机（attach/present 失败
   自动回退，不黑屏/不崩溃）。`DQ4_ZEROCOPY=0` 可强制 CPU 路径。
2. 8x 零拷贝显存/内存增量与 FINAL20 相同（GPU shared +76–116MB / WS +~88MB）；wide 零拷贝的
   增量与窗口尺寸相关，未单独测峰值。
3. wide6x 的 worker 转换约 3.7–4.5ms/帧（worker 线程）；低端 CPU 跟不上会自动回退同步物化
   （`fallback_frames` 计数可查），不会黑屏/崩溃。
4. 无 wide8x（ABI clamp 到 6x，与 FINAL20 规则一致）；wide 零拷贝默认关是有意选择
   （保持 FINAL20 wide 呈现路径的 HUD 合成/窗口 fit 行为不变）。
5. 本机测量环境可能带并发负载（其它 agent 的 dq4/构建进程）；性能数据为交错 A/B，绝对值偏保守。
6. 未做全流程通关长测（个人自用验收范围：CN 5/5 + JP title + 各档位定向 + 功能键/回退 + FMV 自测）。

## 6. 未纳入的战斗修复锚点（尚未交付）

- 用户现场另有「战斗卡死」「战斗崩溃」两类问题；候选 **battlefreeze3** / **battlecrash2** 在
  `build\tmp\battlefreeze3\` / `build\tmp\battlecrash2\`（本合并期间尚未交付，未读入、未合并）。
- FINAL21 保持 FINAL20 的 CD 异步 IRQ 死锁修复（battlefreeze2）与 guest BREAK soft-skip
  （battlecrash）不变；若两个新候选交付，可在 FINAL21 树上按同样「逐 hunk 保留双方」方式再合。
- 锚点：FINAL21 树 = `build\tmp\final21merge\{src,dll}`，补丁
  `patch\final21_{src,dll}_vs_final20.patch`，可直接作为下一轮合并基座。
