# DQ4 PC · 部署与回退（FINAL P0 文档包）

本文件是 **P0 文档包的部署/回退说明**，同时给出当前运行包的分级回退表。
本包只改文档（`README.txt` + `docs/*.md`），不改代码/配置/数据/记忆卡；
运行时的 P0 合并与文件替换由合并线（p0-qa-merge / lead）执行。

---

## 0. 当前基线（2026-12-07 实测，部署前）

| 文件 | 大小 | sha256 |
|---|---|---|
| `dq4pc.exe` | 166,008,934 | `5e7305820ac7dcadac13cf20268a9321236c6e34eaffc54fdfc9bbc4245c2be3` |
| `gpu_ds.dll` | 2,268,672 | `bef45b16ec0e5309a345be1a9586a64206db26ea5e3a8420dc885f35cdbd8d80` |
| `spu_ds.dll` | 1,217,536 | `ef7dbc310f2982a64cc94c5e47694d5e24ea6e69baed55b74a59b624329f1767` |
| `System.Text.Encoding.CodePages.dll` | 861,992 | `3b02d69231c817db6eda008bcc42d53aed022dfbf4bf2f399fee42933f704cb7` |
| `uitranslate.bin` | 446 | `28d552999c4b6e2234f27d90b576563a4aabac48a583dd3665610b7cf338838c` |
| `data\cntext\cntext_inject.bin` | 1,485,766 | `468aeafb4ec0049cbeed37810b05d131c4e796e90c97f74cd187425424bfc089` |
| `data\fontdb\fontdb_font2.bin` | 1,197,177 | `239519c2543bcc790a09b43faa6b4d722aa76bb9b5f1d70e9be5a65af41fea32` |
| `data\fontdb\font1_8x14.bin` | 51,666 | `512247115359b248c7db2df195ad8d1f79df360a4cec8e5f21aae692e85ac1ee` |
| `data\fontdb\fontdb_extras.bin` | 113 | `9ac6a0a134c5861fcc21101715d2d95b3b4bcddd8b8c6e7dd7652e5abf35961d` |
| `save\states\title_game_cn.bin` | 4,840,045 | `f16a0a64740b0869a2b5f52b5f2955696e066fa5d8386ef8bcf34766594d01d7` |
| `save\states\title_game_jp.bin` | 4,840,081 | `a61557c708939504ece5952c4b3b0db7d95aaa105eb32be5f06083f200bee0b3` |
| `save\states\boot_game_cn.bin` | 4,275,248 | `722232c12782dbc71c593436ea700729ed178dc1284c7fd8a853c0a0c585758f` |
| `save\states\boot_game_jp.bin` | 4,275,284 | `8e464d9ca730d62a9877fd3d822826371b6e6d1bdbbd924d9410a35c7437b7de` |
| `dq4pc_framework.exe`（可选 fallback） | 1,597,952 | `f7b0e20a8c00bdd628a070e87f9c6844e71e7832c5f6981eb745274be14c465c` |

基线来源：`build\tmp\textfix-merge\bin\final\`（= live `D:\DQ4_PC_CN` 现状）。
`save\` 下记忆卡/即时存档/INI 属用户数据，不在部署/回退范围。

---

## 1. 文档部署（本包）

### 1.1 合并路径（相对包根）

| 本包文件 | 部署到 | 说明 |
|---|---|---|
| `README.txt` | `<包根>\README.txt` | 替换（当前文本候选 README） |
| `docs\USAGE.md` | `<包根>\docs\USAGE.md` | 新增（包内原无） |
| `docs\KNOWN_ISSUES.md` | `<包根>\docs\KNOWN_ISSUES.md` | 新增 |
| `docs\DEPLOY_ROLLBACK.md` | `<包根>\docs\DEPLOY_ROLLBACK.md` | 替换（原为 textfix-merge 说明） |
| `docs\P0_RELEASE_NOTES.md` | `<包根>\docs\P0_RELEASE_NOTES.md` | 新增 |
| `docs\DOC_INDEX.md` | `<包根>\docs\DOC_INDEX.md` | 新增 |

`docs\SHA256SUMS.txt` **不随本包替换**：它覆盖整包文件，应在 P0 合并打包完成后
统一重新生成（否则 hash 清单与包内容不一致）。

### 1.2 部署前备份（必须）

```bat
cd /d D:\DQ4_PC_CN
if not exist docs\_p0_backup mkdir docs\_p0_backup
copy /Y README.txt            docs\_p0_backup\README.txt.bak
copy /Y docs\DEPLOY_ROLLBACK.md docs\_p0_backup\DEPLOY_ROLLBACK.md.bak
```

回退文档 = 把 `.bak` 覆盖回原路径（`docs\USAGE.md` / `KNOWN_ISSUES.md` /
`P0_RELEASE_NOTES.md` / `DOC_INDEX.md` 为新增，直接删除即可）。

### 1.3 部署后刷新版本哈希块

文档中 `VERSION_HASH` 块（README.txt / docs\P0_RELEASE_NOTES.md /
docs\DEPLOY_ROLLBACK.md 第 0 节）记录的是部署前基线。P0 合并后 exe/DLL 可能变化：

```powershell
# 方式 A：用交付脚本按“包根实际文件”重写三个文件里的 VERSION_HASH 块
powershell -NoProfile -ExecutionPolicy Bypass -File tools\refresh_version_hashes.ps1 `
    -Root D:\DQ4_PC_CN

# 方式 B：手工只改 exe/DLL 行（data 文件通常不变）
dq4pc.exe --settings-info   # 顺便确认 [ui] panel_key_f10=1
```

> 若 P0 只替换 exe（常见），只需改 `dq4pc.exe` 一行的 sha/大小；数据文件
> （侧车/fontdb/uit）与 spu/CodePages DLL 未变则保持原值。

### 1.4 部署后验证（文档 + 运行时）

```powershell
Set-Location D:\DQ4_PC_CN

# 1) 文档一致性（交付包自带的校验脚本；见 REPORT §5）
powershell -NoProfile -ExecutionPolicy Bypass -File <p0-docs>\tools\verify_p0_docs.ps1 -Target D:\DQ4_PC_CN

# 2) F10 默认开（应输出 panel_key_f10=1）
.\dq4pc.exe --settings-info --no-config

# 3) 面板自检
.\dq4pc.exe --panel-selftest
# 期望 [panel-selftest] PASS=172 FAIL=0（基线实测；P0 若调整自检项以 FAIL=0 为准）

# 4) 取名自检
.\dq4pc.exe --name-input-shot work\nameui_check --name-input-data data\nameinput
# 期望 [nameui] checks: PASS=177 FAIL=0

# 5) 真机冒烟（人工）
#    双击 play_cn.cmd → 标题 → 新游戏 → 取名（覆盖层）→ 城镇；
#    按 F10 打开面板（默认开），ESC 返回；F5/F9 双卡；F8 中日切换；
#    F2 截图尺寸/路径正确；窗口 X 退出并写 INI。
```

---

## 2. 运行期回退开关（L0，无需换文件）

| 场景 | 开关 |
|---|---|
| M4 性能 fast path 回旧（uitranslate 全 RAM 扫描 / UI 双拷贝） | `DQ4_M4_UITRANSLATE_FAST=0`、`DQ4_M4_PAINT_FAST=0` |
| F5 即时存档保护关闭（回旧行为，危险） | `DQ4_F5GUARD=0` |
| 菜单 12px 全关（回 8×14） | `DQ4_F2MENU12=0` |
| S2 窗口回 8px（菜单排版 A/B） | `DQ4_F2MENU12_WINS=S1,S3,S10` |
| 8x/wide 零拷贝关（回 CPU 回读） | `DQ4_ZEROCOPY=0` |
| 音频输出回旧输出级 | `DQ4_AUDIO_OUTPUT=legacy` |
| 音频设备队列深度 | `DQ4_AUDIO_BUFFERS=1..4` |
| SPU 回 legacy C# | `DQ4_SPU_COMPAT=1` / `--spu-compat` |
| 渲染器回软件 | 不传 `--gpu-hw/--gpu-ds`；或 `--gpu-soft` |
| 战斗转场 cap 修复关 | `DQ4_BT_DS_CAPFIX=0` |
| P0 GPU bit26 修复关（诊断） | `DQ4_DS_BIT26=0` / `DQ4_GPU_LEGACY=1` |
| 读档 pad 中性化关 | `DQ4_STATE_KEEP_PAD=1` |
| 中文取名覆盖层关（回原生假名） | `--name-input-native off` 或设置 INI |
| 性能埋点（默认关） | `DQ4_PERF_STATS=1` / `DQ4_M4_FT_DUMP=1`（会生成 CSV） |

---

## 3. 文件级回退（L1：P0 → textfix-merge 基线）

### 3.1 回退资产

| 资产 | 位置（开发树） | 期望 sha256 |
|---|---|---|
| `dq4pc_6F1330C0.exe` | `build\tmp\textfix-merge\bin\final\rollback\` | `6f1330c036899841b5caf6063061b038d22ac94a49d8f0e2d5d537f2a5059950` |
| `uitranslate_v160.bin` | 同上 | `7e22c1cbf5459d89de9eb1fc74a98ff354f0f0e40220aabf8d25f8fdcde087d8` |
| `data\cntext\cntext_inject.bin`（v160） | 同上 | `94876d873e0ff2ed60c440fa96a3ec679462d3de11b7934e60fb36487e1fef11` |
| `data\fontdb\fontdb_font2.bin`（基线） | 同上 | `117e230033194bdcef569bea1f0fd9fe8b9a5b9fb96f0e0cca2da1e7d7c79d93` |
| `data\fontdb\font1_8x14.bin`（基线） | 同上 | `cb3dd3f215d5d6af4c20f2ac368af6b76d545e71453a78408ace5d4ac1b674d6` |

### 3.2 步骤

```bat
cd /d D:\DQ4_PC_CN
:: 先备份当前（P0）文件
if not exist rollback\p0_prev mkdir rollback\p0_prev
copy /Y dq4pc.exe rollback\p0_prev\dq4pc.exe
copy /Y uitranslate.bin rollback\p0_prev\uitranslate.bin
copy /Y data\cntext\cntext_inject.bin rollback\p0_prev\cntext_inject.bin
copy /Y data\fontdb\fontdb_font2.bin rollback\p0_prev\fontdb_font2.bin
copy /Y data\fontdb\font1_8x14.bin rollback\p0_prev\font1_8x14.bin

:: 用 textfix 回退资产覆盖（路径按本机实际）
set R=<pcport>\build\tmp\textfix-merge\bin\final\rollback
copy /Y "%R%\dq4pc_6F1330C0.exe" dq4pc.exe
copy /Y "%R%\uitranslate_v160.bin" uitranslate.bin
copy /Y "%R%\data\cntext\cntext_inject.bin" data\cntext\cntext_inject.bin
copy /Y "%R%\data\fontdb\fontdb_font2.bin" data\fontdb\fontdb_font2.bin
copy /Y "%R%\data\fontdb\font1_8x14.bin" data\fontdb\font1_8x14.bin
```

回退后行为 = FINAL M2+M3+M4（战绩 `价价定定`/`0时间`/`0回`、速度窗日文、
面板旧「游」位图），已由 textfix 线实测 7/7 PASS。**不回退**记忆卡/存档/INI。

---

## 4. 更早基线回退（L2/L3）

| 目标 | exe sha256 / 大小 | 资产位置 |
|---|---|---|
| FINAL M2+M3 统一候选 | `1f8b1a1fdecd673515c5a33d70bae6db326849a3fc4fe08f5dcb1b3a4fd0c5a4` / 165,992,550 | `build\tmp\m2m3-merge\bin\final\dq4pc.exe` |
| FINAL M2+M3+M4 | `6f1330c036899841b5caf6063061b038d22ac94a49d8f0e2d5d537f2a5059950` / 166,008,934 | `build\tmp\final-m2m3m4-merge\bin\final\dq4pc.exe` |
| 旧官方基线 FINAL-NAME-MENU | `a4739735377cd2f217cd521f0dd1c63fe0470733833cd1c2b5b9f6f7e0e48821` / 165,976,166 | 历史包（如 `build\tmp\final-name-menu-merge\bin\final\`） |

> M2+M3 基线配套：gpu_ds.dll `BEF45B16…`、spu_ds.dll `EF7DBC31…`、数据同
> textfix 基线（v160 侧车）；启动器为 `--gpu-ds-dither psx` 的 13 个非 wide 版本。
> 切回更早基线时启动器 dither 参数不一致会覆盖 exe 默认（旧启动器 truecolor 会
> 保留色带，不坏但非默认）。

### 4.1 只回退 M3 首帧修复（DLL 级）

| gpu_ds.dll | sha256 | 大小 |
|---|---|---|
| 当前（M3 修复版） | `bef45b16ec0e5309a345be1a9586a64206db26ea5e3a8420dc885f35cdbd8d80` | 2,268,672 |
| 回退版（FINAL24 官方） | `ec62753439237d2b82e121d0ad7ce781e033b7726ba943d85816b6ab5d75f4b3` | 2,267,648 |

```bat
copy /Y D:\DQ4_PC_CN\gpu_ds.dll D:\DQ4_PC_CN\gpu_ds.dll.m3.bak
copy /Y <pcport>\build\tmp\final-m2m3m4-merge\bin\final\rollback\gpu_ds.dll D:\DQ4_PC_CN\gpu_ds.dll
```

新 exe + 旧 DLL 为 fail-open（首帧 Nx 修复消失，其余功能/性能不变）。
`spu_ds.dll` 自 FINAL23 起未改（`EF7DBC31…`），无需回退。

---

## 5. 注意

1. **不要覆盖 `save\`**：用户记忆卡、即时存档、自动存档、INI、标题/启动快照都在
   这里；升级/回退只换程序与数据文件（`data\` 除非明确要求，也不要整目录覆盖）。
   标题/启动快照缺失只会降级，但请优先保留（`save\states\title_game_*`、
   `boot_game_*`）。
2. **启动器与 exe 的 dither 默认要一致**：非 wide 启动器已是 `--gpu-ds-dither psx`；
   wide 启动器保持 `truecolor`（宽屏暂停，未改）。
3. **宽屏暂停**：P0 不修/不测 wide；回退/部署不涉及 wide 代码与启动器。
4. **本包只改文档**；文中的运行时回退开关均为既有 exe 行为，不需要重编。
5. `gpu_ds.dll` 为 DuckStation 派生（CC BY-NC-ND）；本包仅个人本地自用，不发布。

---

## 6. 版本哈希块（打包后由 tools\refresh_version_hashes.ps1 刷新）

===== VERSION_HASH:BEGIN =====
ae61ea4b5c4f2b7921047d0bd771cb5d3da8ab5c0416ab7b2f9e506f498da5b7  166094950  dq4pc.exe
bef45b16ec0e5309a345be1a9586a64206db26ea5e3a8420dc885f35cdbd8d80  2268672  gpu_ds.dll
ef7dbc310f2982a64cc94c5e47694d5e24ea6e69baed55b74a59b624329f1767  1217536  spu_ds.dll
28d552999c4b6e2234f27d90b576563a4aabac48a583dd3665610b7cf338838c  446  uitranslate.bin
468aeafb4ec0049cbeed37810b05d131c4e796e90c97f74cd187425424bfc089  1485766  data\cntext\cntext_inject.bin
239519c2543bcc790a09b43faa6b4d722aa76bb9b5f1d70e9be5a65af41fea32  1197177  data\fontdb\fontdb_font2.bin
512247115359b248c7db2df195ad8d1f79df360a4cec8e5f21aae692e85ac1ee  51666  data\fontdb\font1_8x14.bin
===== VERSION_HASH:END =====
