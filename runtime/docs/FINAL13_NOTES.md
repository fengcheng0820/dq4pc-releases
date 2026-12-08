# FINAL13（2026-12-06）性能版

## 组成

- **dq4pc.exe**：.NET 8 self-contained single-file + ReadyToRun
  - 164,931,686 B，sha256 `C2B6F9714DD2404B7E6F6A7AF22AE5031A30E7A9183C3E0715D6E744459595AF`
  - 同源 Framework 回退：`dq4pc_framework.exe`（1,597,952 B，sha256 `F7B0E20A…`）
- **gpu_ds.dll**：2,077,696 B，`3C0A1318…`（FINAL12 图形选项版）
- **gpu_ds_lazyvram.dll**：2,078,208 B，`04AF9D12…`（DS lazy VRAM 实验）
- **文本侧车**：v158（1,485,940 B，`F8539298…`）

## 本版性能改动

1. .NET 8 x64 / Tiered PGO / R2R；同场景固定源平均 **1.41×**，端到端 vs 当前 Framework 约 **1.53×**。
2. 旧 savestate `gameCodeSeen=false` 兜底：读档后按 PC 恢复重编译块，state_s01b 1.21×、state_9900 1.46×，画面 0 diff。
3. perfcpu 解释器/dispatch 优化：title −36%、battle −22.5%、church −14.2%、town −4.1%，平均 −19%。
4. perfmemory：窗口分配 414 KB/帧 → 348 B/帧，GC 31/1→0/0，`[run]` 日志 0.4 ms/帧消除。
5. perfpipeline：音频/呈现/输入流水线默认 ON；game-thread −1.6 ms，fps 53.9→58.0；`DQ4_PIPE_LEGACY=1` 回退。
6. perfpresent lazy VRAM（opt-in）：DS 读回约 −92%，CN 验收 DS 71.1→61.5s；`play_cn_ds_lazy.cmd` 开启。

## 验证

- CN 5/5：soft 默认 30.1s、soft LEGACY 29.5s、GL 33.6s、DS 1x 45.7s、DS lazy 45.2s，全 PASS
- 候选 vs 同源 Framework：97/97 PNG sha 相同、RAM 相同、WAV sha 相同、savestate sha 相同且双向可读
- 窗口 F2/F5/F9、面板/取名、60fps 限帧通过；DS lazy 97/97 截图与 1x 相同
- 单文件 R2R 启动 0.135s wall / 0.097s CPU

## 启动器

- 默认 `play_cn.cmd` / `play_cn_ds.cmd` 直接使用 .NET8 `dq4pc.exe`
- `play_cn_framework.cmd` / `play_cn_ds_framework.cmd`：Framework 回退
- `play_cn_ds_lazy.cmd`：DS + lazy VRAM（快 DS profile）
- `play_cn_ds_2x.cmd` / `play_cn_ds_dither.cmd`：DS 实验画质

## 已知

- 单文件约 157 MB；首次启动解压运行时到 `%TEMP%`（约 0.1s，之后复用）。
- perfpresent 的 `win.cs` 8 hunk、perfmemory 的 font_service/gpu 各 1 hunk 仍 pending，不影响本版。
- 真 2x scanout（perfgpu）是独立 opt-in 候选，本版未合入。