# AB 混合 GPU 移植 · 最终阶段报告（FINAL10）

## 结果

**AB 混合方案已完成**：真实 DuckStation GPU 核心（GPU_HW + 纹理缓存 + GLSL 着色器生成 + OpenGL 设备 + PGXP 数据通路）通过 ABI v1 接入 C# 重编译运行时；`--gpu-ds` 在 headless 与窗口模式均正常；PGXP 可选接入。

- exe：`build\test\dq4pc_20261206_final10.exe`（1,592,832 B，sha256 `0BD5CE5B…`）
- DS DLL：2,074,112 B，sha256 `BF76E3ED…`（48 ABI v1 + 5 PGXP + 18 legacy = 71 导出）
- 文本侧车：v151（1,485,455 B，sha256 `780E2457…`）
- 启动器：`play_cn_ds.cmd`、`play_cn_ds_pgxp.cmd`（PGXP 实验）

## 已修复的问题

1. **DS 窗口黑屏/花屏**：GL/WGL 上下文改在 `dq4-game` 线程创建/释放；窗口模式延迟启用 DS 时先快照 `--load-state` 恢复的 C# VRAM，再 `TryEnable`，随后恢复/上传影子 + 重放显示寄存器。
2. **CN 字体 overlay 时序花屏（根因）**：DLL 每 vblank 用 GP0 A0 注入 CN texture overlay；显示列表跨 vblank 时把 A0 字拼进半条在途命令 → native GP0 解析器永久错位 → VRAM 花屏。
   - 修复：只在 GP0 命令边界（parser Idle 且无 deferred read）注入，否则挂起补做；vblank ORDERED 冲刷加 `deferred_gp0.empty()` 保护；另修成本模型 3 个字序 bug。
   - 效果：`DQ4_DS_TIMING=0` 也 clean（town f130+、status 全程）；timing=1 保持；CN 5/5 两种 timing 都 PASS。
3. **纹理缓存（TC）修复**：内联 video thread 未设 `requested_renderer` → `GPUBackend::IsUsingHardwareBackend()` 恒 false → `ReadVRAM` 走软件捷径、抓屏读到空 `g_vram` 影子；TC=1 时菜单背景（光栅化页）被采到空 → 黑。修复后 TC 默认 1，菜单背景正常；TC=1/0 同帧 mean ≤0.057。
4. **PGXP（DS 模式）**：C# PGXP 顶点通过 ABI 队列（原生 SXY + float x/y/w）推给 DuckStation GPU_HW；`w=max(zraw,H/2)/65535` 按 DuckStation 语义；线段/折线已桥接；批量 push（≈70:1）。
   - PGXP 关：与 FINAL9 帧缓冲 0 字节差；旧 exe/旧 DLL 自动回退。
   - PGXP 开：仅 3D 表面变化（town 45% 像素，UI/文字不变）；`fed==fwd`、`mismatch=0`；性能 +0.4% @60fps。
   - 默认关闭（`--pgxp --gpu-ds` 才开）；深度缓冲受 GL 后端限制。
5. **性能**：vblank VRAM 回读 ≈1.05MB → 129–252KB（−76%~−88%）；DS CN 5/5 默认 timing 71.31s（TC=1）。
6. **旧档首帧**：DS 读旧软件档先显示读档前最后一帧，不再错乱。
7. **文本 v151**：28 条冻结排版块问题纯排版修复（9 单标点、19 4行页），文字零改动；HARD 0。

## 验证矩阵

- CN 5/5：软件 PASS（55.81s）、GL PASS（63.86s）、DS 默认 timing PASS（71.31s）、DS timing=0 PASS
- JP 标题 f3000 sha `CB8B13EB…`；面板 118/0、取名 90/0、金手指 22/0
- DS 花屏：town/status timing=0 vs SW mean 2.59/2.39、大差 3.36%/3.06%（修复前 19.29/26.95、21.60%/42.06%）
- TC=0/1：menu mean 0.0409、town 0.0493，大差 0.00%
- PGXP：on/off 白字掩码 IoU=1.0000，仅 3D 面差异；mismatch=0
- 1200 帧 soak、30min 窗口 soak、存档往返、窗口 F2、D 包启动器均通过

## 已知缺口 / 注意

1. DS 速度与 SW/GL 仍有差异（timing=1/scale=40 为折中）；逐帧确定性验收用 `DQ4_DS_TIMING=0`。
2. PGXP 默认关；DS 深度缓冲受 GL 后端限制；折线超 1025 顶点回退 native。
3. `gpu_ds.dll` 必须与 exe 同目录；`--gpu-ds-dll` 指向其他目录时若 exe 目录已有同名 DLL，仍加载 exe 目录那份。
4. 损坏 DLL + 冷启动可能弹 Windows loader 硬错误框；正常包不受影响。
5. DuckStation 源码许可证 CC BY-NC-ND-4.0：`gpu_ds.dll`/派生源码**仅个人本地自用，不发布、不分发**。
