# 最终候选（M2+M3+M4）—— 部署 / 回退说明

本候选目录：`build\tmp\final-m2m3m4-merge\bin\final\`。**本构建未部署**；以下为交给
lead / 部署线执行的步骤。live 示例目录：`D:\DQ4_PC_CN\`（构建期间**未修改**）。

## 0. 当前 live 基座（部署前已核对，只读）

| 文件 | live 现状 sha256 / 大小 | 与候选包对比 |
|---|---|---|
| `dq4pc.exe` | `1F8B1A1F…` / 165,992,550 B（= **M2+M3 统一候选**，已部署） | **不同**（候选 `6F1330C0…` / 166,008,934 B）→ 唯一需要替换的文件 |
| `gpu_ds.dll` | `BEF45B16…` / 2,268,672 B | **相同**（逐字节） |
| `spu_ds.dll` | `EF7DBC31…` / 1,217,536 B | **相同** |
| 15 个启动器 | 13 非 wide = `psx`，7 个 wide = `truecolor` | **相同** |
| `data\` / `save\` / `textures\` / `uitranslate.bin` / `System.Text.Encoding.CodePages.dll` | — | **相同**（data/title 快照与上游逐字节一致） |

→ **最小部署 = 只替换 exe 一个文件**；其余文件无需动（可跳过，避免误覆盖用户存档）。

## 1. 部署步骤（推荐最小替换）

1. 备份现有 live exe（M2+M3 候选）：
   `copy /Y D:\DQ4_PC_CN\dq4pc.exe D:\DQ4_PC_CN\dq4pc.exe.m2m3.bak`
2. 覆盖候选 exe：
   `copy /Y <本包>\dq4pc.exe D:\DQ4_PC_CN\dq4pc.exe`
3. 自检：
   - `dq4pc.exe --panel-selftest` → 期望 `PASS=172 FAIL=0`
   - 启动 `play_cn.cmd`；标题 → 新建冒险之书 → 取名（ESC 可回标题）→ 城镇；
   - DS 1x/4x/8x 读档首帧应为 Nx（1024×960 / 2048×1920），dither 为 psx 观感；
   - 体感：菜单/对话/战斗每 ~0.25 s 的卡顿尖峰应消失（M4-1）。
4. `SHA256SUMS.txt` 逐文件自校验（若整包复制则必须做；只替换 exe 时核对 exe sha 即可）。
5. 可选：把 `docs\FINAL_M2M3M4_*.md` 与 `README.txt` / `candidate.json` 同步到 live `docs\` 供查证。

**不要**把本包的 `save\` 目录覆盖到 live（本包 `save\` 是测试用双卡与标题快照；
live 的 `save\` 含用户存档/卡片，覆盖会丢档）。如需标题快照，仅当 live 缺少
`save\states\title_game_{cn,jp}.bin` 时才复制这两个文件。

## 2. 运行时回退（不改文件，L0）

在启动器 / 环境变量里设置任一即可回到 M2+M3 行为（两者都设 = 完全回退）：

```
DQ4_M4_UITRANSLATE_FAST=0     # uitranslate 回旧的全 RAM 逐字节扫描
DQ4_M4_PAINT_FAST=0           # UI 合成回旧的 frontBgra→paintScratch→DIB 双拷贝
不设置 DQ4_M4_FT_DUMP         # 帧时间埋点默认关（设置了才写 CSV）
```

适用：怀疑性能改动引入新问题时先 L0 定位，无需换文件；像素/功能与 M2+M3 完全一致。

## 3. 文件回退（L1，只回 exe）

```
copy /Y D:\DQ4_PC_CN\dq4pc.exe.m2m3.bak D:\DQ4_PC_CN\dq4pc.exe
```
回到 **M2+M3 统一候选** exe `1F8B1A1F…`（165,992,550 B）；gpu_ds/spu/启动器/data 不变。

## 4. 只回退 M3 首帧修复（DLL，L2）

```
copy /Y <本包>\rollback\gpu_ds.dll D:\DQ4_PC_CN\gpu_ds.dll
```
`rollback\gpu_ds.dll` = FINAL24/live 官方 `EC627534…`（2,267,648 B）。新 exe + 旧 DLL 为
fail-open（M3 首帧 Nx 修复消失，其余功能/性能不变）。恢复 M3 版 DLL：
把备份的 `BEF45B16…` 拷回 `gpu_ds.dll`。

## 5. 整包回退（L3）

- 上一版部署 exe：M2+M3 `1F8B1A1F…`（本包未含该 exe；可从
  `build\tmp\m2m3-merge\bin\final\dq4pc.exe` 取得，sha 相同）。
- 更早的官方基线：FINAL-NAME-MENU / live-A473 `A4739735…`（165,976,166 B）+ 对应
  旧启动器（`--gpu-ds-dither truecolor`）与旧 `gpu_ds.dll`（`EC627534…`）。

## 6. 注意事项

1. **启动器必须与 exe 的 dither 默认一致**：旧 DS 启动器显式 `--gpu-ds-dither truecolor`
   会覆盖新 exe 的 psx 默认（画面色带仍在，不坏但非候选默认）。本包 13 个非 wide 启动器
   已是 psx；wide 启动器本轮未改、未纳入门禁（用户指令：宽屏暂停）。
2. 本候选只改 exe；`gpu_ds.dll` / `spu_ds.dll` / 存档格式 / 侧车数据均未改，**旧存档兼容**。
3. 若部署机器仍偶发无设备（HDMI/USB 热插拔），建议真机复测一次 M2 行为；
   本构建在共享机上只能以 SIM 钩子等价验证。
4. 未改：镜像 / BIOS / 用户存档 / 译文 / 字库 / 侧车。本包仅个人本地自用；
   `gpu_ds.dll` 为 DuckStation 派生（CC BY-NC-ND），不发布。
