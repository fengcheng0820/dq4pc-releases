# DS 图形选项与模拟器差距（FINAL12）

## 结论

- DS 后端核心 = DuckStation GPU_HW + GLSL/OpenGL；默认（1x/nearest/TrueColor/4:3）已经与 DuckStation 硬件同源。
- 与 DuckStation **软件参考**相比，默认差距主要来自 TrueColor 关抖动；控制实验：port DS ≈ DuckStation 硬件（book 菜单
  maeSmall 0.582 vs port SW 1.943），而 DuckStation 抖动改 Unscaled 后同一参考误差 1.72→0.88、qGt1 0.14%→0.00%。
- 中文文字：filter linear 会明显糊字（prologue 白字 1349→2134、梯度 −48%），默认必须 nearest。
- 2x 内部渲染：有平滑收益（town big 17.9%）但 scanout 仍返回 256x240，只是降采样软化，不是真 2x。
- widescreen：DLL flag 在本架构无效，实际是 host 16:9 拉伸，不增加场景；冷启动 FMV 自动回退 4:3。
- PGXP：深度缓冲本机可用，但 DQ4 上 depth 收益≈0；PGXP on/off 只改 3D 面（31–46% 像素），文字 0 差异；
  默认保持关闭，`--pgxp --gpu-ds` 可选。
- 已知问题：`DQ4_DS_TIMING=0` 下 battle 在 harness 中出现逐帧冻结（默认 TIMING=1 正常）；legacy 档 battle 首帧是坏帧。

## FINAL12 已加选项（默认不变）

- `--gpu-ds-res 1..8`
- `--gpu-ds-filter nearest|linear` / `--gpu-ds-sprite-filter nearest|linear`
- `--gpu-ds-dither truecolor|psx|scaled|...`
- `--gpu-ds-wide on|off`（实验，仅拉伸）
- `--gpu-ds-scaled-interlace on|off`

D 包启动器：
- `play_cn_ds.cmd`：默认（1x/nearest/TrueColor）
- `play_cn_ds_2x.cmd`：`--gpu-ds-res 2`（实验，画面更平滑但可能变慢）
- `play_cn_ds_dither.cmd`：`--gpu-ds-dither psx`（实验，更接近 PS1/软件参考渐变）
- `play_cn_ds_pgxp.cmd`：`--pgxp`（实验，只影响 3D 面）

## 验证

- 候选 exe/DLL：CN 5/5 软件/GL/DS 默认路径全 PASS；默认与旧 DLL/exe 逐像素 0 diff
- SW/GL 不受 DS 选项影响；ABI v1 71 导出不变
- 候选默认行为与 live 旧版一致；quality profile 单独启动，可回退