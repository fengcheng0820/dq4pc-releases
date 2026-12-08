# church-font2-all — 所有教会/教堂服务菜单统一 font2(12x13)

- 角色：`church-font2-all`（subagent，delegated by `lead`）
- 日期：2026-12-08（Asia/Shanghai）
- 工作目录：`D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`build\tmp\church-font2-all\`
  - 未改 live `D:\DQ4_PC_CN`（结束时 live D 的 `dq4pc.exe` 仍 sha256 `819DC04E…`、时间戳未变）；
  - 未改 `pcport\src`、`pcport\build\dq4pc.exe`、基座 `build\tmp\final-lite-merge` 源码、镜像/BIOS/存档/字库/侧车/译文/宽屏；
  - 未部署、未修改 D 的配置与记忆卡（所有测试的 memcard/card2 均在本目录私有副本）。
- 基座：`build\tmp\final-lite-merge\build\src` + 包 `build\tmp\final-lite-merge\bin\final`（exe `819DC04E…`）

---

## 0. 结论速览

| 项 | 结果 |
|---|---|
| **改动** | 只改 `src/f2menu12.cs` 的 S10 门控：原「原点 (168,40) + 地图 0xEB」→ **「原点 (168,40) + 窗口宽 80 + sprite 矩形」**（地图无关的结构门控），并新增单项回退 env `DQ4_F2MENU12_CHURCH=0`。63 个 .cs 中仅此 1 个文件不同（+28/−5 行，见 patch）。 |
| **候选 exe** | `bin\final\dq4pc.exe`，sha256 **`C1E7D7302D1E7746C78F1A159B59AE3A776340464D90F0CCF8926F2A9C341B38`**，166,131,814 B（SC 单文件 / .NET 8 / PublishReadyToRun，与基座同参数构建） |
| **多教会/换教会** | 用同一教堂菜单 state 改写地图号为 0x77/0xF1/0x1C4/0x6C/0x1234：base 只在 0xEB 切换（其它 0 命中=回 font1）；**候选 6 个地图号全部 44 字切换、12px 步进，截图互相 0 差异**。本地 3 个教堂 state（state_s01b / church100 / qa_churchsave→菜单）候选均命中 44 字。 |
| **1x/4x 排版** | 6 行菜单，文字左起点 184 不变、行距 16 不变、行 ink 中心 0.0px 偏移；4 字行右沿 215→230，右余 29→14px（≥10）。1x soft 与 4x DS 截图均确认；见 §4 与 `evidence/`。 |
| **固定窗/非教会窗不切** | 与「只关 S10」对照相比：道具说明、道具列表逐项说明、商店、强度/状态、战斗指令、标题菜单、教堂存档固定窗流程 **全部 0 像素差**；同原点 (168,40) 的 w=72 说明面板整窗保持 8px。同时修掉旧门控在教堂存档流程把 w=72 面板**部分字符切 12px 的混排**（base 有该缺陷，候选与「S10 关」基线逐像素相同）。 |
| **JP 模式** | JP（`--lang jp`，无 CN 资产）教堂菜单 base vs 候选 **28 帧逐像素 0 差异**，`cnfont active=0 / f2menu12 hits=0` → 原生 8x14。 |
| **CN 5/5** | **PASS 5/5**（1x soft，26.82 s）：end_frames 10301/8321/8762/8100/10928 与基线完全一致；halt=0、unimpl=0；churchsave saves=29+新 S02、map=0xEB；battle 结束 map=0x6C。 |
| **回退** | ① 换回 `rollback\dq4pc_base_819DC04E.exe`；② 运行期 `DQ4_F2MENU12_CHURCH=0` 仅关教会菜单（其它窗口不变）；③ `DQ4_F2MENU12=0` 全关。 |

---

## 1. 需求与根因

- 用户：「所有教会/教堂服务菜单统一启用 font2 12x13；当前只 map 0xEB 生效，换教会回 font1」。
- font2partial 的 S10 白名单：`WX=168,WY=40, MapId=0xEB`（仅第 1 章 Burland 教会地图号）。
  其它城镇/章节的教堂服务菜单在**同一屏幕位置**绘制，但**地图号不同** → 被 map 门控拒绝 → 回 8px。
- 逐章穷举所有教堂地图号不可行（本地没有第 2 章以后的存档/state）；因此改为**地图无关的窗口结构门控**：
  教堂服务菜单窗与同原点的道具/冒险书说明面板在**窗口宽度**上稳定可分（实测 w=80 vs w=72），
  用窗宽 + sprite 矩形即可整窗判定，不需要地图号/文本内容。

## 2. 实现（`f2menu12.cs`）

```c
// 旧：new Win { Id="S10", X0=180, X1=236, Y0=40, Y1=126, WX=168, WY=40, MapId=0xEB, ... WMin=-1, WMax=-1, ... }
// 新：new Win { Id="S10", X0=180, X1=236, Y0=40, Y1=126, WX=168, WY=40, MapId=-1,  ... WMin=80, WMax=80, ... }
```

- `MatchWin()` 已有窗宽门控字段（`[0x800E9584]` 的 `WMin/WMax`），本改动只是给 S10 填 `WMin=WMax=80`
  并把 `MapId` 置 -1；判定仍是“逐字”判定（不是按帧内容拒绝），**不会出现同窗 8/12px 混排**。
- 新增 env（与 S4B 的 `DQ4_F2MENU12_TITLEBOOK` 同风格）：
  `DQ4_F2MENU12_CHURCH=0` 只关 S10；`=1` 强制开；未设置跟随 `DQ4_F2MENU12/WINS`。
- 文件头注释新增 §8 记录结构门控依据与回退；其余窗口（S1/S2/S3/S4/S4B）逻辑与 12px 输出原样。

## 3. 窗口身份实测（为什么 w=80/w=72 可分）

- 采集：base exe + `DQ4_F2TRACE=1 DQ4_F2TRACE2=1`；**17 个 available savestate × 620 帧 × 通用输入**
  （共 2930 条逐字记录）+ 15 个定向场景（1245 条）。
- 原点 (168,40) 上只有两种窗口身份：
  - **w=80**，`desc=0x800F72E0, d0=0x000200A4, d4=0, d10=0x00060001`，sprite x=184…220，
    行 y=42+16k：**教堂服务菜单**（6 行，单列）；
  - **w=72**，`desc=0x800F7600, d0=0x00020053, d4=1, d10=0`，正文行首 x=176（=wx+8）：
    道具/冒险书说明面板（城镇 0xEF、战斗前 0x6C、序章 0x1C4 等地图都会出现）。
- 没有发现其它宽度、也没有 w=80 的其它窗口。完整表见 `evidence/windows_identity.md`。

## 4. 换教会验证（地图号无关矩阵）

同一 savestate（`state_s01b`，第 1 章教堂），在 state 内把 `[0x800FF960]` 改成不同地图号
（工具 `tools/patch_state_mapid.py`，重算 CRC，其它状态不变），1x 跑同一按键时间线到服务菜单：

| 地图号（模拟） | base 819DC04E | 候选 C1E7D730 |
|---|---:|---:|
| 0xEB（真实第 1 章教堂） | 44 字 12px | 44 字 12px |
| 0x77（用户记忆卡 S00 序章存档地图号） | **0（8px）** | 44 字 12px |
| 0xF1 / 0x1C4 / 0x6C / 0x1234 | **0（8px）** | 44 字 12px |

- 候选 6 个地图号的截图**互相 0 像素差**；base↔候选只在非 0xEB 行的教堂窗内文字区有差异，窗外 0 差。
- 本地 3 个教堂 state（state_s01b / church100 / qa_churchsave→服务菜单）候选均 S10 命中 44 字、
  sprite x 按 184→196→208→220（12px 步进），`fallback=0`。
- 结论：S10 已与地图号解耦；换教会（换地图号）不再回 font1。详见 `evidence/mapvar_matrix.md`。

## 5. 排版度量（1x / 4x）

- 1x soft：`frame_00300.png`（base 地图号 0x77 = 8px 基线；候选同 state = 12px）；
- 4x DS native scanout：同一逻辑窗口 ×4（1024×960 截图）。

| 指标 | 8px 基线 | 12px 候选 | 结论 |
|---|---|---|---|
| 文字左起点 x | 184 | 184 | 不变（左对齐保持） |
| 行起点 y | 42,58,74,90,106,122 | 同左 | 行距 16 不变 |
| 6 行 ink 中心 y | 49/65/81/97/113/129 | 同左 | 0.0 px 偏移 |
| 4 字行右沿 | 215 | 230 | +15 px |
| 右余（内容右界 244） | 29 px | 14 px | ≥10 px，无出框 |
| 4x 逻辑坐标 | ×4 | ×4 | 一致 |

- 截图：`evidence/church_menu_1x_before_after.png`、`evidence/church_menu_4x_before_after.png`
- 测量脚本：`tools/measure_church.py`；`fallback=0`（12px 槽未溢出，6 行 × 最多 4 字 = 22 去重字 < 23 槽）。

## 6. 非教会窗口不误切 / 固定窗保持 8px

对照 = 候选 + `DQ4_F2MENU12_CHURCH=0`（**只关 S10**，其它窗口照常 12px）；逐 15–25 帧截图：

| 场景 | 候选 vs 只关 S10 | 结论 |
|---|---|---|
| 第 1 章教堂菜单 1x / 4x | 差仅 (185,44)-(231,135) 窗内（4x：×4） | S10 生效差异 |
| 教堂菜单（地图号 0x77）1x/4x | 同上 | 同上 |
| 另一教堂 state / 教堂存档流程菜单 | 同上 | 同上 |
| JP 模式教堂 | 0 差异 | CN 未激活，S10 不生效 |
| 道具说明面板（同原点 w=72） | **0 差异** | 整窗 8px |
| 道具列表逐项打开说明 37 帧 | **0 差异** | 整窗 8px |
| 商店 / 强度状态 / 战斗指令 / 标题菜单 | **0 差异** | 无误切 |
| 教堂存档固定窗流程 | **0 差异** | 固定窗保持 8px |

- base vs 候选：除“非 0xEB 教堂菜单”（预期修复）与教堂存档流程 3 帧窗内（修掉旧混排）外，
  上述所有场景 **逐像素 0 差异**；第 1 章教堂菜单（0xEB）**1x/4x 均 0 差异**（旧行为不变）。
- 旧门控缺陷顺带修复：base 在教堂存档流程把同原点 w=72 说明面板中 x≥180 的字符切成 12px，
  与 x=176 的正文行 8px 混排；候选该场景与「S10 关」逐像素相同。
- 证据：`evidence/regression_pixel.md`、`evidence/churchsave_fixed_panel_gate.png`、`evidence/item_detail_no_misswitch.png`。

## 7. JP 原生 / CN 5/5

- JP：`--lang jp --lang-lock`（无 CN 资产），教堂 state 540 帧：base vs 候选 28 张截图 **0 像素差**，
  `[lang] runtime language=JP`、`cnfont active=0`、`f2menu12 hits=0`。
- CN 5/5（官方 cne2e harness，1x soft，candidate exe）：**PASS 5/5**（26.82 s）
  - end_frames：prologue 10301 / church 8321 / menu 8762 / churchsave 8100 / battle 10928（与基线一致）
  - halt=0、unimpl=0、cnfont active=1、cn glyph use=1860
  - churchsave：saves=29、新增 `BISLPMP86916DQ4-S02`、`[0x800FF960]=0xEB`
  - battle：结束 `[0x800FF960]=0x6C`（世界地图），cntext miss=18（与基线一致）
  - 完整输出：`evidence/cn5_candidate.out.txt`；详见 `evidence/jp_and_cn5.md`

## 8. 交付物

```
build\tmp\church-font2-all\
├─ bin\final\                       ★ 交付包
│  ├─ dq4pc.exe                     sha256 C1E7D730…（166,131,814 B）＝唯一改动文件
│  ├─ gpu_ds.dll / spu_ds.dll / System.Text.Encoding.CodePages.dll / uitranslate.bin
│  ├─ data\fontdb\ / data\cntext\cntext_inject.bin   （与 819DC04E 包逐字节相同）
│  ├─ docs\CHURCH_FONT2_ALL_REPORT.md / DEPLOY_ROLLBACK.md / SHA256SUMS.txt
│  ├─ patch\f2menu12_church-font2-all_vs_819DC04E.patch   （源码 unified diff，仅 1 文件）
│  ├─ rollback\dq4pc_base_819DC04E.exe                    （回退 exe）
│  └─ evidence\                                           （对比图、表格、CN5/5 输出）
├─ src\                             候选源码（= 基座源码 + f2menu12.cs 1 文件改动）
├─ out\sc_r2r\dq4pc_merged.exe      构建产物（= bin\final\dq4pc.exe）
├─ states\ / work\ / logs\ / evidence\ / tools\          测试输入、运行产物、证据、复跑脚本
├─ REPORT.md                        （本文件）
└─ STATUS.md
```

哈希（完整清单见 `bin\final\docs\SHA256SUMS.txt`）：

| 文件 | sha256 |
|---|---|
| 候选 `bin\final\dq4pc.exe` | `C1E7D7302D1E7746C78F1A159B59AE3A776340464D90F0CCF8926F2A9C341B38` |
| 基座/回退 exe（819DC04E） | `819DC04E99376BD528A0BF9C8505B53AEF91725B7641B4409F5548059A0AB8E2` |
| 侧车 `data\cntext\cntext_inject.bin` | `011B6B4946449EE69F4B9A977BAF7B306D3EA66A61E4FE4DB29C80808D853891` |
| `data\fontdb\fontdb_font2.bin` | `239519C2543BCC790A09B43FAA6B4D722AA76BB9B5F1D70E9BE5A65AF41FEA32` |

## 9. 部署 / 回退

- 部署：把 `bin\final\dq4pc.exe` 覆盖到运行目录（与 819DC04E 包同目录；`data\fontdb`、`data\cntext`、
  `gpu_ds.dll`、`spu_ds.dll`、CodePages dll、uitranslate.bin 不需要动，已核实逐字节相同）。
- 回退：
  1. 换回 `bin\final\rollback\dq4pc_base_819DC04E.exe`（= 当前 live D 的 exe）；
  2. 不换 exe：`DQ4_F2MENU12_CHURCH=0` 只关教会服务菜单（其它窗口保持现状）；
  3. `DQ4_F2MENU12=0` 关闭整个 font2partial（回到 font1 基线）。
- 详见 `bin\final\docs\DEPLOY_ROLLBACK.md`。

## 10. 复跑入口（本目录内自足）

```powershell
$W='D:\dq4-kit\dq4-port\pcport\build\tmp\church-font2-all'

# 1) 构建候选（SC/R2R；与基座同 flags）
powershell -NoProfile -ExecutionPolicy Bypass -File $W\tools\build_cand.ps1 -OutDir $W\out\sc_r2r

# 2) 地图号矩阵（base vs 候选；含 0xEB/0x77/0xF1/0x1C4/0x6C/0x1234）
powershell -File $W\tools\run_mapvar.ps1 -Tag mv1

# 3) 定向矩阵（教堂 1x/4x、JP、非教会窗、固定窗；base/cand/candoff/churchoff）
powershell -File $W\tools\run_matrix.ps1 -Tag mtx1 -Which all
powershell -File $W\tools\run_matrix.ps1 -Tag mtx2 -Which churchoff

# 4) 窗口身份全量取证（Trace2）
powershell -File $W\tools\audit_windows.ps1 -Tag audit1 -Exe $W\pkg_base\dq4pc.exe
py -3 $W\tools\analyze_windows.py audit_audit1

# 5) 排版度量 / 像素回归 / 证据图
py -3 $W\tools\measure_church.py $W\work\matrix_mtx1\cand_church_1x\shots\frame_00300.png 1 cand
py -3 $W\tools\make_regression_evidence.py
py -3 $W\tools\make_evidence.py

# 6) CN 5/5（需 pkg_cand；输出到本目录）
powershell -File $W\tools\run_cn_accept.ps1 -Exe $W\pkg_cand\dq4pc.exe `
  -CnFlags "--cntext $W\pkg_cand\data\cntext\cntext_inject.bin --cnfont-styles --fontdb $W\pkg_cand\data\fontdb\fontdb_font2.bin" `
  -WorkDir $W\work\cn5\run -ShotRoot $W\work\cn5\shots -LogRoot $W\work\cn5\logs
```

## 11. 已知限制 / 风险（如实）

1. **本地没有第 2 章以后的存档/state**（用户 pSX 卡与 live 卡只有序章/第 1 章；全仓扫描确认），
   因此“不同章节教堂”用「同一教堂菜单 + 改写地图号」矩阵 + 窗口结构一致性证明，未逐章实机走查。
   建议 lead/用户在自己各章教堂存档上各看一眼（预期：全部 12px；若某章教堂菜单窗体不同，只会保持原 8px，不会破坏）。
2. 门控使用**窗宽=80**。依据：17 个 state、2930 条逐字记录中 (168,40) 只有 w=80（教堂菜单）与 w=72（说明面板）；
   教堂菜单由同一 UI 代码绘制（同一原点/行距/6 项），换章节只改地图号。若未来某教堂菜单窗体宽度变化，
   会回 8px（安全失败），需按实测补窗口宽区间。
3. 12px 槽容量 23；本地教堂菜单同帧去重字 22（6 行 ×≤4 字），`fallback=0`。若未来译文把教堂选项加长，
   需重测（超 23 会整帧回退 8px，不会半切）。
4. JP 模式不启用（`FontService.Active=false`，本改动不涉 CN 管线）——已 28 帧逐像素确认。
5. 未跑全矩阵（无 8x/wide/长 FPS/长流程），按任务要求只做“多个教会菜单 + JP + CN5/5 + 非教会窗”验证。
