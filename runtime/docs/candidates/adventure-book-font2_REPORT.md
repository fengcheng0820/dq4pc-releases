# ADVENTURE-BOOK-FONT2 报告（标题画面右侧书槽窗切 font2 12x13）· 候选交付

- 角色：`adventure-book-font2`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- 日期：2026-12-08 09:0x–10:0x（Asia/Shanghai）
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\adventure-book-font2\`
  （全程未写 live `D:\DQ4_PC_CN`、未写 `pcport\src` / `pcport\build\dq4pc.exe` / 镜像 / 存档 /
  字库 / 译文 / 宽屏，未写其它 agent 目录；所有测试 state/card/INI/截图均为本目录私有副本或只读引用）
- 基座：P0 源码 `build\tmp\p0-qa-merge\build\merged\src`、包 `build\tmp\p0-qa-merge\bin\final`
  （`dq4pc.exe` sha256 `AE61EA4B5C4F2B7921047D0BD771CB5D3DA8AB5C0416AB7B2F9E506F498DA5B7`，166,094,950 B）
- 源码改动：**仅 `src\f2menu12.cs` 1 个文件**（+58/−7 行；其余 60 个 .cs 与基座逐字节相同）

## 0. 结论

| 项 | 结果 |
|---|---|
| **候选 exe** | `bin\cand\dq4pc.exe` **sha256 `EAF05277D974959DA87ACD2F27A32FCB6955D05CC068FAC388C2D3943729671B`**，166,094,957 B（基座 +7 B） |
| **完整候选包** | `bin\final\`（P0 运行期包逐字节复制 + 候选 exe；含 docs/patch/shots/rollback/SHA256SUMS） |
| **行为** | 标题画面右侧书槽窗「插槽一 / 插槽二」两行：font1 8x14 → **font2 12x13**，在窗口内区**水平居中**（左右余量相等），窗口/边框/行距/两行 y 不变 |
| **明确不动** | 左侧主菜单（按 lead 裁决 A 保持现状 12px）、点选插槽后的大书列表窗（仍 8px）、存档/取名/教堂/队伍/战斗等全部窗口、JP 模式（原生 8x14 逐帧不变） |
| **回退** | `DQ4_F2MENU12_TITLEBOOK=0`（仅本窗回 8px，实测与 P0 基座逐像素 0 差）/ 换回 P0 exe `rollback\dq4pc_P0_AE61EA4B.exe`；`DQ4_F2MENU12=0`=旧版全关（会把左侧菜单也退回 8px，不是 P0 观感） |
| **门禁** | 全 PASS：标题 1x/4x 基座对比、JP 逐帧一致、F8 CN↔JP、CN 5/5×4 档 388/388 PNG 逐字节一致、nameflow 20/20、nameflow8 25/25、回标题 62/62、panel 172/0、nameui 177/0、F5/F9 FAILS=0 |

## 1. 需求定位（截图 → 游戏内实测）

用户截图右侧小窗 = 标题菜单按「开始冒险 / 创建冒险之书 / 删除冒险之书」后出现的**记忆卡插槽窗**，
内容为固定 3 字/行「插槽一 / 插槽二」（不是“冒险之书一/二”，也不是点选后的大书列表）。

实测（候选/基座同一 recipe，`DQ4_F2TRACE=1`）：

| 项 | 实测值（1x 256×240 坐标） |
|---|---|
| 窗口描述符 | `[0x800E9568]` = `0x800F7218`，`d0`=`0x00010041` |
| 窗口框 | `wx=136, wy=16, w=64, h=40`（外框 x=136..199、y=16..55；2px 边框；内区 x=138..197 宽 60） |
| 文字原点/行 | 8x14 起点 `x=wx+16=152`；两行 sprite y=18/34（行距 16，与基座一致） |
| 字符 | `E76F E899 E052` / `E76F E899 E08E` = 插 槽 一 / 插 槽 二（CN 侧车 `48400203/484001E6`） |
| 地图 | `[0x800FF960]=5`（标题）；窗口身份= d0 高位 0x0001 + 宽 64 + 高 40 |
| 绘制 | 该窗文字是**单次绘制**（窗口开完后画一帧即静止，非逐帧重绘；trace 只在 f=2155 出现 6 字） |
| 行首光标 | 静态 ▶ 精灵固定在内区左侧（8px 精灵位于 wx+8=144，ink 145..149；闪烁），与文字分别绘制 |

→ 因此本窗行字数恒为 3：12px 行宽 36px，内区 60px，居中后起点 150（相对 8px 起点 dx=-2），
左右各 12px；光标与首字 ink 间距约 2px，无重叠、不超框。

## 2. 实现（`src\f2menu12.cs`）

在既有 font1 8x14 → font2 12x13 的局部切换机制（font2partial 管线）上新增白名单窗口 **S4B**：

1. **窗口身份门控**（避免误命中）：`WX=136, WY=16, MapId=5, D0Hi=0x0001, W=64, H=40`，
   sprite 起点矩形 `x=148..188, y=16..52`；命中才把该字 sprite 的 u/v 指到 12px 带、w=12、
   步进寄存器 s5=12（与 S1/S2/S3/S10 完全同一套 12px 带：texel v=126..139，21 槽，slot 按帧分配）。
2. **水平居中**（`Win.RowCenter` / `Win.RowChars`）：行字数取窗内固定内容 3；
   内区 = 窗口框去掉 2px 边框：左 `wx+2`、宽 `w-4`；目标起点 = `内区左 + (内区宽 − 12×字数)/2`；
   `dx = 目标起点 − 游戏 8px 行起点(wx+16)` → 本窗 dx=-2，逐字把 sprite x 加 dx。
   居中只改 sprite 的屏幕 x，**不改** guest 光标/窗口原点/边框绘制。
3. **不改垂直**：仍用 s2=14 行带、v=126、字模写 v+1..v+13（13 行下移 1px，与其它 12px 窗口一致），
   两行 sprite y 仍为 18/34、行距 16。
4. **只切本窗**：S1/S2/S3/S10 判定与 12px 输出零改动；存档/取名/教堂/队伍/战斗等窗口不在白名单；
   JP 模式 `--cn` 关闭时整条 CN 管线不生效，本窗回到原生 8x14。
5. **env**：
   - `DQ4_F2MENU12_TITLEBOOK=0` → 仅 S4B 回 8x14（其它 12px 窗口不变）；`=1` 强制开；未设置=跟随默认
   - `DQ4_F2MENU12_WINS=...` 照旧可选 `S4B`（`none` 全关；`S1,S2,S3,S10` 等价于只关 S4B）
   - `DQ4_F2MENU12=0` → 旧版全关（S1 也会退回 8px，仅作 legacy 回退）
   - `DQ4_F2TRACE=1` 打印逐字判定；新增 `[f2c]` 行打印 S4B 行首的居中计算（chars/inner/target/dx）

### 2.1 关于「4 字主人公名」

本窗内容由游戏固定为「插槽一/二」/JP「スロット1/2」，**书名不在此窗显示**（书名在点选插槽后的
大书列表窗，任务明确不切）。因此 4 字场景不会出现在本窗；若未来译文把该窗改成 4 字，
只需把 `RowChars` 从 3 改为 4（公式自动给出居中起点；该窗为单次绘制，无法用“上一帧字数”自适应，
代码注释已写明）。对应公式：`target = wx+2 + (w−4−12n)/2`。

### 2.2 布局指标（候选实测，1x 逻辑像素）

| 项 | 基座（8x14） | 候选（12x13） |
|---|---|---|
| 文字 advance 范围 | x=152..175（24px） | **x=150..185（36px）** |
| 窗口内区 | x=138..197（60px） | 同左 |
| 左/右余量（advance） | 14 / 22 | **12 / 12** |
| ink bbox 左/右余量 | — | 1x:12/13；4x:12/12.2（字模左右边距 1px 内，逐字 ink 实测） |
| 行 y / 行距 | 18/34，16 | 18/34，16（12x13 字模在 14 行带内下移 1px，与其它 12px 窗口一致） |
| 是否超框 | — | 无（最右 ink 184.8×4 < 内区右 197×4；窗口边框、边框像素零改动） |

## 3. 证据与门禁（全部在本目录执行；exe=候选）

### 3.1 标题画面 base vs 候选（`work\matrix\`，1x/4x × 空卡/有书卡 × CN/JP）

| 门禁 | 结果 | 证据 |
|---|---|---|
| JP 1x/4x（空卡/有书卡）逐帧一致 | **PASS**（9/9、19/19 帧 diff=0） | `work\gates\title_matrix_compare.txt`、`shots\ev_jp_1x.png`、`ev_jp_4x.png` |
| CN 1x/4x **只有右窗文字变化** | **PASS**：diff bbox 1x=(150,20)-(184,46)，全部落在 S4B 文字内区 (138,18)-(198,52)，窗口边框/左菜单/其余画面 0 差 | `shots\ev_1x_base_vs_cand.png`、`ev_4x_base_vs_cand.png`、`ev_right_window_8x.png` |
| CN 候选居中/不超框 | **PASS**：3 字行 advance 12/12，ink bbox 不越内区，行距/y 不变 | `work\gates\title_matrix_compare.txt` |
| 有书卡（插槽窗变灰 + 大书列表窗打开） | **PASS**：只有插槽窗 3 字变 12px；**大书列表窗（书名/等级/时间）仍 8px 逐字节不变** | `shots\ev_books_1x.png`、`ev_books_4x.png`、matrix 对比 |

### 3.2 F8 JP↔CN（标题画面，`work\gates\f8rollback\`）

recipe：载入标题快照 → 100 帧 ○ 开插槽窗 → 300 帧脚本切换语言（`--lang-toggle-frames`）→ 400 关窗 → 500 重开（文字按新语言重绘）→ 700 帧截图。

| 项 | 结果 |
|---|---|
| CN 启动→F8→JP：重绘后 >=600 帧与「原生 JP 启动」**逐字节一致**（3/3 帧 diff=0） | **PASS**（JP 下本窗=原生 8x14「スロット1/2」，不切 12px） |
| JP 启动→F8→CN：重绘后与「原生 CN 启动」逐字节一致（3/3 帧 diff=0） | **PASS**（CN 下本窗=12x13 居中） |
| `[lang]` 日志 mode CN->JP / JP->CN 各 1 次 | PASS（`work\gates\f8rollback\f8_tj\run.log` 等） |
| 证据图 | `shots\ev_f8_cn_jp.png` |

### 3.3 回退 env A/B（`work\gates\f8rollback\`）

| 回退 | 结果 |
|---|---|
| `DQ4_F2MENU12_TITLEBOOK=0` vs P0 基座（同 recipe 15 帧） | **PASS：15/15 帧逐字节相同**（diff=0） |
| `DQ4_F2MENU12=0`（legacy 全关） | 差异只在左侧 S1 菜单内（bbox=(33,20)-(102,62)，window box (24,14)-(104,72)，outside=0；=12px→8px 的预期回归，不是本线引入的错误） |

### 3.4 CN 5 场景 × 4 档（P0 QA 冻结参考逐字节对比，`work\gates\cn_compare.txt`）

| 档 | 运行 | 与 P0 候选（AE61EA4B）参考 PNG 对比 |
|---|---|---|
| 1x | PASS 5/5（43.62 s，end frames 一致） | **97/97 PNG sha256 全同，diff=0** |
| 4x | PASS 5/5（41.86 s） | **97/97 diff=0** |
| 8x | PASS 5/5（64.75 s） | **97/97 diff=0** |
| 1x_soft | PASS 5/5（27.57 s） | **97/97 diff=0** |

（参考：`p0-qa-merge\work\cn\cand\<tier>\shots`，P0 QA 已与冻结 M2+M3 清单一致。合计 **388/388 PNG 逐字节相同**。）

### 3.5 其余回归

| 门禁 | 结果 | 证据 |
|---|---|---|
| `--panel-selftest` | **PASS=172 FAIL=0** | `work\gates\misc\panel_selftest.txt` |
| `--name-input-shot` | **PASS=177 FAIL=0**（72 PNG） | `work\gates\misc\name_input_shot.txt` |
| nameflow（20 项） | **PASS=20 FAIL=0** | `work\gates\names\nameflow.log` |
| nameflow8（25 项） | **PASS=25 FAIL=0** | `work\gates\names\nameflow8.log` |
| 回标题流程（62 项，含双卡） | **PASS=62 FAIL=0** | `work\gates\names\title_return.log` |
| F5/F9 + 双卡（`--quickstate-test 3`，GL+DS） | GL exit=0 / DS exit=0xC0000005（**P0 基线既有的 DS quickstate 退出 AV**，P0 QA 报告已记录 FINAL21–24 同样现象）；两边 `[quickstate-test] FAILS=0`、双卡 sha 不变 | `work\gates\qsave\qsave_summary.json` |
| 组包自检 | **PASS**：从 `bin\final\` 用相对路径 `data\...` 跑 CN 标题 1x/4x 各 exit=0，最终帧与矩阵候选帧 diff=0；`SHA256SUMS.txt` 47 项全部校验通过 | `work\pkg_smoke\`、`bin\final\SHA256SUMS.txt` |

### 3.6 静态/纪律审计

| 项 | 结果 |
|---|---|
| 源码差异 | **仅 `src\f2menu12.cs`**；其余 60 个 .cs 与 `perfdiag.cs` 与 P0 基座 sha256 完全相同 |
| 数据/字库/译文播件 | `data\fontdb\fontdb_font2.bin`、`font1_8x14.bin`、`fontdb_extras.bin`、`data\cntext\cntext_inject.bin`、`uitranslate.bin`、`data\nameinput\*`、`save\*.mcr` 全部自 P0 包**逐字节复制**（`sha256` 见包内 `SHA256SUMS.txt` 与 `work\static_audit.txt`） |
| 宽屏/其它文件 | `ws.cs`、`gpu*.cs`、`nameinput*.cs`、`audio*.cs` 等零改动 |
| 唯一写入范围 | 本目录；live `D:\DQ4_PC_CN` 与 `pcport\src`、`pcport\build\dq4pc.exe`、其它 agent 目录全程未写（P0 包/状态只读引用） |

## 4. 交付物（本目录）

```
build\tmp\adventure-book-font2\
├─ bin\cand\dq4pc.exe        ★ 候选 exe（EAF05277…）
├─ bin\final\                ★ 完整候选包（P0 运行期包 + 候选 exe + docs/patch/shots/rollback/SHA256SUMS）
├─ patch\adventure-book-font2_vs_P0.patch   源码 unified diff（1 文件）
├─ patch\f2menu12.cs                        修改后完整文件
├─ docs\ADVENTURE_BOOK_FONT2_REPORT.md       本报告
├─ docs\ADVENTURE_BOOK_FONT2_DEPLOY_ROLLBACK.md  部署/回退
├─ shots\ev_*.png           1x/4x base-vs-cand、右窗放大、JP、有书卡、F8、用户截图对照
├─ work\matrix\             base/cand × CN/JP × 1x/4x × 空卡/有书卡 原始截图（16 组）
├─ work\gates\              门禁日志/截图/对比结果（title_matrix_compare、cn_compare、f8rollback、names、qsave、misc）
├─ build\tree\              候选源码树（P0 src + 仅 f2menu12.cs 修改）+ csproj
├─ build.ps1 / tools\       构建、矩阵、门禁、对比、证据合成脚本（可复跑）
└─ build.txt / logs\        构建哈希/日志
```

## 5. 复跑

```powershell
$W='D:\dq4-kit\dq4-port\pcport\build\tmp\adventure-book-font2'
# 1) 构建（便携 .NET 8.0.428；SC/R2R，与 P0 包同参数）
& "$W\build.ps1" -R2R
# 2) 标题 1x/4x × CN/JP × 空卡/有书卡 矩阵 + 基座对比 + 布局指标
& "$W\tools\run_title_matrix.ps1"
& python -X utf8 "$W\tools\cmp_title_matrix.py"
# 3) F8 CN<->JP + 回退 env A/B
& "$W\tools\gate_f8_rollback.ps1"
# 4) CN 5/5 × 4 档（跑候选；与 P0 QA 参考 97/97 逐字节对比）
& "$W\tools\gate_cn.ps1"
# 5) panel/nameui/nameflow/nameflow8/回标题/F5-F9
& "$W\tools\gate_names.ps1"
& "$W\tools\gate_qsave2.ps1"
# 6) 组包 + 哈希
& "$W\tools\assemble_final.ps1"
```

## 6. 未做 / 边界（给 lead）

1. **左侧主菜单**按 lead 裁决 A 保持现状（P0 基座里它本来就是 font2 12x13，非 font1 8x14），
   本次零改动；若日后确实要退回 8x14 需另开改动（`DQ4_F2MENU12_WINS` 可临时 A/B）。
2. **大书列表窗**（点选插槽后显示书名/等级/时间的大窗）按任务要求不切，仍 8px；
   实测其窗口身份（wx=8,wy=64）与本窗不同，未受 S4B 门控影响（CN 5/5 的 churchsave 场景逐字节一致）。
3. 本窗内容固定 3 字/行；「4 字书名」场景不在此窗（见 §2.1）。若译文变更需同步 `RowChars`。
4. DS 渲染器 `--quickstate-test` 退出码 0xC0000005 为 P0 基线既有（P0 QA 已记录），本线未加深。
5. 未在 live `D:\DQ4_PC_CN` 实测部署（按纪律由 lead/用户执行）；包内为可直接替换的 exe + 同源运行期文件。
