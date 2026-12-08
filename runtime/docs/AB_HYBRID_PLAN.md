# AB 混合方案：把 DuckStation 图形子系统移植进 PC 重译版

日期：2026-12-06
目标：个人自用（不发布修改版 DuckStation）；保留现有重编译 CPU/内存/CN 注入/存档体系，
新增可切换的 DuckStation 式 GPU/显示后端，使画面稳定性与画质接近 DuckStation。

## 1. 边界

```
C# 运行时（保留）                     Native GPU DLL（移植 DuckStation）
──────────────────                  ─────────────────────────────────
CPU/MIPS 重编译代码                   GPU 寄存器 + GP0 FIFO/命令状态机
内存/DMA/中断/定时器                  GPU_HW（Vulkan/GL/D3D）渲染
GTE（可后续对齐 DS）                  VRAM 管理 + 纹理缓存
CN 文本/字库/取名覆盖层               CLUT/半透明/掩码/dither/坐标精度
存档/quickstate/设置面板              display area/去隔行/缩放
窗口/输入/金手指                      present/vsync/frame pacing
                                    PGXP/高分辨率/后处理
```

- 命令链路：C# CPU 总线写 GPU 寄存器/DMA/GP0 → 适配层 → native GPU；
- VRAM 权威：优先 native 拥有 VRAM，C# 保留影子（供存档/CN 字库/兼容）；
- GPUREAD/VRAM 回读：native → C#；
- CN 字库：font1/font2 上传/字形绘制/纹理页覆盖通过 native 提供的 hook 接口；
- 回退：`--gpu-ds` 自检/上下文失败自动回退现有 GL/软件后端。

## 2. 阶段

| 阶段 | 内容 | 验收 |
|---|---|---|
| P0 | 工具链（LLVM-MinGW/CMake/Ninja/Vulkan/GLAD）；DuckStation GPU 源码依赖分析 | 能编译最小 GPU 模块/DLL |
| P1 | C ABI + C# P/Invoke + mock 渲染器；GP0 命令/VRAM 读回/显示桥接 | 现有游戏可走 mock，画面/存档不崩 |
| P2 | 移植 DS GPU_HW（先 OpenGL，后 Vulkan）+ texture cache + VRAM 读写/拷贝 + display | 主要场景像素 diff 接近 DS；CN 字库不缺字 |
| P3 | present/vsync/frame pacing/去隔行；稳定性长跑 | 30~60 分钟无闪/黑/撕裂；性能≥现有 GL |
| P4 | PGXP/高分辨率/过滤/后处理/宽屏（DQ4 户外有限） | 可选功能全回归通过 |
| P5 | 打包/设置集成/默认策略/回退 | FINAL 版本 |

## 3. 风险

- DuckStation 许可证 CC BY-NC-ND：仅个人本地修改使用，不发布修改版/二进制；
- GPU 状态机与 CPU 时序耦合：FIFO/DMA/IRQ/GPUSTAT 忙闲语义必须对齐；
- VRAM 权威与 CN 字模冲突（历史缺字/花屏根源）；
- 工具链/构建复杂度高（DS 核心依赖多）；
- 与现有 GL/软件路径必须可回退、存档兼容。

## 4. 并行工作流

- 工具链安装与最小编译验证；
- DuckStation GPU 源码抽取/构建（native DLL）；
- C# 侧桥接设计与 P/Invoke 骨架；
- CN 字库/文本接入设计；
- GPU trace/帧对比工具（量化 parity/稳定性）；
- 过渡期 C# GPU 稳定性改进（DS 思路的兜底补丁）。
