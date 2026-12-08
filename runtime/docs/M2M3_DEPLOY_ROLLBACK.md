# M2+M3 统一候选 —— 部署 / 回退说明

本候选目录 `build\tmp\m2m3-merge\bin\final\` **未部署**；以下为交给 lead/部署线执行的步骤。
部署目标（live）目录示例：`D:\DQ4_PC_CN\`。部署前请先完整备份目标目录或至少备份 `dq4pc.exe` / `gpu_ds.dll` /
13 个启动器 / `save\states\title_game_*.bin`。

## 1. 部署步骤（建议整包覆盖）

1. 备份 live D：`dq4pc.exe`（应为 `A4739735…`，165,976,166 B）、`gpu_ds.dll`（`BEF45B16…`，M3 已部署）、
   13 个非 wide 启动器、`save\states\title_game_{cn,jp}.bin`。
2. 将本包内容覆盖到 live 目录（保持相对路径）：
   - `dq4pc.exe`（`1F8B1A1F…`）
   - `gpu_ds.dll`（`BEF45B16…`）——与 live 现值相同，可跳过；
   - 13 个非 wide 启动器（根 5 + advanced 8）：`--gpu-ds-dither truecolor` → `psx`；
   - `data\`（与 live 相同，可跳过）、`save\states\title_game_{cn,jp}.bin`（本包与 live 现有逐字节相同，可跳过）。
3. `SHA256SUMS.txt` 自校验：按包内清单逐个核对。
4. 实机自检：`dq4pc.exe --panel-selftest`（期望 PASS=172 FAIL=0）；
   启动 `play_cn.cmd`；标题→新建冒险之书→取名（ESC 回标题）→城镇；DS 4x/8x 读档首帧应为 Nx。

## 2. 回退

### 2.1 只回退 M3 首帧修复（保留新 exe 与 M2 音频）
```
copy /Y rollback\gpu_ds.dll gpu_ds.dll
```
旧 DLL = FINAL24 官方 `EC627534…`；exe 与 DLL 为 fail-open，旧 DLL + 新 exe 可用。

### 2.2 整体回退到上一版部署（FINAL-NAME-MENU，A4739735）
```
copy /Y <备份>\dq4pc.exe dq4pc.exe
copy /Y <备份>\gpu_ds.dll gpu_ds.dll          (M3 前为 EC627534…；M3 部署后为 BEF45B16…)
恢复 13 个旧启动器（dither=truecolor）
```
- 上一版 exe sha256：`A4739735377CD2F217CD521F0DD1C63FE0470733833CD1C2B5B9F6F7E0E48821`，165,976,166 B。
- `save\states\title_game_*.bin` 与版本无关（保存格式未变），无需换。

### 2.3 只回退 M2 音频（保留 M3 画面）
无独立二进制回退物；M2 的 4 文件 diff 见 `patch\m2m3_vs_m3_gfx_opt_src.patch`（反向应用即回到 M3 树）。
实际现场建议用 §2.2 的整体回退或重新合并（M2 修复全部有 env 开关可逐项关：
`DQ4_AUDIO_OUTPUT=legacy`、`DQ4_AUDIO_BACKEND=waveout|wasapi|wasapi-exclusive`、`DQ4_AUDIO_RING_MS`、
`DQ4_AUDIO_LATENCY_MS`、`DQ4_AUDIO_BUFFERS`、`DQ4_AUDIO_FAILOPEN`、`DQ4_AUDIO_STRICT_BACKEND` 等，见上游 M2 报告）。

## 3. 注意事项

1. **启动器必须与 exe 一起换**：旧 DS 启动器显式 `--gpu-ds-dither truecolor` 会覆盖新 exe 默认 psx（画面色带仍在，
   不坏但非候选默认）。wide 启动器本轮未改、未纳入门禁（宽屏暂停）。
2. 不建议只换 DLL 不换 exe 或反之：M2 音频在 exe，M3 首帧在 DLL；只换其一仍可用但门禁组合不成立。
3. 若部署机器仍偶发无设备/HDMI/USB 热插拔，请真实设备复测一次（本机只有单端点，M2 用 SIM 钩子等价验证）。
4. 未改动：镜像/BIOS/记忆卡/用户存档/译文/字库/侧车；旧存档兼容（savestate FormatVersion 未变）。
5. 本包仅个人本地自用；`gpu_ds.dll` 为 DuckStation 派生（CC BY-NC-ND），不发布。
