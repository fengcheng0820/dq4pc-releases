# FINAL20 说明（性能合并版）

FINAL20 = **FINAL19 + perfasync（全档位异步 PBO/回读呈现 worker）+ perfzero（8x 零拷贝 GPU 呈现 / 覆盖层 GPU 合成）**。
基座是 FINAL19 冻结源码树（exe `A5CC986B…` / gpu_ds.dll `4B653B9F…` / spu `EF7DBC31…`），
以 FINAL19 源码 + DLL 为 ours、perfp0 为公共 base，对两个性能候选做三方可合并后重建。

## 1. 选型 / 分层结论

| 档位 | 呈现路径（FINAL20 默认） | 回退开关 |
|---|---|---|
| 1x（GL / DS 1x） | 与 FINAL19 **完全相同**（逐字节验证） | — |
| 4x / 4x+PGXP / 6x（窗口） | **perfasync**：PBO 异步回读环 + DLL present worker（游戏线程只发布，转换在 worker） | `DQ4_DS_PRESENT_WORKER=0` → 同步 CPU 回读；`DQ4_DS_ASYNC_SCANOUT=0` → 逐帧同步 capture |
| 8x（窗口） | **perfzero 零拷贝**：DLL 用自己 WGL 上下文把 DuckStation 显示纹理直接画进宿主子窗口 + SwapBuffers，HUD 由 GPU alpha 合成（**不产生 CPU 回读**） | `DQ4_ZEROCOPY=0` → 退到 perfasync 的 8x 异步 CPU 路径；再 `DQ4_DS_PRESENT_WORKER=0` → FINAL19 式同步 CPU 回读 |
| 8x（headless / F2 截图 / 面板 / 取名 / ESC 确认 / 24bit FMV / 480i / wide / 后处理帧） | 原 CPU scanout（异步或同步），**F2 仍是 2048×1920** | 自动 |

**perf8x 未合并（如实披露，非静默丢弃）**：perf8x 的核心是“8x 内部渲染 → 4x 输出 + F2 one-shot 真 8x + 低端自适应降档”。
FINAL20 里 8x 已经通过零拷贝/异步两条路达到 60 帧，`8x内部→4x输出` 属于另一套“以画质换帧时”的方案，且其
`gpu_ds_set_output_scale`/`gpu_ds_capture_hires_bgra` 与 FINAL20 的 present 路径、F2 路径重复，合并只会增加切换风险；
该候选包（exe `845E8C50…`/DLL `2623DBF3…`）原样保留在 `build\tmp\perf8x\`，需要低端“常驻 4x、F2 真 8x”时可直接使用。

## 2. 合并内容（相对 FINAL19）

### 2.1 perfasync（全档位异步）
- `dll/src/patched/util/opengl_device.cpp`：Intel 驱动显式启用持久映射 PBO 下载（上游黑名单导致原先实际走
  同步 `glGetTextureSubImage`，8x 每帧游戏线程阻塞 ~9.4ms）；`DQ4_DS_PBO=0/1`、`DQ4_DS_READPIXELS=1` 可回退/对照。
- `dll/src/overlay/dsgpu_hires_scanout.{h,cpp}`：1–4 槽 PBO 环形 + 显式 capture FIFO（`DQ4_DS_ASYNC_SLOTS` 默认 2），
  默认 `async_latency=1`（与 FINAL19 相同的 +1 帧显示延迟），`DQ4_DS_ASYNC_ADAPTIVE=1` 可自适应加深。
- DLL present worker 线程：把 RGBA→BGRA + 亮度统计直接写进宿主登记的帧缓冲（`gpu_ds_set_present_target`，additive 导出），
  宿主 pull 命中时零拷贝；worker 没赶上时自动同步兜底。
- GPU fence 时机修正（fence 先建再 flush），在 `gpu_ds_tick()` 里非阻塞轮询。
- C#：`gpu_ds.cs` 探测 `gpu_ds_set_present_target`；`win.cs` 每次 `PublishBgra` 后重新登记下一帧写入目标。
- 1x/wide/FMV/480i/legacy 回退路径不变（worker 只在 scanout≥2 且非 wide 时启用）。

### 2.2 perfzero（8x 零拷贝呈现）
- 新增 `dll/src/overlay/dsgpu_present_gl.{h,cpp}`（约 880 行）：宿主创建 `WS_CHILD` 子窗口，DLL 用 GPU_HW 同一个
  WGL context 把已 latch 的显示纹理按与宿主 `ComputeFit()` 相同的整数 rect 直画 + `SwapBuffers`；
  HUD/提示条由 UI 线程渲染成透明 BGRA，DLL 同 shader alpha 混合（内容不变时零上传）。
  GL 状态逐项保存/恢复 + `RestoreDeviceContext()`，不破坏 GPU_HW 光栅状态。
- ABI additive 导出：`gpu_ds_present_attach/detach/frame/stats/probe` + `GpuDsPresentDesc/Info` + `GPUDS_CAP_ZERO_COPY_PRESENT`。
- DLL vblank 分流：present 已 attach 时不再产生 CPU scanout（省掉 8x 每帧 ~10.5ms 回读），只快照显示参数；
  `gpu_ds_scanout_rgba/bgra/drain` 仍可按当前显示状态产出 CPU 帧（F2 语义不变）。
- C#：8x 窗口默认启用（`ShouldUseZeroCopy()`：`--gpu-ds-scanout ≥ 8` 且 window；`DQ4_ZEROCOPY=0/1` 覆盖）；
  attach 前先用 1–3 帧 CPU 帧稳定窗口尺寸；attach/present 失败自动永久回退 CPU 路径。
- 面板 F10 / 中文取名 / ESC 确认等原生像素 UI 打开时临时 `EnterZeroCpuCompose()`（隐藏子窗口走 CPU 合成），关闭后恢复。

### 2.3 冲突处理（逐条，无静默丢功能）
| 冲突 | 处理 |
|---|---|
| `src/win.cs`（base 174）：FINAL19 的 WM_* / GetDC 注释块 vs perfzero 的子窗口 P/Invoke 块 | 两块**全部保留**（先 FINAL19 注释/常量，再 perfzero 子窗口声明） |
| `src/gpu_ds.cs` base 759/775/780：perfasync 的 `PresentTargetAvailable/_setPresentTarget` vs perfzero 的 present* 委托探测 | 两组探测/字段/异常清理**全部保留** |
| `dll/src/abi/abi_v1.cpp` base 5687：perfasync 的 PBO 环/present worker 配置 vs perfzero 的 `present_probe_live` 初始化 | 两段**全部保留** |
| `perfzero/src/win.cs` 为 CRLF 存档（其余树 LF）导致 1 个全文件伪冲突 | 归一化为 LF 后重并，只剩上述 1 处真冲突 |
| perfzero 在 attach 时写 `ctx->async_pending=false`（该字段已被 perfasync 的队列替换） | 改为调用 `AsyncPipelineReset(ctx)`（释放整个 capture 环 + abort 在途 PBO） |
| DLL CMake / header / 导出表 | additive 合并，ABI v1.1 不变（`abi_v1_test` 48/48 + 18/18 PASS） |

## 3. 推荐默认档

| 用途 | 启动器 | 说明 |
|---|---|---|
| 默认游玩（1x，零回归） | `play_cn.cmd` | 与 FINAL19/FINAL18 逐字节一致 |
| **推荐画质档（4x+PGXP 60Hz，显存友好）** | `play_cn_quality.cmd` | 4x 真扫描输出 1024×960；异步 PBO/worker；F2 = 1024×960 |
| **8x 档（2048×1920 锁 60，零拷贝）** | `play_cn_8x.cmd` | 8x 窗口走零拷贝 GPU 直呈；F2 = 2048×1920；显存 +76–85MB |
| 8x 回退（异步 CPU） | `advanced\play_cn_8x_async.cmd` | `DQ4_ZEROCOPY=0`：perfasync 8x 路径 |
| 8x 深度回退（同步 CPU） | `advanced\play_cn_8x_cpu.cmd` | `DQ4_ZEROCOPY=0` + `DQ4_DS_PRESENT_WORKER=0` |
| 宽屏 | `play_cn_wide4x.cmd` / `play_cn_wide6x.cmd` | wide 帧自动走 CPU scanout（零拷贝不适用于 wide） |

## 4. 已知限制

1. **8x 零拷贝依赖 WGL/驱动**：本机 Intel Arc 实测稳定；其它厂商驱动未实机验证。attach/呈现失败会自动回退 CPU 路径，
   不会黑屏/崩溃（`DQ4_ZEROCOPY=0` 可强制走异步 CPU）。
2. **8x 显存/内存增加**：GPU shared +76–85MB、WS 峰 +~95MB（子窗口 swap chain + 覆盖层），1x/4x/6x 不变。
3. **显示延迟**：异步路径与 FINAL19 相同 +1 帧；零拷贝按 vblank 快照呈现（同为“上一 vblank 状态”，不新增延迟）。
4. **8x 的少数帧仍回 CPU scanout 再上传**：24bit FMV 用 GPU extract 纹理直采（不回读）；480i/交错、legacy savestate、
   wide、present-stage（aspect/filter/scale）、内部/显示后处理帧走 CPU scanout + 一次上传（`cpu_fallback` 计数可查）。
5. **F2 截图** 在 8x 零拷贝下仍为 2048×1920（CPU 帧，实测 PNG 尺寸正确），无 HUD；面板/取名覆盖层截图走原 CPU 合成路径。
6. 低端 iGPU 不保证 4x 锁 60；8x 零拷贝的帧时间余量大于异步 CPU 路径，但显存占用更高。
7. 未做全流程通关长测；门禁为 CN 5/5 + JP title + 各档位功能定向（个人自用验收范围）。

## 5. 回退开关速查

```
DQ4_ZEROCOPY=0            8x 关闭零拷贝 -> perfasync 异步 CPU
DQ4_DS_PRESENT_WORKER=0   关闭 DLL present worker -> 同步 CPU 回读
DQ4_DS_ASYNC_SCANOUT=0    关闭异步 capture（逐帧同步）
DQ4_DS_PBO=0              关闭 Intel PBO 异步下载
DQ4_DS_ASYNC_LATENCY=1..N 调整异步帧延迟（默认 1）
DQ4_DS_UPSCALED_READBACK=0  关闭菜单真高倍回读（FINAL19 既有）
DQ4_DS_VRAM_READ=box      菜单回读回退 box（FINAL19 既有）
```
