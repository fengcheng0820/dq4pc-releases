# P0 GL4x 窗口 0xC0000005 修复报告（p0-gl4x-av）

- 日期：2026-12-08
- 基座：`textfix-merge` 最终包 = FINAL M2+M3+M4 + 文本修复候选
  - `dq4pc.exe` sha256 `5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3`（166,008,934 B）
  - 源码 `build\tmp\textfix-merge\merged\src`
- 候选：`deliver\dq4pc.exe` sha256 **`1C67DDFA1D92272F73BFDA6E64B0D444A6C6855B354DB1A80DD8202A65F3FEBA`**（166,008,934 B）
- 结论：**GL 4x 窗口路径不再 0xC0000005**；headless GL4x、GL1x、DS1x/4x/8x、CN 5/5、JP、F5/F9+双卡均无回归；
  headless GL1x/GL4x 与基座 exe **逐像素一致（8 个对照用例全部 sha256 相同）**。改动仅 4 个显示侧源文件，不涉及数据/启动器/宽屏逻辑。

---

## 1. 现象与复现

### 1.1 触发（修复前，两版基线均崩）

窗口模式 + GL 硬件渲染 + 输出放大 4x（`--gpu-hw --gpu-hw-res 4 --window`）在**首帧**崩溃：

```
exit code: -1073741819 (0xC0000005)
stderr: Fatal error. System.AccessViolationException: Attempted to read or write protected memory.
   at Dq4Pc.GpuHw.ExpandDisplay(Byte*, Int32 ByRef, Int32 ByRef, Int32, Int32, Int32, Int32, Boolean, Boolean)
   at Dq4Pc.Gpu.GetDisplay(Byte*, Int32 ByRef, Int32 ByRef)
   at Dq4Pc.GameWindow.CaptureDisplay()
   at Dq4Pc.GameWindow.Run()
   at Dq4Pc.Program.Main(System.String[])
```

用同一状态（`build\state_town1.bin`）、同一命令行实测：

| exe | 场景 | exit | 证据 |
|---|---|---|---|
| 基座 A4739735（既有基线） | GL4x 窗口 | `0xC0000005` | `evidence\01_before_fix_gl4x_window_crash\a473_baseline\stderr.txt` |
| 基座 5E730582（当前基座） | GL4x 窗口 | `0xC0000005` | `evidence\01_before_fix_gl4x_window_crash\stderr.txt` |
| 基座 5E730582 | GL4x headless（`--frames 120 --shot`） | 0，1024x960 截图 | 对照组 |
| 基座 5E730582 | GL1x 窗口 | 0，60 fps | 对照组 |

复现命令（本线自建 harness，只写本目录）：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File D:\dq4-kit\dq4-port\pcport\build\tmp\p0-gl4x-av\tools\gl4x_harness.ps1 `
  -Tag repro_win_gl4x -Mode window -Renderer gl -Res 4 `
  -Exe D:\dq4-kit\dq4-port\pcport\build\tmp\p0-gl4x-av\exe\dq4pc_base_5E730582.exe -AutoCloseMs 9000
```

### 1.2 根因（显示帧缓冲按错误上界分配 → GL 4x 放大写越界）

- GL 硬件渲染的显示输出由 `src\gpu_hw.cs:ExpandDisplay()` 在 CPU 侧做 N 倍最近邻放大
  （`--gpu-hw-res N` = 1..4），它在写像素前把输出硬夹到 **1280x960**：
  - 256x240 显示区 4x → **1024x960x4 = 3,932,160 B**；
  - 320x240 显示区 4x → **1280x960x4 = 4,915,200 B**。
- 窗口模式 `src\win.cs:GameWindow.CaptureDisplay()` 调 `Gpu.GetDisplay(pb, ...)` 前按
  `ExpectedFrameBytes()` 分配 `capRgba`；该函数只按 **DS 扫描输出档位** `GpuDs.ScanoutScale`
  估算（GL 模式该值为 0/1）→ 取 640x480 下限 = **1,228,800 B**。
- 于是首帧 `Run()` 里 `CaptureDisplay()` 让 `ExpandDisplay()` 往 1.2 MB 的 `fixed` 数组写 3.9 MB
  → 托管堆越界写 → 原生堆破坏 → `0xC0000005`（栈顶正是 `ExpandDisplay`）。
- 为什么 headless GL4x 不崩：`Gpu.SavePng()` 旧代码按 `w*h*4*16` 分配，`16 = 4x4`，恰好等于
  4x 的 (4N²) 像素数（256x240*16 = 1024x960、320x240*16 = 1280x960），**侥幸正好够**。
- 为什么 DS 不崩：DS 走 `gpu_ds.dll` 的 BGRA 扫描输出路径，缓冲按 `GpuDs.ScanoutScale`
  放大估算并按 DLL 上报尺寸增长，另有 `MaxScanoutW/H` 上限。

## 2. 修复

原则：**只把「固定缓冲的上界」修正为 GL 输出放大后的真实上界**，不改变像素生成/渲染/文本/宽屏逻辑；
1x 路径分配表达式保持不变（回归最小化）。

| 文件（相对基座源码） | 改动 |
|---|---|
| `src\gpu.cs` | 新增 `public int GlDisplayFrameBytes`：`Hw != null && Hw.DisplayScaling` 时返回 `1280*960*4`，否则 0（`ExpandDisplay` 写像素前的硬夹上界，可由代码证明覆盖 OutScale 1..4 / 4:3 / 16:9 / 480i 全部组合）；`SavePng()` 的 `pngBuf` 上界改为 `max(GlDisplayFrameBytes, w*h*4*16)`（DS 分支保持 `MaxScanoutBytes` 不变）。 |
| `src\win.cs` | `InitialFrameBytes()` 在 `GpuHw.OutScale > 1` 时按 1280x960x4 预分配 4 个帧缓冲；`CaptureDisplay()` 的 `needBytes = max(ExpectedFrameBytes(), p.gpu.GlDisplayFrameBytes)`，在 `GetDisplay` 之前扩容。 |
| `src\gpu_hw.cs` | 同类潜在越界的调试路径：`--gpu-hw-parity` 显示比对缓冲、`ComputeDispSize()` 临时缓冲改为按 `GlDisplayFrameBytes` 取上界（仅 debug 开关路径，正常游玩不执行）。 |
| `src\ws.cs` | 同类潜在越界：GTE-visibility 探针的固定 256x240 缓冲在 GL 输出放大时跳过（探针本身只服务 DS 宽屏自动检测；不改变 wide 布局/场景判定）。 |

> `interp.cs` / `settings.cs` / `uitranslate*` / 字库侧车 / 启动器 / `gpu_ds.dll` / `spu_ds.dll` **零改动**；
> M3/M4/文本修复全部保留。`ws.cs` 仅新增一条 gated skip，不是 wide 功能改动（wide 未测、未改布局逻辑）。

### 2.1 可复现构建

```powershell
# 1) 把修复源文件覆盖到基座源码树（带基座/新文件 sha256 校验）
powershell -NoProfile -ExecutionPolicy Bypass `
  -File D:\dq4-kit\dq4-port\pcport\build\tmp\p0-gl4x-av\deliver\patch\apply.ps1 `
  -TargetSrcDir <基座源码树，例如一个 textfix-merge\merged\src 的副本>
# 2) 用与 textfix-merge 完全相同的 flags 重建
powershell -NoProfile -ExecutionPolicy Bypass `
  -File D:\dq4-kit\dq4-port\pcport\build\tmp\p0-gl4x-av\tools\build_p0.ps1 `
  -ProjectDir <含 Dq4Pc.P0Gl4x.csproj + src\ + perfdiag.cs 的目录> -OutDir <输出目录>
```

构建 flags（与 `textfix-merge\build_exe.ps1` 一致，SDK 8.0.428）：
`dotnet publish -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true
-p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=false -p:PublishReadyToRun=true`

**可复现性已验证**：把 `deliver\patch` 应用到 `build\tmp\textfix-merge\merged\src` 的纯净副本后重建，
得到 **与 `deliver\dq4pc.exe` 完全相同的 sha256 / 尺寸**（`evidence\07_rebuild_reproducibility.txt`）。

## 3. 验证结果（全部只用本目录副本/临时记忆卡）

### 3.1 GL 4x 窗口（核心）

| 用例 | 结果 |
|---|---|
| CN 城镇 GL4x 窗口（`state_town1`，10 s） | **exit 0**，`[window] opened 1024x960`，520 帧 **60.0 fps**，F2 截图 **1024x960** |
| CN 菜单 GL4x 窗口（`--press` 打开指令菜单） | **exit 0**，F2 截图中文菜单/文本正常（见 `evidence\02_after_fix_gl4x_window\cn_menu_4x_*.png`） |
| JP 标题 GL4x 窗口（`state_title_bootmenu`） | **exit 0**，450 帧 60 fps，F2 截图 1024x960 |
| GL4x 窗口 + 菜单/指令交互长跑 | **exit 0**，695 帧、58.4 fps |
| GL4x 窗口 battle 状态 | **exit 0**，530 帧 60 fps |
| `--gpu-hw-res 8`（clamp 到 4x）窗口 | **exit 0**，448 帧 60 fps，仍 1024x960 |
| GL1x 窗口 | **exit 0**，472 帧 62.7 fps |

> 说明：中途有一次在同一机器上多个 agent 并发跑游戏/QA 时窗口 GL4x 记录到 16.8 fps（外部负载），
> 之后空载重跑为 **60.0 fps**；非本修复引入（同轮 GL1x/DS 仍 60fps）。

### 3.2 无回归：headless 逐像素一致（基座 5E730582 vs 候选 1C67DDFA）

同一命令行、同一状态，headless `--shot` 输出 sha256 **全部相同**（8/8）：

| 用例 | 结果 |
|---|---|
| CN 城镇 GL1x final / frame_00090 | 相同（`8ad27c35…` / `57fb4977…`） |
| CN 城镇 GL4x final / frame_00090 | 相同（`c4955bad…` / `b5684cc3…`） |
| JP 标题 GL1x final / frame_00090 | 相同（`082b8aa5…` / `082b8aa5…`） |
| JP 标题 GL4x final / frame_00090 | 相同（`30c14ce2…` / `30c14ce2…`） |

证据：`evidence\04_pixel_parity_headless.txt`。即：修复只影响**缓冲容量**，不改变任何已通过验收的画面像素。

### 3.3 其它档位 / 功能

| 用例 | 结果 |
|---|---|
| DS 1x / 4x / 8x 窗口（`play_cn_ds/quality/8x` 等价参数） | 全部 **exit 0**，各 ~450 帧 60 fps |
| DS 8x headless `--shot` | exit 0，**2048x1920** 截图 |
| DS1x / software 1x headless | exit 0，256x240 |
| **CN 5/5 验收**（prologue/church/menu/churchsave/battle，DS4x 档） | **RESULT: PASS 5/5**（36.3 s；end_frames=10301/8321/8762/8100/10928 全对；halt=0；unimpl=0；cnfont active=1 glyphs=21791；CN glyph 使用 1860 次；churchsave 新 S02、map=0xEB；battle map=0x6C）`evidence\06_cn_accept_ds4x.out.txt` |
| **F5/F9 + 双卡**（`--quickstate-test 3`） | GL：exit 0、`FAILS=0`、双卡 sha256 均不变（restore PASS）；DS1x/DS4x：`FAILS=0`、双卡不变，退出码 `0xC0000005` 为 FINAL21-24 **基线既有** headless AV（上游已披露，非本候选引入）`evidence\05_quickstate_f5f9_dualcard.txt` |
| CN 菜单/文本画面（窗口 GL4x F2） | 中文菜单（对话/咒文/道具/调查/强度/作战）与对话文本渲染正确 |

### 3.4 验收判据（可执行）

1. **GL4x 窗口不崩**：`gl4x_harness.ps1 -Mode window -Renderer gl -Res 4 -WithF2`
   → 进程 exit=0、日志有 `[pace] window-end`，`screenshots\*.png` 为 **1024x960**（或 320 宽场景 1280x960）。
2. **画面正确**：F2 截图与 headless `--shot` 的 4x 参考图同场景像素差 ≤ 动画帧差量级
   （本线抽样：98.75% 采样点 |ΔRGB|<24、meanAbsDiff≈2.65；主要差异为 NPC 动画相位）。
3. **无回归**：headless GL1x/GL4x 输出与基座 exe sha256 相同；CN 5/5 PASS；JP 标题像素相同；quickstate FAILS=0 且双卡 sha 不变。
4. **既有基线同样崩**：A4739735 与 5E730582 都复现同一 `ExpandDisplay` AV 栈（证明属既有缺陷、本修复对准根因）。

## 4. 回退

本候选**只有 exe 变化**（4 个源文件编译产物），没有数据/DLL/启动器改动，回退非常轻：

1. **运行时回退（推荐）**：把 `dq4pc.exe` 换回基座
   `build\tmp\textfix-merge\bin\final\dq4pc.exe`
   （sha256 `5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3`）。
   更深一级基线：`build\tmp\textfix-merge\bin\final\rollback\dq4pc_6F1330C0.exe`
   （`6F1330C036899841B5CAF6063061B038D22AC94A49D8F0E2D5D537F2A5059950`）。
2. **源码回退**：从 `build\tmp\textfix-merge\merged\src` 恢复下列 4 个文件（sha256 见 §5）后重编。
3. 没有任何 sidecar/字库/记忆卡/INI 被改动，回退 exe 即可恢复原行为。

## 5. 改动文件清单（相对基座源码 `build\tmp\textfix-merge\merged\src`）

| 文件 | 基座 sha256 | 新 sha256 | 操作 |
|---|---|---|---|
| `src\gpu.cs` | `2417FCB4173A7C370C4860FE235993DEAAE312598BFE0F19BA55496C16CB10C0` | `57B64D9A1F3955F74B1796DDDF6B4F11B2BBA377AF2AF199D3DD9A10B00BC43E` | replace |
| `src\gpu_hw.cs` | `AD7F110E4DBE50D6DB5EF6D8EFDA57112F4D144F7988CC7AD569F78A267144F4` | `C0A6094D178784BEF873CDAFC1702322F2EE4DD483D029A71D50E1043C114051` | replace |
| `src\win.cs` | `C6D457DFFBFD264DBB7593927904FD062C32BF81943A7A85300C32D97C73DF64` | `71DD6ACA82123E7E1B010E4FE4C28DF351A80F8A4BA6CE9EAA5CC2DD39CC5893` | replace |
| `src\ws.cs` | `FA6D03400D95931CE586411BFA856E5C2D66A7A812D1F4DD60C6800B60278E74` | `C6D05053AF5259F3A7209A0C24BE3C7E811172F0EC822AFAE3B74CB7C2556206` | replace |

完整文件见 `deliver\src\src\`；统一 diff 见 `deliver\patch\p0_gl4x_av.patch`（路径前缀 `a/src`→`b/src`）；
一键部署 `deliver\patch\apply.ps1`（先校验基座 sha，再写入并校验新 sha）。

## 6. 已知风险 / 限制

1. **GL4x 仍是 CPU 侧最近邻放大**（既有行为，本次未改；非真 4x 内部渲染）——本次只修崩溃。
2. 4x 窗口下 4 个帧缓冲按 1280x960 上限预分配（约 +19 MB 工作集）；1x 路径分配表达式不变。
   GPU 回读 + CPU 放大成本与修复前相同（空载 Intel Arc 实测 60 fps）。
3. `ExpandDisplay` 的 1280x960 硬夹保持不变；原生 640 宽+4x 会被夹到 1280 宽（既有行为，DQ4 实际显示区为 256/320）。
4. `--gpu-hw-parity` 调试路径的显示比对现按 4x 上界分配，但其证据 PNG 尺寸仍按 1x 显示尺寸写出（既有行为，未改）。
5. DS 渲染器 `--quickstate-test` 退出 `0xC0000005` 是 FINAL21-24 基线既有问题，本线按任务范围未修（失败计数 0、双卡不变）。
6. 并发重度负载下窗口 fps 可能被外部进程拉低（本线记录到一次 16.8 fps），逐帧正确性不受影响；
   性能门禁请在空载下复测。
7. wide/16:9 未测试、未改布局逻辑；`ws.cs` 只新增「GL 输出放大时跳过固定缓冲探针」的保护。

## 7. 证据索引（`deliver\evidence\`）

| 路径 | 内容 |
|---|---|
| `01_before_fix_gl4x_window_crash\` | 5E730582 与 A4739735 的 GL4x 窗口 AV（stderr 栈、run.log、result.json） |
| `02_after_fix_gl4x_window\` | 修复后 GL4x 窗口 F2 截图：1024x960 城镇 / CN 菜单 / JP 标题 |
| `03_headless_gl4x_reference\` | 同状态 headless GL4x 参考图（1024x960） |
| `04_pixel_parity_headless.txt` | 基座 vs 候选 headless 12 例 sha256 全等 |
| `05_quickstate_f5f9_dualcard.txt` | F5/F9 + 双卡（GL/DS1x/DS4x） |
| `06_cn_accept_ds4x.out.txt` | CN 5/5 验收完整输出（PASS 5/5） |
| `07_rebuild_reproducibility.txt` | 纯净基座源码应用补丁重建 = 相同 sha256 |
| `08_window_gl_fix_matrix.txt` | 修复后窗口矩阵（全部 exit 0） |
| `09_montage_gl4x_fixed.png` | 窗口截图 vs headless 参考拼图 |
| `run_matrix.txt` | 全部 31 次运行（含 exit code/尺寸/fps）汇总 |


## 8. 交付布局（deliver\）

```
deliver\
  README.txt                  本线交付索引（含关键结论）
  REPORT.md                   本报告
  MANIFEST.json               机器可读清单（base/exe/4 源文件 sha + gates）
  SHA256SUMS.txt              deliver 内文件校验和（自身除外）
  dq4pc.exe                   候选 exe（1C67DDFA…）
  src\\{gpu,gpu_hw,win,ws}.cs      完整替换源文件（另有 src\\src\\ 同内容副本）+ src\\README.txt
  patch\p0_gl4x_av.patch      统一 diff（审计，a/src -> b/src）
  patch\*.diff                逐文件 diff；patch\apply.ps1 一键部署（带 sha 校验）
  rollback\README.md          回退步骤（只换 exe 即可）
  verify\                     本线复现/验证脚本（路径按本线 p0 目录写死，作参考/复跑模板）
  evidence\                   复现 AV 栈、修复后窗口截图、像素一致表、CN5/5、F5/F9、重建可复现、拼图
```

`deliver\verify\` 脚本说明：`gl4x_harness.ps1`（窗口/headless 单跑，抓 exit/日志/截图）、
`gate_quickstate.ps1`（F5/F9+双卡）、`run_cn_accept.ps1`（CN 5/5 场景验收）、`build_p0.ps1`（构建）、
`collect_evidence.py` / `make_patch.py`（证据/补丁生成）。这些脚本默认只写
`build\tmp\p0-gl4x-av\`；在别的目录复跑时需改其中路径常量。

