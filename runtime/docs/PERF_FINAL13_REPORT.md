# P2 性能优化报告：DQ4 PC 重译版从 .NET Framework 4.8.1 / C# 5 迁移到 .NET 8 x64

日期：2026-12-06（工作区 D:\dq4-kit\dq4-port\pcport，全部产物只在 `build\tmp\perfdotnet\`）
结论：**迁移成功且功能零回归**。同场景同帧下 .NET 8 每帧 CPU 时间降低 24%~37%（固定场景平均 **1.43×**），
CN 5/5 在软件/GL/DS 三种渲染下全部 PASS，291/291 张截图与基线逐字节相同；建议正式采用 .NET 8 + Tiered PGO，
ReadyToRun 仅作启动优化可选项；**NativeAOT 不可行**（WinForms/剪裁 SDK 硬错误 + 本机无 MSVC 链接器）。

## 摘要（8~12 行）

1. 便携 .NET 8 SDK 8.0.428（含 WindowsDesktop 8.0.34）装在 `build\tmp\perfdotnet\dotnet\`，未改系统环境；x64、UseWindowsForms、AllowUnsafeBlocks 全部一次编译通过（0 error）。
2. 源码兼容性极小：**除 csproj 外只需一处运行时修正**——在 Main 最早处注册 `CodePagesEncodingProvider`（供 `Encoding.GetEncoding(936/932)` 的取名/UI 翻译路径）；C#5 旧代码用 C#12 编译器零改动。
3. 功能一致性：CN 验收 5/5 场景 × 软件/GL/DS 三种渲染 = 6 次全 PASS（退出码、结束帧号、无 halt、unimpl=0、字库/文本/存档/地图 ID 全部与基线一致）。
4. 输出一致性：**291/291 张 PNG sha256 完全相同**；15/15 组场景日志逐字节相同（仅替换路径）；churchsave/battle 的 2MB RAM dump 相同。
5. 兼容性抽检 7/7 相同：面板自测 118 PASS/0 FAIL、面板离屏 PNG、取名界面 54 张 PNG、SPU WAV（sha 相同）、存档文件（sha 相同且可双向跨运行时加载）、F5/F9 快存、金手指自测。
6. 性能（3 次交错 A/B 均值，含并发争用）：town 14.78→10.25 ms/帧（−31%），battle 11.03→8.08（−27%），CN 序章 16.56→12.60（−24%），GL 15.59→9.81（−37%），DS 17.95→12.80（−29%），固定场景平均 **1.43×**。
7. 60fps 视角：当前 Framework 版 town 单核占用约 89%（对应用户看到的 80~90%），.NET 8 降到约 62%；DS 模式从 55.7fps 提升到 78.1fps，首次具备 60fps 余量。
8. 启动：加载存档到第 1 帧 .NET 8 CPU 0.265s vs 0.344s（1.30×），wall 0.310s vs 0.397s；内存峰值 WS +9~12MB，但私有提交内存反而 −21~24%（GC 压力不变：gen0/1/2 都是 2/2/2）。
9. PGO 是主要收益来源：关掉 TieredPGO 变慢约 19%，关掉分层编译（tc0）变慢约 30%；ReadyToRun 稳态持平（±2%），启动 CPU −43%（0.328→0.188s），可选。
10. NativeAOT：整包 publish 被 SDK 硬错误阻断（NETSDK1175：WinForms 不支持剪裁/AOT），且本机无 MSVC `link.exe`（连 Hello World AOT 都链接失败）；headless-core AOT PoC 估计 3~5 人日且会失去窗口/面板功能，不建议。
11. 窗口模式两版均正常开关窗、无崩溃、60fps 限帧达标；窗口态整进程 CPU/帧 22.07→19.26ms（−13%）。
12. 全程只写 `build\tmp\perfdotnet\`；live `src`/`build\dq4pc.exe`/侧车/`gpu_ds.dll`/镜像未由本任务改动（注意：并发 agent 在 10:29 另行改 live 并重建了 exe，见 §2.2）。

---

## 0. 结论速览

| 问题 | 结论 |
|---|---|
| 能否迁移到 .NET 8 x64？ | **能**，一次编译通过，运行时仅需 codepage provider 一处修正 |
| CN 5/5（软/GL/DS）是否回归？ | **无回归**，6 次验收全 PASS，291 张截图字节相同 |
| 性能收益 | 帧时间 −24%~−37%，固定场景平均 **1.43×**；启动 1.30× |
| JIT / Tiered PGO | .NET 8 默认即开启；PGO 贡献约 19%，是主要来源 |
| ReadyToRun | 稳态无收益（±2%），启动 −43%；可选 |
| NativeAOT | **不可行**（WinForms+剪裁硬错误、无 MSVC 链接器）；headless PoC 3~5 人日 |

## 1. 目标、范围与约束

- 把 `src\`（39 个 .cs，含 900KB 的 `gen\Recomp.cs`）从 .NET Framework 4.x / C#5 / csc 4.0.30319 迁到 .NET 8 x64。
- 量化：帧时间/CPU 每帧、启动、内存/GC、CN 5/5（软件/GL/DS）、固定场景、截图 diff、DLL/侧车不变。
- 约束：只写 `build\tmp\perfdotnet\`；不改 live src/exe/侧车/D 包；SDK 只装工作目录；`.ps1` 只用 ASCII。
- 非目标：不发布、不改系统环境、不做 live 集成（集成步骤见 §8）。

## 2. 环境与冻结快照

### 2.1 机器 / 运行时

| 项 | 值 |
|---|---|
| CPU / 内存 | Intel Core Ultra 7 155H（16C/22T）/ 31.6 GB |
| OS / GPU | Windows 11 10.0.26300 / Intel Arc（驱动 32.0.101.8991） |
| .NET Framework | 4.8.1（4.8.10008，系统自带） |
| .NET 8 SDK | 8.0.428（便携，`build\tmp\perfdotnet\dotnet\`） |
| .NET 8 运行时 | 8.0.34（随 SDK 一起装在 `perfdotnet\dotnet\shared\`；系统另有 8.0.17） |
| 构建工具 | `C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe`（基线）/ `dotnet` 8.0.428（候选） |

### 2.2 源码快照（重要）

- 10:03:46 冻结 `src\` 到 `build\tmp\perfdotnet\src\`（41 个 .cs + `perfdiag.cs`，源码 64,916 行），
  sha256 清单：`logs\source_snapshot.sha256`。此快照 = 任务开始时 live 源码（当时 live `build\dq4pc.exe` sha256 = `71B48C83…`，与任务书一致）。
- 快照中只做两处**工作副本**改动（live 未改）：
  1. `src\program.cs` 的 `Main` 开头加 2 行：`PerfDiag.Install(); Net8Compat.Init();`
  2. 新增 `perfdiag.cs`（env-gated 退出统计 + codepage 注册；同时编入基线/候选，保证两版代码一致）。
- **并发提醒**：10:29:25–10:29:40 另一个并发 agent 修改了 live `src\core.cs / program.cs / win.cs` 并重建了 live exe
  （现 live exe = `587E457E…`，1,597,952 B）。本 P2 任务的基线与候选都固定在 10:03 快照，
  集成时必须把 csproj 套到**最新 live src** 上并重跑 §7 的门禁。

### 2.3 产物

| 产物 | 文件 | 大小 | sha256 前 16 |
|---|---|---|---|
| Framework 基线（快照 + perfdiag） | `bin\baseline\dq4pc_fx.exe` | 1,598,464 B | `B2FC7EFBE8C505E2` |
| .NET 8 候选（FDD） | `bin\dotnet8\dq4pc_dotnet8.exe` + `.dll` | 151,552 + 1,650,176 B | `59F8D98802121B65` / `D2F30FFC464A4E9D` |
| .NET 8 ReadyToRun 候选（FDD） | `bin\dotnet8-r2r\dq4pc_dotnet8.dll` | 3,547,136 B | `FF11210D448861C1` |
| 原生 GPU 侧车（未改，供 DS） | `bin\native\gpu_ds.dll` | 2,077,696 B | `3C0A1318E54D0C2D` |

> 基线 exe 为“同一快照 + 诊断代码”重建（csc 非确定性，hash 与 live 不同，但源码逐文件一致；行为见 §4 的 291 张截图/日志逐字节比对）。

## 3. 构建迁移

### 3.1 工程与命令

- `Dq4Pc.DotNet8.csproj`：`net8.0-windows`、`UseWindowsForms=true`、`AllowUnsafeBlocks=true`、
  `PlatformTarget=x64`、`OutputType=Exe`、`LangVersion=latest`、`Deterministic=true`、`TieredPGO=true`；
  显式编译 `src\*.cs`、`src\gen\*.cs`、`perfdiag.cs`（不使用默认 glob，避免混入 `.cs.abmerge_bak`）。
- 构建脚本：`build.ps1`（同时构建 Framework 基线与 .NET 8 候选；SDK/NuGet/TEMP 全部指向 perfdotnet 内）。
- 复现：`powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1`（ASCII-only）。

### 3.2 编译结果

| 项 | .NET Framework 基线 | .NET 8 候选 |
|---|---|---|
| 编译器 | csc 4.0.30319（C#5，/optimize+ /unsafe） | Roslyn（SDK 8.0.428） |
| 源码 | 同一 10:03 快照 + perfdiag.cs | 同左 |
| 首次构建耗时 | **0.94 s** | **16.7 s**（含首次 restore；二次 6.5–9.9 s） |
| 警告/错误 | 14 warning（原有 CS0219/CS0420 等） | 首次 609 CA1416 + 1 SYSLIB0050（平台分析器噪声）→ 抑制后 **0 warning / 0 error** |
| 输出 | 1.60 MB 单 exe | 1.65 MB IL dll + 151 KB apphost（FDD） |
| 可重复构建 | csc 输出 hash 不稳定（正常） | `Deterministic=true`，重建 dll/exe hash 完全一致 |

### 3.3 C#5→现代 C# / API 兼容修复清单

实际**没有**语言级不兼容（C#12 编译器直接编译 C#5 代码）。运行时/工程层的全部改动：

1. **csproj**（见上），`NoWarn` 抑制 `CA1416`（目标就是 Windows，平台分析器误报）与 `SYSLIB0050`（旧 FormatterServices API，仅 GL 初始化用）。
2. **CodePages 注册**（唯一功能性运行时修正）：
   `Encoding.GetEncoding(936)`（取名界面 GBK）与 `GetEncoding(932)`（UI 翻译）在 .NET (Core) 默认会抛 `NotSupportedException`；
   在 `Main` 最早处 `Encoding.RegisterProvider(CodePagesEncodingProvider.Instance)`（Framework 版为 no-op）。
   已由取名界面 54 张离屏截图与基线逐字节相同验证。
3. **PerfDiag（仅诊断）**：env `DQ4_PERF_STATS=1` 时在进程退出打印峰值/当前工作集、私有字节、GC 次数、托管堆、总分配字节；
   两个版本都编入，默认零影响。发布集成时应移除。
4. 其它全部“原样通过”：`unsafe`、`fixed`、P/Invoke（user32/gdi32/opengl32/winmm/xinput1_3/1_4/9_1_0/dwmapi/hid/setupapi/kernel32、手工 LoadLibrary 的 `gpu_ds.dll`）、
   `MemoryMappedFile`、反射存档（FieldInfo + MetadataToken）、WinForms（`Form`/`WndProc`/`Timer`/`Application.Run`）、System.Drawing/GDI+、waveOut。
   - 窗口模式**不需要**补 `[STAThread]`（与 Framework 版一样没有；两版行为一致，窗口冒烟通过）。
5. 基线/候选/侧车关系：`build\cntext\cntext_inject.bin`、`fontdb_*.bin`、`gpu_ds.dll`、镜像/BIOS 全部原样使用，**未做任何 ABI/格式改动**。

## 4. 功能一致性验证（全部为本次实测）

### 4.1 CN 5/5 × 三种渲染（canonical `tools\run_cn_accept.ps1` 的 perfdotnet 副本）

| 运行 | 结果 | 总耗时（contended，仅参考） |
|---|---|---|
| fx_soft | **PASS 5/5** | 85.1 s |
| net8_soft | **PASS 5/5** | 59.5 s |
| fx_gl（--gpu-hw） | **PASS 5/5** | 80.9 s |
| net8_gl | **PASS 5/5** | 72.8 s |
| fx_ds（--gpu-ds） | **PASS 5/5** | 96.8 s |
| net8_ds | **PASS 5/5** | 84.7 s |

每个场景的验收项全部一致：exit=0、`[end] frames` 精确相等（10301/8321/8762/8100/10928）、无 `[halt]`、`unimpl=0`、
`cnfont active=1`（21,791 字形）、cntext hits/misses 相同、churchsave 保存数 29/新档 S02/地图 0xEB、battle 地图 0x6C、截图数量相同。
日志：`cn_accept\<runtime>_<renderer>\logs\`，汇总 `cn_accept\accept_matrix_gl_ds.log`、`cn_accept\accept_*.csv`。

### 4.2 像素/状态级 diff（比“能跑”更强的证据）

| 检查 | 结果 |
|---|---|
| 截图 sha256（软化 97 + GL 97 + DS 97） | **291/291 完全相同，0 不同**（`cn_accept\parity_all_20261206.csv`） |
| 场景日志（5 场景 × 3 渲染 = 15 对，规范化路径后） | **15/15 逐字节相同**（含 cycles/irqhist/cnfont/cntext 全部计数） |
| RAM dump（churchsave、battle） | 2/2 sha256 相同（`6273B74D…`、`E31BEB39…`） |

> 结论：.NET 8 版不是“看起来一样”，而是**逐帧仿真结果、渲染输出、文本/字库计数、存档状态全部相同**。

### 4.3 其它兼容性抽检（`compat_checks.ps1`，7/7 相同）

| 检查 | 结果 |
|---|---|
| 设置面板自测 `--panel-selftest` | 两版均 PASS=118 FAIL=0 |
| 面板离屏 PNG `--panel-shot` | 两版 sha 相同 `2730A2DE…` |
| 取名界面 54 张 PNG `--name-input-shot` | 文件集合与全部 sha 相同（GBK 936 + GDI+ 路径） |
| SPU WAV 240 帧 | sha 相同 `446965A2…`，705,640 B |
| 存档文件（第 200 帧） | 两版 state sha 相同 `8D1ADC0E…`；重载 100 帧后 RAM sha 相同 `C4FC8A57…` |
| 跨运行时存档 | fx 存档被 net8 载入、net8 存档被 fx 载入，RAM 均 = `C4FC8A57…` → **双向兼容** |
| 快速存/读档 `--quickstate-test 0` | 两版 FAILS=0，记忆卡文件未被触碰 |
| 金手指自测 `--cheat-test` | 两版 exit=0 |

### 4.4 窗口模式冒烟（`--window`，自动关窗 8 s）

- fx：exit=0，窗口正常打开/关闭，472 帧，fps=60.0，avg=16.95 ms，p95=19.63 ms，max=115.4 ms，drops=4，无崩溃/无例外。
- net8：exit=0，窗口正常打开/关闭，465 帧，fps=60.0，avg=17.23 ms，p95=16.67 ms，max=86.8 ms，drops=9，无崩溃/无例外。
- 另测窗口态整进程 CPU/帧（6 s、同一 town 场景）：**22.07 ms → 19.26 ms（−12.7%）**，两版都稳定在 60fps 限帧。
- 说明：窗口测试在并发负载下采集，drops 差异（4 vs 9）在噪声范围；两版均达标。完整交互（F1/F2/F3/F4/F5/F9/F10/F11、手柄、IME）仍需人工 QA（§7）。

## 5. 性能基准

### 5.1 方法

- headless（无 `--window`）下运行时不做 60fps 限帧，CPU 即真实算力；用 `System.Diagnostics.Process.TotalProcessorTime`
  测**进程 CPU 时间**（不受 wall 调度抖动影响），`[end] frames` 校验帧数，`ps/frame = CPU秒 × 1000 / 实际运行帧数`。
- 同一状态文件、同一 CLI、同一帧数、同一配置（`--no-config`）；fx/net8 **在每个场景内交错执行**，3 次重复取均值。
- 环境有并发干扰（同期其它 agent 在跑 5 个 dq4pc 进程/GPU 测试，系统负载一度 57%）：绝对值有 ±10~20% 波动，
  但交错 A/B 的比例稳定；严格对外引用前建议空闲机复测一次（`bench.ps1 -Phase core -Reps 5`）。
- 原始数据：`bench\perf_20261206_101626.csv`、`bench\perf_core_corrected.csv`、`bench\perf_20261206_102226.csv`、`bench\perf_20261206_102902.csv`；
  汇总：`bench\core_speedup.csv`、`bench\summary_core_corrected.csv`、`bench\summary_jit.csv`。

### 5.2 主结果（3 次均值；ms/帧 为进程 CPU 时间）

| 场景（1500/400/300 帧） | Framework ms/帧 | .NET 8 ms/帧 | 帧时间变化 | 加速比 |
|---|---:|---:|---:|---:|
| startup（加载存档→第 1 帧，CPU 秒） | 0.344 s | 0.265 s | −23% | **1.30×** |
| town300（城镇，软件渲染） | 15.434 | 10.417 | −32.5% | 1.48× |
| town1500（城镇长跑，软件） | 14.781 | 10.246 | −30.7% | 1.44× |
| battle1500（战斗→胜利→世界地图） | 11.027 | 8.084 | −26.7% | 1.36× |
| cn_prologue400（CN 文本/字库热路径） | 16.562 | 12.604 | −23.9% | 1.31× |
| gl_town300（--gpu-hw OpenGL） | 15.590 | 9.810 | −37.1% | 1.59× |
| ds_town300（--gpu-ds DuckStation GPU） | 17.951 | 12.795 | −28.7% | 1.40× |

- 6 个固定场景（不含 startup）平均加速 **1.43×**；帧时间降低 24%~37%。
- 折算无头吞吐：town 67.7→97.6 fps；battle 90.7→123.7 fps；GL 64.1→101.9 fps；DS 55.7→78.1 fps。
- **对用户“单核 80–90%”的解释**：town 软件渲染下 Framework 每帧 14.78 ms，60fps 预算 16.67 ms → 单核占用 ≈ **89%**；
  .NET 8 为 10.25 ms → ≈ **62%**。DS 模式 Framework 只有 55.7fps（达不到 60），.NET 8 达 78.1fps，首次有 60fps 余量。
- CN 验收整轮 wall（非纯性能，含截图/RAM/IO，且高争用）：soft 85.1→59.5 s（−30%）、GL 80.9→72.8 s（−10%）、DS 96.8→84.7 s（−12.5%）。

### 5.3 启动时间

| 指标（加载 state_town1 → 跑 1 帧） | Framework | .NET 8 | 变化 |
|---|---:|---:|---:|
| wall（进程起止） | 0.397 s | 0.310 s | −22% |
| 进程 CPU | 0.344 s | 0.265 s | −23% |
| ReadyToRun 版进程 CPU | — | **0.188 s** | 比 .NET 8 默认再 −43% |

### 5.4 内存 / GC（perfdiag，均值）

| 场景 | 峰值 WS fx→net8 | 私有提交 fx→net8 | GC gen0/1/2（两版相同） | 托管堆 | 总分配（net8） |
|---|---:|---:|---:|---:|---:|
| town1500 | 41.9→53.5 MB | 45.7→35.1 MB | 2/2/2 | ~18 MB | ~22 MB |
| battle1500 | 41.9→53.9 MB | 45.9→35.5 MB | 2/2/2 | ~18 MB | ~22 MB |
| cn_prologue400 | 46.9→58.1 MB | 48.6→39.2 MB | 2/2/2 | ~22 MB | ~26 MB |
| gl_town300 | 132.7→146.9 MB | 130.2→120.9 MB | 2/2/2 | ~24 MB | ~28 MB |
| ds_town300 | 185.3→197.4 MB | 202.6→193.9 MB | 2/2/2 | ~18 MB | ~22 MB |

解读：.NET 8 工作集高 9~12 MB（runtime/托管堆保留），但**私有提交反而低 9~11 MB**，GC 次数完全相同、
分配总量很小（~22 MB，绝大部分发生在启动；仿真主循环基本不分配）。不存在 GC 压力回归。

### 5.5 JIT / Tiered PGO / ReadyToRun 归因

- 同一时间窗（2 次均值，contended）town1500：net8 默认 13.10 ms/帧；`DOTNET_TieredPGO=0` 16.13（+23% 时间）；
  `DOTNET_TieredCompilation=0` 17.08（+30%）。→ **收益主要来自 .NET 8 的 Tiered JIT + 动态 PGO**，
  关掉 PGO 会丢掉约 1/5；完全不做分层（一次性全优化 JIT）反而更差（JIT 时间计入 + 无 PGO 反馈）。
- ReadyToRun（`publish_r2r.ps1`，FDD，dll 1.65→3.55 MB），3 次交错 A/B：
  town1500 12.20→12.49 ms/帧（R2R 略慢 2.4%），battle1500 9.31→9.17（R2R 略快 1.5%）→ **稳态在噪声内持平**；
  启动 CPU 0.328→0.188 s、wall 0.372→0.242 s（−35%），峰值 WS 53.7→50.9 MB。
- 结论：**默认 .NET 8（TieredPGO）就是最佳稳态配置**；只有在意“冷启动/首帧”的场景才加 R2R（可随时用 `publish_r2r.ps1` 生成）。

## 6. NativeAOT 评估（不可行，附最小 PoC 方案）

实测证据（`publish_aot_probe.ps1`、`logs\publish_aot.log`、`logs\aot_smoke.log`）：

1. 整包 `PublishAot=true` 直接失败：
   `error NETSDK1175: 启用剪裁时，不支持或不推荐使用 Windows 窗体`（PublishAot 隐含 trim；WinForms/WPF 官方不支持 AOT）。
2. 本机没有 MSVC C++ Build Tools：`link.exe` 不在 PATH，vswhere/VS 目录均不存在；
   连最小 HelloWorld AOT 都失败：`error : Platform linker not found. Ensure you have ... Desktop Development for C++ workload`。
3. 即使补上工具链，窗口/面板/取名 UI 都无法进 AOT；此外本工程还有两个 AOT 阻力点：
   - `savestate.cs` 用 `FieldInfo` 反射 + `MetadataToken` 排序（NativeAOT 下 MetadataToken 不可用，改为名字排序会改变存档字节布局，破坏与现有存档/启动快照的兼容）；
   - `gpu.cs / gpu_hw.cs / settings.cs / win.cs / nameinput.cs` 依赖 System.Drawing/GDI+（截图/VRAM 导出/面板绘制），AOT 支持未经验证，需要改成自绘 PNG。

**headless-core AOT PoC 工作量估计（若将来一定要做）**：拆 `settings.cs`（Settings 与 WinForms 面板分离）、
`#if DQ4_HEADLESS` 条件编译 `win.cs/nameinput.cs` 并给 program.cs 的窗口/面板/取名入口做桩（约 3 个文件、7,000+ 行中涉及 UI 的部分）、
替换 System.Drawing 截图路径、给反射存档加 AOT 元数据根/改排序并接受存档格式变化、安装 VS C++ 工具链（2~5 GB）：
**约 3~5 人日**，换来的是**失去窗口/面板/取名 UI** 且稳态收益不确定（PGO 已拿到 1.4×）。
**建议：本阶段不做 AOT。**

## 7. 风险、限制与“不能迁移/需注意”的点

1. **基准争用**：测试期间并发 agent 在跑 GPU/CPU 基准（最多 5 个 dq4pc 实例，负载 57%）。已用交错 A/B + 3 次均值压制，
   但绝对值仍有 ±10~20% 波动；对外引用前应在空闲机复测（命令见 §9）。
2. **部署形态**：当前候选是 framework-dependent，目标机需装 **.NET 8 Desktop Runtime (x64)**；
   若不想加前置依赖，可 `dotnet publish -c Release -r win-x64 --self-contained true`（体积约 150~200 MB，未在本次范围内做）。
3. **live 代码仍在变动**：10:29 另一 agent 改了 `core.cs/program.cs/win.cs` 并重建 live exe（`71B48C83…`→`587E457E…`）。
   本报告数字对应 10:03 冻结快照；集成时必须把 csproj 套到最新源码重跑全部门禁。
4. **WinForms/Win32 交互未全量验证**：冒烟覆盖开关窗、渲染、60fps 限帧、无崩溃；F1 缩放/F2 截图/F3 快进/F4 暂停/F5·F9 即时存档/
   F11 全屏/设置面板（F10）/XInput/IME/多显示器 DPI 仍需人工过一遍。系统 `SetProcessDPIAware()` 路径两版相同，
   但 .NET 8 WinForms 的默认 DPI/主题行为建议在 125%/150% 缩放下人工确认。
5. **编码**：`Encoding.GetEncoding(936/932)` 必须依赖 §3.3 的 provider 注册；若忘记注册，取名/部分 UI 翻译会异常（CN 主线不受影响，
   CN 验收已 6 次 PASS 验证）。代码中没有 `Encoding.Default` 依赖（已 grep 确认）。
6. **存档/启动快照**：格式与字节布局两版完全相同（`DQ4SAVE` v1，按字段名读写），且双向跨运行时加载验证通过；
   但存档仍与镜像/RAM 状态绑定，不要跨版本/跨模式混用（原有约束不变）。
7. **原生侧车**：`gpu_ds.dll` 无需重编译（x64 原生），C# 侧 LoadLibrary/GetProcAddress + 委托回调在 .NET 8 工作正常（DS 5/5 PASS 验证）。
   GL 路径同样无需改动。
8. **AOT 不可行**（见 §6）；WinForms 也意味着不能换成 `net8.0` 纯 console + `PublishTrimmed` 交付。

## 8. 正式迁移步骤（建议落地清单）

1. **工程**：把 `Dq4Pc.DotNet8.csproj`（本目录版本）纳入仓库，或改造现有 `build\build.ps1` 增加 `-Net8` 分支；
   编译项 = `src\*.cs` + `src\gen\*.cs`（不包含 `*.abmerge_bak`）。
2. **运行时代码**：在 `Program.Main` 最前面加
   `try { Encoding.RegisterProvider(CodePagesEncodingProvider.Instance); } catch {}`（.NET Framework 编不过时可加 `#if NET8_0_OR_GREATER`）。
   其余源码零改动。
3. **移除诊断代码**：不要把 `perfdiag.cs` / `PerfDiag.Install()` 带进发布；它们只是本次测量工具。
4. **构建/发布**：`dotnet build -c Release -o <dir>` 产出 `dq4pc.exe + dq4pc.dll + deps.json + runtimeconfig.json` 四个文件（需同目录）；
   目标机装 .NET 8 Desktop Runtime，或改 self-contained 发布。可选 R2R：`publish_r2r.ps1`（-100ms 级启动）。
5. **门禁（必须全绿才可替换 live exe）**：
   a) CN 5/5 × {软, GL, DS} 6 次全 PASS（`accept_matrix.ps1 -Runtimes fx,net8 -Renderers soft,gl,ds`）；
   b) 291 张截图 sha 与 Framework 基线一致（`cn_accept\parity_all_*.csv` 全 0 diff）；
   c) 窗口冒烟（`window_smoke.ps1`）+ 人工热键/面板/手柄 QA；
   d) 取名界面/面板离屏截图、WAV、即时存档、跨版本存档加载（`compat_checks.ps1`）。
6. **切换与回滚**：保留旧 `build\dq4pc.exe`；先以 `play_cn_dotnet8.cmd`（新 exe 路径）灰度，确认后再改默认启动器；
   旧 exe 不动即可秒回滚（配置/存档/侧车完全共用）。
7. **版本锁定**：记录 SDK 8.0.4xx / Desktop Runtime 8.0.x；本报告实测运行时为 8.0.34（系统另有 8.0.17，同属 8.0 LTS）。

## 9. 产物与复现

目录：`D:\dq4-kit\dq4-port\pcport\build\tmp\perfdotnet\`

| 路径 | 内容 |
|---|---|
| `Dq4Pc.DotNet8.csproj` / `build.ps1` / `publish_r2r.ps1` / `publish_aot_probe.ps1` | 构建与发布 |
| `src\` + `perfdiag.cs` | 冻结快照（含 2 行 patch；live 未改） |
| `bin\baseline\`、`bin\dotnet8\`、`bin\dotnet8-r2r\`、`bin\native\` | 基线/候选/R2R/侧车副本 |
| `bench.ps1` + `bench\` | 性能基准（core/jit/r2r；CSV/JSON/日志） |
| `accept_matrix.ps1` + `tools\run_cn_accept.ps1` + `cn_accept\` | CN 5/5 × 软/GL/DS 验收与像素 diff |
| `compat_checks.ps1` + `compat\` | 面板/取名/WAV/存档互载/自测 |
| `window_smoke.ps1` + `window\` | 窗口冒烟与 60fps/pacing 数据 |
| `aot_smoke\`、`logs\publish_aot.log`、`logs\aot_smoke.log` | NativeAOT 失败证据 |
| `logs\source_snapshot.sha256` | 10:03 冻结源码清单 |

复现命令（在 perfdotnet 目录，Windows PowerShell）：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File bench.ps1 -Phase core -Reps 3
powershell -NoProfile -ExecutionPolicy Bypass -File bench.ps1 -Phase jit  -Reps 2
powershell -NoProfile -ExecutionPolicy Bypass -File bench.ps1 -Phase r2r  -Reps 3
powershell -NoProfile -ExecutionPolicy Bypass -File accept_matrix.ps1 -Runtimes fx,net8 -Renderers soft,gl,ds
powershell -NoProfile -ExecutionPolicy Bypass -File compat_checks.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File window_smoke.ps1 -AutoCloseMs 8000
```

## 10. 对“数字可信度”的声明

- 所有性能数字来自 `TotalProcessorTime`（进程 CPU 时间）而非 wall；headless 模式无 60fps 限帧。
- 采样期间机器有其它 agent 的并发基准（已记录），因此：**加速比可信（同场景交错、多次、同一状态）**，
  绝对 ms/帧 与验收 wall 可能偏高 10~20%。报告已按此保守口径给出。
- 功能结论（CN 5/5、291 张截图 sha、日志/RAM 逐字节、跨运行时存档）是**确定性对比**，不受并发影响。

---

# 11. 集成候选（self-contained .NET 8，2026-12-06 10:47 最新 live src 基线）

## 11.1 源码基线与合并内容

- 冻结快照：10:47 的 live `src\`（live exe = **`F7B0E20A…`**，10:41:17 构建，含 10:29 状态读档 recomp 修复 + 10:41 core.cs KUSEG/物理地址修复；`core.cs` 10:41、`program.cs`/`win.cs` 10:29）。
- 集成快照 `src_int\` = 上述 live 源码 **+** perfgpu 的 4 文件 2x-scanout C# 补丁（`program.cs`/`win.cs`/`gpu.cs`/`gpu_ds.cs`，默认 `--gpu-ds-scanout 1` 即原行为）
  **+** 本次诊断代码（`PerfDiag`/codepage shim）。状态修复和 10:41 core 修复已包含；清单 `logs\source_snapshot_integration.sha256`（41 个 .cs）。
- 与当前 live 的行为等价性：集成源码构建的 Framework 基线 `bin\baseline_int\dq4pc_fx_int.exe`（`B82BEE72…`）与
  当前 live exe（`F7B0E20A…`）在 CN 5/5 软渲染下 **97/97 截图 sha 相同**、RAM dump 相同、savestate 文件 sha 相同。
- ⚠ live 仍在变动：本快照后如 live 再变，按 §11.7 重套即可；`--gpu-ds-scanout` 目前只在 perfdotnet 的工作副本里，lead 决定采用后需把 perfgpu C# 补丁合入 live。

## 11.2 发布形态与产物（全部在 perfdotnet 内，不发布）

| 形态 | 文件 | 大小 | sha256 | 说明 |
|---|---|---|---|---|
| **单文件 self-contained + ReadyToRun（推荐）** | `bin\sc-single-r2r\dq4pc_int8.exe` | **164,870,232 B (157.2 MB)** | `F4736BC82AC96594C5DBE58567019CFD8E214F3784A756A6CD68E35F3D69BEE8` | 1 个 exe，目标机无需 .NET 8；启动最快 |
| 单文件 self-contained | `bin\sc-single\dq4pc_int8.exe` | 146,675,940 B (139.9 MB) | `146BD3820FBE87442E36FACCAF2740831509120354F1B4CA252DEA9DCB3D78BC` | 体积小 17 MB，启动 CPU 比 R2R 高 ~40% |
| 目录 self-contained（备用） | `bin\sc-dir\`（242 files） | 146.1 MB | exe `B52BFADC…` | 启动与单文件相当，但文件多、易被误删 |
| Framework-dependent（开发用） | `bin\dotnet8-int\dq4pc_int8.exe` + `.dll` | 151,552 + 1,651,712 B | `B52BFADC…` / `959FF162DA00517692D8849AFE4524BA98011E708660B9F0545D2F27B91BC670` | 需 .NET 8 Desktop Runtime |
| 同源 Framework 基线（对照） | `bin\baseline_int\dq4pc_fx_int.exe` | 1,600,000 B | `B82BEE72FD481D6438920563A4580C4B3810DEECE934BF26DD2F39EAA6A20177` | 验收/性能对照 |

发布耗时：sc-dir 5.0 s，sc-single 5.7 s，sc-single-r2r 29.6 s（SDK/NuGet 缓存命中后）。

## 11.3 启动时间（加载 state_town1 → 跑 1 帧；5 次，min/mean）

| 形态 | wall mean / min | CPU mean / min |
|---|---:|---:|
| Framework-dependent | 0.202 / 0.194 s | 0.178 / 0.141 s |
| self-contained 目录 | 0.224 / 0.199 s | 0.194 / 0.172 s |
| self-contained 单文件 | 0.268 / 0.244 s | 0.216 / 0.188 s |
| **self-contained 单文件 + R2R** | **0.176 / 0.163 s** | **0.131 / 0.125 s** |
| 单文件 + R2R 冷启动（全新解压目录） | 0.269 s | 0.188 s |

结论：单文件首次解压的一次性成本约 +30 ms；R2R 把启动 CPU 从 0.216 s 降到 0.131 s（−39%），
**推荐单文件 + R2R**。相对 Framework 基线（0.307 s CPU）启动 1.43×。

## 11.4 CN 5/5 / 功能冒烟（最终单文件候选，`bin\sc-single`）

| 运行 | 结果 | 耗时 |
|---|---|---|
| CN soft（--gpu-hw 之外默认软渲染） | **PASS 5/5** | 37.1 s |
| CN GL（--gpu-hw） | **PASS 5/5** | 43.1 s |
| CN DS（live `gpu_ds.dll` `3C0A1318…`，1x） | **PASS 5/5** | 52.9 s |
| CN DS + `--gpu-ds-scanout 2`（perfgpu DLL `4761808D…`） | **PASS 5/5** | 55.3 s |

- 退出码/结束帧(10301/8321/8762/8100/10928)/no halt/unimpl=0/字库/文本/存档/地图 ID 全部与同源 Framework 基线一致。
- scanout2：97 张截图里 **92 张 512x480**、5 张 256x240（起始帧/回退帧），GIF/日志 `[gpu-ds-scanout] 2x true upscaled scanout requested`。
- **与同源 Framework 基线（live 同源代码）对比：97/97 截图 sha256 完全一致，churchsave/battle RAM dump 完全一致，
  savestate 文件 sha256 完全一致（`6C4ECB48…`）**；当前 live exe 也能直接加载 .NET 8 候选生成的 savestate（recompEnabled=True）。
- 面板：`--panel-selftest` PASS=118/0；`--panel-shot` sha `2730A2DE…` 与 P2 基线相同；取名界面 54 张 PNG 与 P2 基线逐同名同 sha。
- 窗口（单文件）：F2 截图 256x240 ✓、F5 即时存档 slot0.bin ✓、F9 读档（`[state] loaded` 第 2 次）✓、正常开关窗、无崩溃；
  pacing avg 16.82 ms / p95 16.72 ms / drops 9（约 9 s 窗口）。DS+scanout2 窗口：F2 **512x480**、F5/F9 正常、exit 0。
- **与 FINAL12 参考的差异（重要）**：候选 soft 相对 `lead\final12_sw_shots` 为 **11 同 / 86 不同**
  （prologue 4/4、church 3/10、menu 0/20、churchsave 3/28、battle 1/24；GL 同为 11/86，DS 10/87）。
  **当前 live Framework exe 对 FINAL12 的差异完全相同（11/86，逐场景一致）** → 差异来自 FINAL12 之后
  live 合入的“状态读档 recomp 引擎修复”（10:29/10:41），不是 .NET 8 迁移；固定帧画面变了但结束帧/计数器一致。
  因此本候选的验收基线应采用“同源 live Framework exe”，FINAL12 截图不再适合作为该源码的逐字节基线。

## 11.5 最新 src 上的性能复测（3 次交错均值，FX_int vs .NET8 FDD，同场景同帧）

| 场景 | Framework ms/帧 | .NET 8 ms/帧 | 帧时间变化 | 加速比 |
|---|---:|---:|---:|---:|
| startup（CPU 秒） | 0.307 s | 0.214 s | −30% | 1.43× |
| town1500 | 11.507 | 7.754 | −33% | **1.48×** |
| battle1500 | 8.438 | 5.740 | −32% | 1.47× |
| cn_prologue400 | 12.253 | 8.581 | −30% | 1.43× |
| gl_town300 | 11.250 | 7.813 | −31% | 1.44× |
| ds_town300 | 13.628 | 10.503 | −23% | 1.30× |

固定场景平均 **1.42×**（与 P2 首轮 1.43× 一致）。内存：峰值 WS 41.9→53.5 MB（软件）/131.9→147.1（GL）/185.1→197.4（DS），
GC gen0/1/2 两版都是 2/2/2（无 GC 压力回归）。60fps 预算下 town 单核占用由 69% 降到 47%。

## 11.6 D 包集成步骤（摘要；完整版见 `deploy\DEPLOY_D.md`）

1. `<pkg>\build\dotnet8\` 放 `dq4pc_int8.exe`（推荐 R2R 单文件）+ `gpu_ds.dll`；其余侧车/字库/镜像/存档全部原样。
2. 新增 `play_cn_dotnet8.cmd` / `play_dotnet8.cmd`（样例在 `deploy\`），核心是
   `set EXE=%~dp0build\dotnet8\dq4pc_int8.exe`，**不存在则回退** `build\dq4pc.exe`；可选 `play_cn_dotnet8_ds2.cmd`（DS+2x）。
3. **不替换** `build\dq4pc.exe`、不改 `play.cmd`/`play_cn.cmd`、不改 sidecar/DLL/镜像 → 秒级回滚。
4. 合入后跑 §11.4 的闸门（CN 5/5×3、同源 Framework 逐字节对比、窗口/面板/取名/F5F9、可选 2x）；
   `--gpu-ds-scanout` 需要先把 perfgpu C# 补丁合入 live（或仅在该候选 exe 内保留）。
5. 注意 live 是移动目标：本次快照 live exe `F7B0E20A…`（10:41）；若有更新，按本流程重套 csproj/补丁并复测。

## 11.7 复现命令（集成）

```powershell
# 以 perfdotnet 为工作目录；live src 快照 + perfgpu scanout 补丁 + perfdiag 已就位（src_int）
dotnet publish Dq4Pc.Int8.csproj -c Release -r win-x64 --self-contained true `
  -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true `
  -p:EnableCompressionInSingleFile=false -p:PublishReadyToRun=true -o bin\sc-single-r2r
powershell -NoProfile -ExecutionPolicy Bypass -File run_int_accept.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File compare_final12.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File window_hotkeys.ps1 -Tag final_soft
powershell -NoProfile -ExecutionPolicy Bypass -File window_hotkeys.ps1 -Tag final_ds2 -Ds -Scanout2 `
  -GpuDsDll D:\dq4-kit\dq4-port\pcport\build\tmp\perfgpu\dll\bin\gpu_ds.dll
powershell -NoProfile -ExecutionPolicy Bypass -File bench.ps1 -Phase core -Reps 3 `
  -FxExe bin\baseline_int\dq4pc_fx_int.exe -Net8Exe bin\dotnet8-int\dq4pc_int8.exe `
  -OnlyScenarios startup,town1500,battle1500,cn_prologue400,gl_town300,ds_town300
```
---

# 12. 性能补丁集成候选（.NET8 + state recomp + memory + pipeline + lazyvram + perfcpu）

## 12.1 集成内容与开关（按 lead 指定顺序）

基线：10:47 冻结的 live src（live exe **`F7B0E20A…`**，含 10:29 状态读档 recomp 修复 + 10:41 core KUSEG 修复），
补丁应用记录 `logs\patch_apply_report2.txt`；集成快照 `src_final\`（清单 `logs\source_snapshot_final.sha256`）。

| 补丁 | 结果 | 默认/回退开关 |
|---|---|---|
| perfmemory `perfmemory_opt.patch` | 26/28 hunk（font_service 1、gpu 1 待处理，均非编译依赖） | 默认生效；无运行期开关（回退=去补丁重编） |
| perfpipeline `patches\`（p3pipe.cs + audio/spu/win/savestate/discimg/core） | p3pipe.cs 448 行新文件 + 49/49 hunk；core 的 DeviceTick 计时段已合；**core 里“删除 ResyncEngineAfterStateLoad”的 hunk 故意跳过**（保留 10:41 状态修复） | **默认 `DQ4_PIPE` ON**（本集成改过默认）；`DQ4_PIPE_LEGACY=1` 或 `DQ4_PIPE=0` 回退单线程；分项 `DQ4_PIPE_AUDIO/PRESENT/INPUT` |
| perfpresent `csharp_runtime.patch`（跳过 PBO） | 15/16 文件段：f2menu12/font1atlas/gpu/gpu_ds/program/perfdbg.cs 全合；**win.cs 的 8 个 hunk 列为 pending**（与 pipeline 的 win.cs 呈现线程改动重叠） | lazy VRAM 默认关：`DQ4_DS_LAZYVRAM=1` 开启（C# 与 DLL 同 env）；回退=不设 env |
| perfpresent DLL | 使用 `build\tmp\perfpresent\bin\gpu_ds.dll`（`04AF9D12…`, 2,078,208 B），未在本次重编 | DLL 侧同样读 `DQ4_DS_LAZYVRAM` |
| perfcpu `patch_candidate.diff` | **17/17 hunk**（core/interp/recomp_runtime/ws） | 优化默认生效；诊断记录仅 `--trace/--verbose` 时开启；回退=去补丁重编 |

说明：`win.cs` pending 的 8 个 hunk 是 perfpresent 的“窗口呈现/帧耗时诊断”接线；pipeline 已提供自己的呈现线程路径，
lazy VRAM 的真正生效点（font1atlas/f2menu12/gpu/gpu_ds 的 EnsureVramRect/ForceVramPull）已全部合入，故功能/画面验证通过。
perfpipeline 的 core hunk 若照原样会删掉 10:41 的状态修复，因此只取计时段。

## 12.2 产物（self-contained，目标机无需 .NET8）

| 形态 | 文件 | 大小 | sha256 |
|---|---|---|---|
| **单文件 + R2R（推荐）** | `bin\sc-final-r2r\dq4pc_final8.exe` | **164,931,686 B (157.3 MB)** | `C2B6F9714DD2404B7E6F6A7AF22AE5031A30E7A9183C3E0715D6E744459595AF` |
| 单文件（无 R2R） | `bin\sc-final\dq4pc_final8.exe` | 146,696,432 B (139.9 MB) | `7D9F0010A67DB1521E5567982CBA108BEA759320D18EF77C1175214DB731C60E` |
| FDD（开发对照） | `bin\dotnet8-final\dq4pc_final8.exe`+`.dll` | 151,552 + 1,671,168 B | `FC1313E5793515323D0A89C03F8AE5C8A61FA4051A473B23169F2D61D25EC366` / `21A44F34B34FDAF9EDAD3BE23CA70B4165C3F418530E380727B0DF30640FAD57` |
| 同源 Framework 基线 | `bin\baseline_final\dq4pc_fx_final.exe` | 1,619,968 B | `B7A714A21FD3A287347FF3075E6C7F58610575B83D63CEB85239B92A415A3F85` |

启动时间（load state→1 帧，5 次 min/mean）：Framework 0.250/0.237 s；FDD 0.164/0.153 s；
单文件 0.191/0.169 s（首跑解压均值偏高）；**单文件+R2R 0.135/0.097 s**（冷启动 0.157/0.109 s）→ R2R 单文件启动比 Framework 快 ~1.8×。

## 12.3 CN 5/5 / byte-parity（最终 self-contained 候选）

| 运行 | 结果 | 耗时 |
|---|---|---|
| soft（pipeline 默认 ON） | **PASS 5/5** | 30.1 s |
| soft（`DQ4_PIPE_LEGACY=1`） | **PASS 5/5** | 29.5 s |
| GL（--gpu-hw） | **PASS 5/5** | 33.6 s |
| DS（live `gpu_ds.dll` 1x） | **PASS 5/5** | 45.7 s |
| DS lazy（perfpresent DLL + `DQ4_DS_LAZYVRAM=1`） | **PASS 5/5** | 45.2 s |
| 同源 Framework 基线 soft | **PASS 5/5** | 40.5 s |

- 候选（pipeline 默认与 LEGACY）vs 同源 Framework：**97/97 截图 sha256 相同**，churchsave/battle RAM dump 相同，
  `[dev] cntext` 计数逐场景相同，savestate 文件 sha 相同（`3AF2F43C…`, 4,420,439 B）且可双向加载。
- WAV（240 帧）：候选默认/LEGACY 与 Framework **sha 相同**（`AE55EC19…`, 705,640 B）。
- DS lazy 验证：**97/97 截图与 DS 1x 相同**；church 场景 VRAM 读回从 `817,079,296` 降到 `62,125,056` 字节（**−92.4%**），
  既证明 lazy 生效又证明画面/字体无差异；`[dev] cntext miss` 与基线一致。
- 窗口（单文件 R2R）：默认与 LEGACY 均 exit=0、F2 截图 2×256x240、F5 存档 slot0.bin、F9 读档、60fps 限帧
  （avg 16.8 ms / p95 19.2 ms 与 16.7 ms）、无崩溃。

## 12.4 性能复测（最新 src + 全部补丁，3 次交错均值，headless）

| 场景 | Framework(同源) ms/帧 | .NET8 ms/帧 | 变化 | 加速 |
|---|---:|---:|---:|---:|
| startup（CPU 秒） | 0.266 s | 0.188 s | −29% | 1.41× |
| town1500 | 10.302 | 6.899 | −33% | **1.49×** |
| battle1500 | 7.559 | 5.403 | −29% | 1.40× |
| cn_prologue400 | 11.654 | 8.086 | −31% | 1.44× |
| gl_town300 | 10.590 | 7.379 | −30% | 1.44× |
| ds_town300 | 12.795 | 10.035 | −22% | 1.28× |

固定场景平均 **1.41×**（这是“补丁相同、只换运行时”的净收益）。补丁本身在 Framework 上的收益（对比 12.0 之前的最新 src 基线）：
town −10.5%、battle −10.4%、CN −4.9%、GL −5.9%、DS −6.1%。
**端到端**（当前 live Framework exe → 最终 .NET8+补丁）：town 11.51→6.90（1.67×）、battle 8.44→5.40（1.56×）、
CN 12.25→8.09（1.52×）、GL 11.25→7.38（1.52×）、DS 13.63→10.04（1.36×），固定场景平均约 **1.53×**（跨轮对照，±10~20% 争用误差）。
内存/GC：WS 41.9→53.5 MB（软件）/132.6→147.2（GL）/185→197.5（DS）；GC gen0/1/2 两版均 2/2/2，无 GC 压力回归。

## 12.5 打开/回退方式

- 运行时：默认直接运行即可（pipeline 默认 ON、perfcpu/perfmemory/lazy 默认关）；**回退单线程**：`set DQ4_PIPE_LEGACY=1`。
- lazy VRAM：`set DQ4_DS_LAZYVRAM=1`（需 perfpresent 04AF9D12 DLL；画面/字体已验证与 1x 一致）。
- 若某补丁需要整体回退：从 `src_final` 去掉对应文件补丁重编（各补丁均独立；perfpipeline 回退优先用 `DQ4_PIPE_LEGACY` 而非重编）。
- 已知 pending：perfpresent win.cs 8 hunk（窗口呈现/耗时诊断）、perfmemory font_service/gpu 各 1 hunk（分配优化，无编译/功能影响）；不影响本轮 CN/窗口/DS lazy 验收。

## 12.6 D 包集成（在 §11.6 基础上更新）

- `build\dotnet8\dq4pc_final8.exe`（推荐用 `sc-final-r2r` 单文件 R2R 版）+ `build\dotnet8\gpu_ds.dll`
  （1x 用 live `3C0A1318…`；lazy 实验用 `04AF9D12…` 时可命名 `gpu_ds_lazy.dll` 并在启动器用 `--gpu-ds-dll` 指定）。
- 启动器样例已更新为 `dq4pc_final8.exe`：`deploy\play_cn_dotnet8.cmd` / `play_dotnet8.cmd` / `play_cn_dotnet8_ds2.cmd`；
  保留 `build\dq4pc.exe` 回退，关闭窗口/删除 `build\dotnet8\` 即可回滚。
- 新增 env 选项写进启动器注释：`DQ4_PIPE_LEGACY=1`（回退单线程）、`DQ4_DS_LAZYVRAM=1`（DS lazy）、2x scanout 仍属 perfgpu 后续单独评估（本候选**未合入** scanout）。

复现：`powershell -File run_final_accept.ps1`（6 组合）、`bench.ps1 -Phase core -OnlyScenarios ... -FxExe bin\baseline_final\... -Net8Exe bin\dotnet8-final\...`；
自包含发布：`dotnet publish Dq4Pc.Final8.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=false -p:PublishReadyToRun=true -o bin\sc-final-r2r`。