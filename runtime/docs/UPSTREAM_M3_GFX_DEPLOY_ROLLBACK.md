# M3 画面候选 · 部署 / 回退

候选范围：**标准 4:3** 的 DS 1x/4x/8x + GL/soft 1x。**wide/16:9 全部暂停**，本候选不含任何 wide 改动。

## 1. 文件清单（候选）

| 文件 | sha256 | 大小 | 说明 |
|---|---|---|---|
| `dq4pc.exe` | `C363E78E8210CA72E1850089B79653A81E741A39DC1FC379539117D67CB9A06A` | 165,976,166 B | 基于 live `A4739735…` + 2 处 C# 改动（DS 默认 dither=psx；4x/8x `--shot` 前 drain） |
| `gpu_ds.dll` | `BEF45B16EC0E5309A345BE1A9586A64206DB26EA5E3A8420DC885F35CDBD8D80` | 2,268,672 B | 基于 FINAL24 `EC627534…` + 1 处 C++ hunk（legacy 读档首帧 Nx 扩帧） |
| `launchers\play_cn_quality.cmd` 等 13 个 | 见 `SHA256SUMS.txt` | — | 仅把 `--gpu-ds-dither truecolor` → `psx`；wide 启动器未包含 |
| `rollback\gpu_ds.dll` | `EC62753439237D2B82E121D0AD7CE781E033B7726BA943D85816B6AB5D75F4B3` | 2,267,648 B | = live/FINAL24 官方 DLL |

- `dq4pc.exe` / `gpu_ds.dll` 必须**成对**部署（新 exe 的 dither 默认只改 env 推送；新 DLL 的首帧修复独立于 exe）。
- **启动器需要配套替换**：live 的 DS 启动器显式传 `--gpu-ds-dither truecolor`，会覆盖 exe 新默认；
  只换 exe+DLL 不换启动器 → 首帧修复生效、dither 仍 truecolor（色带仍在，不坏）。
- 不改：`save\`（存档/记忆卡/标题快照）、`data\`（cntext/fontdb/nameinput）、`textures\`、`game\`、`_dq4env.cmd`、
  `spu_ds.dll`、`System.Text.Encoding.CodePages.dll`、任何 wide 启动器。

## 2. 部署步骤（由 lead/用户执行；本线未改 live/D）

1. 备份 D 的 `dq4pc.exe`、`gpu_ds.dll`（当前应为 `A4739735…` / `EC627534…`）。
2. 覆盖 `dq4pc.exe` ← `bin\final\dq4pc.exe`，`gpu_ds.dll` ← `bin\final\gpu_ds.dll`。
3. 覆盖启动器：`bin\final\launchers\` → D 根（2 个）与 `D:\...\advanced\`（11 个），文件名对应。
4. 验证（任选）：
   - `play_cn_quality.cmd`（4x）启动，日志应含 `dither=unscaled`（`[gpu-ds-gfx] ... dither=unscaled ...`）；
   - 4x/8x 下 `--load-state`（或 F9 载入旧存档）后第一帧即为 1024×960/2048×1920（F2 截图尺寸即可验证）；
   - 标题背景渐变无可见色带（与 GL/soft 档对照）。

## 3. 回退

- **整包回退**：恢复备份的 `dq4pc.exe` + `gpu_ds.dll`（或 `bin\final\rollback\gpu_ds.dll`），启动器可保留（psx 对旧 exe 无副作用：
  旧 exe 会把 `--gpu-ds-dither psx` 正常下传）。
- **不改文件回退**：
  - dither：任意启动器/命令行加 `--gpu-ds-dither truecolor`（或 env `DQ4_DS_DITHER=truecolor`）→ 回到旧观感；
  - 首帧：无法用 env 关闭（DLL 行为固定），需回退 `gpu_ds.dll`。
- 回退后 ABI/存档/记忆卡格式不变（本次未改 ABI/存档结构）。

## 4. 验收口径（与 REPORT §5 一致）

- CN 5/5 × 1x/4x/8x/soft；JP 标题 5/5 逐字节；F5/F9+双卡 FAILS=0；GL/soft 1x 默认逐字节不变；
- 首帧矩阵 13/13（stock f0=1x → 候选 f0=Nx，且内容逐像素=原 1x）；
- title 背景 ROI：DS1x 候选 207 色/run27/grad4.21 ≈ soft 210/27/4.17（旧默认 152/59/0.31）。
