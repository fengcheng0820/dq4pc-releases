# textfix-merge REPORT —— 四项文本修复总合并（最终文本候选）

- 执行：agent `textfix-merge`（delegated by `lead`），2026-12-07 23:01 起（Asia/Shanghai）
- 工作目录 / **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\textfix-merge\`
  （未改 live `D:\DQ4_PC_CN`、未改 `pcport\src` / `pcport\build\dq4pc.exe`、未改镜像/BIOS/
  记忆卡/存档/其它 agent 目录；所有测试 exe/数据/卡/state 均为本目录私有副本或只读引用）
- 基线 build：DQ4 PC FINAL **M2+M3+M4**，`dq4pc.exe` sha256
  **`6F1330C036899841B5CAF6063061B038D22AC94A49D8F0E2D5D537F2A5059950`**，166,008,934 B
- 候选 build：`dq4pc.exe` sha256
  **`5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3`**，166,008,934 B
- 判定：**PASS**（合并 exe 可由基线源码 + 两个源码补丁在 .NET 8.0.428 上确定性重建；
  CN5×4 档 388/388 PNG 与基线逐字节相同；四项修复逐项实机/像素/文本级验证通过；回退 7/7 通过）

---

## 0. 结论（先看这里）

| # | 目标 | 结果 | 关键证据 |
|---|---|---|---|
| 1 | **exe 合并**：records interp 1 行 + glyph settings 源码补丁，基于 final-m2m3m4 源码、.NET 8.0.428 重建 | **✅** `5E730582…`，166,008,934 B；控制构建（未改源码）**逐字节 == 6F1330C0** | `work/audit_exe.txt`、`work/publish_*.log` |
| 2 | 两个逻辑都在 / 只改预期 | **✅** 源码树仅 `interp.cs` + `settings.cs` 两文件不同（61 文件中）；`interp.cs` 与 records 交付的补丁后源码 sha256 逐字节相同 `4A2050FC…`；exe 中 IL 常量 `0x8014363C` 仅出现在 interp/merged 构建 | `work/audit_exe.txt` |
| 3 | **侧车合并**：v160 + speed rec234/rec578（候选 A）+ records 单位 #17/#21 | **✅** 17,981 条、1,485,766 B（大小不变）；相对 v160 仅 **22 字节**（16 speed + 6 units）；相对 v161 仅 6 字节；`是`（0x48B06799 rec233）逐字节未动 | `work/cntext_inject_merged.bin.audit.txt` |
| 4 | uitranslate 用 speed 18 条表 | **✅** 446 B / 18 条 / `28D55299…`；运行日志 `entries=18`、`patch @0x102C80`（快/慢） | 速度窗验证 |
| 5 | fontdb 用 glyph 两文件 | **✅** `fontdb_font2.bin` 仅 3 B 差（GBK D3CE「游」记录，长度不变）、`font1_8x14.bin` 仅 2 B 差；解码 == 面板内嵌表改后位图（点上一行、笔画数不变 45→45） | `work/verify_source.txt` |
| 6 | 标题第 4 行 | 无缺陷、无需合并：未改任何标题数据 | — |
| 7 | **CN5/5 × 四档**（DS1x/DS4x/DS8x/soft1x） | **✅ 388/388 PNG 与 6F1330C0 基线逐字节相同**；每档 `RESULT: PASS (5/5)`、结束帧精确、`cn_glyphs_used=1860` | `qa/work/cn/cn_summary.json`、`qa/logs/qa_cn.out` |
| 8 | CN 文本/字体计数 | **✅** 120 项中仅 20 项为**预期**差异（uitranslate 第 18 条 `entries 17→18`，battle 场景 `patches/fastscans 7→8`），其余全同 | `qa/logs/cn_textstats_expected.out` |
| 9 | **速度窗** 1x/4x：快/慢/消息速度 + 3 行改成「更改/消息/速度」 | **✅** 像素差只落在文字 bbox（见 §4.3）；文本窗日志逐字节等于侧车记录（更改/消息/速度、消息速度；`是` 保留） | `evidence/speed_*_compare.png` |
| 10 | **战绩** 1x/4x：称号「评价未定」、单位「小时/次」（0小时11分、3次 写法） | **✅** 1x/4x 均修复；文本窗日志 = `评价未定`、`小时`、`次` 精确 CN 码；与 records 交付证据 PNG **sha256 完全相同**；JP 画面 0 像素差 | `evidence/senreki_*_compare.png` |
| 11 | **设置「游戏」游字干净** | **✅** 面板第 4 页 1x 只差 **2 px**、4x 只差 **32 px**（=2px×4²），且 4 张面板截图与 glyph 交付证据 **sha256 完全相同**；`--panel-selftest PASS=172 FAIL=0` | `evidence/panel_you_*_zoom.png` |
| 12 | JP title | **✅** 7/7 PNG 与基线逐字节相同，`[end] frames=2110` 两侧一致 | `evidence/title_jp_compare.png` |
| 13 | name / panel / synth | **✅** nameflow 20/20、name8 25/25（base vs cand 0 回归）、panel 172/0、synth WAV `A95FFED6…` 双方相同、`frames=8502` | `qa/logs/name*.out` |
| 14 | F5/F9、双卡 | **✅** 真窗口 F5/F9 双卡：saves=3 / loads=2 / audio state-load flush=1、`deviceIdle=0ms stateLoads=1`；headless quickstate `FAILS=0`、两卡 hash 不变；标题返回门禁双卡两卡重挂载、hash 不变（62/62） | `qa/logs/f5f9_merge.json`、`qa/logs/gate_title.out` |
| 15 | 回退 | **✅** 回退资产 == 6F1330C0/v160/基线 fontdb；用回退资产组装后实测恢复到旧行为（价价定定、0时间/0回、日文速度窗、旧「游」），7/7 PASS | `qa/work/rollback/rollback_summary.json` |
| 16 | 纪律 | **✅** 任务开始后 `pcport` 内本目录外 0 文件被修改；live D 0 修改（exe 仍 6F1330C0）；wide 未碰 | §7 |
| **总判定** | | **PASS** | `work/verification_summary.json` |

---

## 1. 输入（只读）

| 输入 | 文件 | sha256 / 说明 |
|---|---|---|
| 速度窗 | `textfix-speed\deliver\cntext_inject_v161.bin` | `B7DC8A41…642DE`，1,485,766 B（候选 A：rec234 3 行 + rec578 标题 + 快/慢表） |
| 速度窗 | `textfix-speed\deliver\uitranslate.bin` | `28D55299…38838C`，446 B，18 条（新增 快/慢 raw 串） |
| 速度窗回退 | `…\rollback\cntext_inject_v160.bin` / `uitranslate_v160.bin` | `94876D87…1FEF11` 1,485,766 B / `7E22C1CB…E087D8` 376 B |
| 游字 | `textfix-glyph\deliver\dq4pc_textfix.exe` | `2D4FF7B6…31D58`（=6F1330C0 + 8 B 二进制补丁） |
| 游字 | `textfix-glyph\deliver\data\fontdb\fontdb_font2.bin` / `font1_8x14.bin` | `239519C2…F41FEA32` 1,197,177 B / `51224711…E85AC1EE` 51,666 B |
| 游字 | `textfix-glyph\deliver\patch\settings_glyph_you.patch` | settings.cs 两段 base64 表「游」条目（2 行） |
| 战绩 | `textfix-records\deliver\dq4pc_recordsfix.exe` | `FC74510C…A238B08`（=源码 + 1 行 interp 钩子，.NET 8.0.428 构建） |
| 战绩 | `textfix-records\deliver\data\cntext_inject_units_optional.bin` | `9FDEBAE5…4426C6`（相对 v160 仅 6 字节：#17 回→次、#21 时间→小时） |
| 战绩 | `textfix-records\deliver\patch\interp_senreki_counter.patch` | interp.cs 1 行（仅 CN 模式） |
| 源码基线 | `final-m2m3m4-merge\src`（61 文件） | control 构建 == 6F1330C0，证明该树 + SDK 8.0.428 + 同参数可确定性复现 |
| 构建 SDK | `textfix-records\dotnet`（portable .NET SDK 8.0.428，只读引用） | `dotnet --list-sdks` → `8.0.428` |

标题第 4 行：上游确认无缺陷，本任务不改、不测新文本（保持基线）。

---

## 2. exe 合并（源码 + 构建 + 逐字节审计）

### 2.1 源码改动（仅 2 个文件）

1. `src/interp.cs` —— 在 `Interp.Run()` 的 `if (_hooks && FontService.Active) {` 块首插入 records 交付的 1 行钩子
   （含 11 行注释）：
   `if (pc == 0x8014363Cu && CnText.RuntimeOn) c.gpr[5] = c.gpr[5] + 1u;`
   → 合并后 `interp.cs` sha256 = **`4A2050FC…9F66`**，与 textfix-records 交付的补丁后源码**逐字节相同**。
2. `src/settings.cs` —— glyph 交付的 2 条 base64 表行（`CjkB64` 8x14 与 `F2CjkB64` 12x13 的 U+6E38「游」）：
   - 8x14：`row1 00→04, row2 25→21`（把压住横杠的点上移 1 行）
   - 12x13：`row0 000→008, row1 089→081`（同上）
   - 两表各 219 字，逐字比较**只有 U+6E38 变**；8x14 墨点数 **45→45**（未删笔画）。
   - 解码后 == 交付的 fontdb「游」记录位图（见 §3.3）。

其余 59 个源码文件与 `final-m2m3m4-merge\src` 逐字节相同（`work/audit_exe.txt`）。

### 2.2 构建（与上游完全相同的方式）

- SDK：portable **.NET 8.0.428**（`textfix-records\dotnet`，与 final-m2m3m4 构建时同版本）
- 工程：`Dq4Pc.TextfixMerge.csproj`（= `Dq4Pc.M2M3M4.csproj` 原样，AssemblyName `dq4pc_merged`，net8.0-windows/x64，Deterministic=true）
- 参数：`dotnet publish -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true
  -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=false -p:PublishReadyToRun=true`
- 构建 4 份（同一 SDK/参数）：

| 构建 | 源码 | sha256 | 大小 |
|---|---|---|---|
| control | 纯净 final-m2m3m4 树 | **`6F1330C0…9950`（== 出货 exe）** | 166,008,934 |
| interp-only | +interp 钩子 | `57C88BA7…F5B2` | 166,008,934 |
| settings-only | +settings 游字 | `A6BC146A…4626` | 166,008,934 |
| **merged（候选）** | +两者 | **`5E730582…2BE3`** | 166,008,934 |

> 关键控制：**未改源码重建 == 6F1330C0 逐字节相同**，证明工具链/参数/源码树可确定性复现；
> 因此候选 exe 的差异只可能来自上述两个源码补丁。

### 2.3 逐字节审计（`work/audit_exe.txt`）

- `settings-only` vs `control`：78 B = **8 B glyph payload（正好是 glyph 交付 PATCH_MANIFEST 的 8 个 offset/old/new 单字节）**
  + 70 B 构建元数据（5 段：3 B / 16 B / 4 B / 16 B / 31 B，均为确定性构建的内容相关 hash/调试 GUID 产物，两处 16 B 为同一值）。
- `merged` vs `interp-only`：79 B = **同样的 8 B glyph payload**（offset +32，即 dq4pc.dll 因新增 IL 分支产生的布局位移）
  + 71 B 同类元数据 → 证明 merged 在 records 构建之上**确实带有 glyph 修复**。
- IL 常量 `ldc.i4 0x8014363C`（records 钩子判据）：control=0、settings=0、interp=1、merged=1
  → 钩子分支只存在于 records 相关构建。
- 两条 settings base64 行的 old/new 各在 exe 中 2 份副本；merged 中旧串 0 份、新串 2 份（旧串完全被替换）。
- `merged` vs `settings-only` 有约 70.3 MB 字节差：这是 **R2R 编译代码在方法大小变化后的布局位移**（确定性、可复现；
  同一对构建 control↔interp 也如此），不是逻辑/数据改动；行为等价性由 §4 的全部门禁验证。
- 结论：**merged exe = 6F1330C0 源码 + records 1 行 + glyph 2 表；除交付的 8 B glyph payload 与构建 hash 元数据外无其它字节变化。**

---

## 3. 数据合并（只动目标记录/字形）

### 3.1 侧车 `data\cntext\cntext_inject.bin`

- 以 **v160**（`94876D87…`）为基，逐记录应用：
  - speed rec234 `0x48B067AB`（0x48B/idx 067AB，23 B，长度不变）：`　消息{7F02}　速度{7F02}　变更`
    → `　更改{7F02}　消息{7F02}　速度`（仍是 3 行、3 个行首全角空格、2 个 7F02、23 B 等长）
  - speed rec578 `0x48C07BB1`（9 B）：`显示速度` → `消息速度`（候选 A；B 变体未采用）
  - records 单位 `0x47E0036F`（3 B）：`回` → `次`
  - records 单位 `0x47E00394`（5 B）：`时间` → `小时`
- 合并后：**17,981 条 / cmap 2,867 / 1,485,766 B（与 v160、v161 相同）**
- 字节级：与 v160 差 **22 B**（units 6 B @0x160318-19/0x160326-29；rec234 12 B @0x16437D-90；rec578 4 B @0x167F2D-30），
  与 v161 差 **6 B**（只有 units）→ 说明合并 = v161 + units，且 records 记录体两两不重叠、无其它记录受影响。
- **`是`（rec233 `0x48B06799`，`　是`）与 v160 逐字节相同**（速度窗第 4 行保留「是」）。
- 候选 A 采用：标题改「消息速度」。

### 3.2 uitranslate 表 `uitranslate.bin`

- 直接采用 speed 交付的 18 条表：446 B，sha256 `28D55299…`（基线 17 条 376 B）。
- 新增条目 = 速度滑条两端 raw 静态串（HBD 容器 1299/sub15/type46/off 2104，VA 0x80102C80）：
  `はやい…おそい`（33 B，带结尾 `\n`）→ `快…慢`（33 B）。运行日志 `entries=18`、`patch @0x102C80`（首帧前完成）。

### 3.3 fontdb（glyph 两文件）

- `fontdb_font2.bin`（1,197,177 B）相对基线只差 **3 B** @928632..928634（`cc1c85→18734c`，GBK `D3CE`「游」记录，
  仍 35 B → 后续记录偏移零移动）；其余 21,790 条记录逐字节不变。
- `font1_8x14.bin`（51,666 B）只差 **2 B** @44807..44808（`0025→0421`，固定 14 B 槽）；其余 2,868 条不变。
- 与面板内嵌表交叉核对（`work/verify_source.txt`）：
  - 面板 12x13 表 U+6E38 改后位图 == fontdb 记录解码位图（13 行逐位相同）
  - 面板 8x14 表 U+6E38 改后位图，行 0..2 == font1 记录解码；其余行为**既有**面板/侧车差异（行 3/5/9，改前改后完全一致，未新增差异）
  - 即：设置面板与游戏内文本走的是**同一份修好后的「游」位图**。

### 3.4 未改

标题第 4 行、`是` 行、其它 17,977 条侧车记录、uitranslate 原 17 条、fontdb 其它 21,790/2,868 个字模、面板其它 218 字、
任何 HBD/镜像/启动器/wide 相关文件：均未改动。

---

## 4. 验证

所有测试都在本目录私有副本上执行（`qa\bin\base` = 6F1330C0 + 出货数据；`qa\bin\cand` = 候选）。

### 4.1 构建可复现 / exe 审计 —— PASS

见 §2.2/§2.3；`work/audit_exe.txt`。

### 4.2 CN 5 场景 × 4 档 —— PASS（388/388 PNG）

- 档位：DS1x / DS4x(1024×960) / DS8x(2048×1920) / soft1x，场景 prologue/church/menu/churchsave/battle。
- 候选与**现场重跑的 6F1330C0 基线**：每档 `manifest A=97 B=97 union=97 diff=0` ×4 档 = **388/388 逐字节相同**；
  与冻结的 M2+M3 基线 manifest 同样 `diff=0`（存在该 manifest 的档位）。
- 每档 `RESULT: PASS (5/5 scenes passed)`，结束帧 10301/8321/8762/8100/10928 全部精确；
  `cn_glyphs_used: 1860` ×4（与基线相同），`cnfont active=1`。
- CN 文本计数 120 项：仅 20 项为预期 uitranslate 差异（`entries 17→18`；battle 的 `patches/fastscans 7→8`），
  `cntext` 命中数、`cnfont` 各计数、`font1atlas` 全部与基线相同。
- 证据：`qa/logs/qa_cn.out`、`qa/work/cn/cn_summary.json`、`qa/logs/cn_textstats_expected.out`。

### 4.3 速度窗 1x / 4x —— PASS

复现：`state_battle1` → `--press 1:6:120`（遇敌）→ `600:5:10`（→）→ `700:13:10`（○），f880 稳定；1x soft / 4x DS(4/4)。

| 检查 | 基线 6F1330C0 | 候选 | 结论 |
|---|---|---|---|
| f600 前（UI 出现前） | — | — | **0 px**（1x/4x） |
| f700（左窗出字后） | 消息/速度/变更 | 更改/消息/速度 | diff 215 px（1x）/3440 px（4x），bbox 仅左窗文字 |
| f740 / f860（滑条窗稳定） | 显示速度 + はやい/おそい | 消息速度 + 快/慢 | diff 590/9440 px，bbox=(24,156)-(207,198)（1x）/×4；数字行/边框/背景 0 差 |
| 文本窗日志 | — | `更改/消息/速度`、`消息速度`、`是` | 与侧车记录 CN 码**逐字节相同**（`[textbuf] alloc` head 精确匹配） |
| uitranslate | 17 条 / `entries=17` | 18 条 / `patch @0x102C80` = `…E048E64C…`（快/慢） | PASS |
| 差异帧 | — | 89 采样帧中 28 帧有差（f610..f880，均为文字区） | 稳定、无闪烁/重绘 |

证据：`evidence/speed_1x_compare.png`、`evidence/speed_4x_compare.png`（左基线右候选）。

### 4.4 战绩（戦歴）1x / 4x —— PASS

复现：`pre_senreki` + `--press 10:0:3`（Select 打开戦歴），f120。

| 检查 | 结果 |
|---|---|
| 称号匾额（CN，1x/4x） | 基线 `价价定定` → 候选 **`评价未定`**（1x diff 408 px / 4x 6528 px，仅文字区） |
| 单位 | 基线 `0时间 7分 / 0回` → 候选 **`0小时 7分 / 0次`**（「0小时11分」「3次」同写法；数值随存档） |
| 文本级 | `[textbuf]` 精确 CN 码：`评价未定`(0x47F026E6)、`小时`(0x47E00394)、`次`(0x47E0036F) 全部逐字节命中 |
| 与 records 交付证据交叉 | 候选 exe + v160 侧车跑出的 final.png sha256 = **`79B4F307…`**，与 textfix-records 交付的 `candidate_senreki_cn_1x.png` **完全相同** |
| JP 模式 | 与基线 **0 px 差**（修复仅 `CnText.RuntimeOn` 生效） |
| 4x | 同 1x 修复（DS res4/scanout4，diff bbox ×4） |

证据：`evidence/senreki_1x_compare.png`、`evidence/senreki_4x_compare.png`。

### 4.5 设置面板第 4 页「游戏」游字 —— PASS

- 离屏渲染：`--panel-shot --panel-page 4 --panel-scale {1,4} [--panel-font2 menu]`（12x13 与 8x14 两套表）。
- 候选 vs 基线：1x **2 px**（菜单 12x13：bbox (33,89)-(33,90)；默认 8x14：bbox (31,89)-(31,90)）
  / 4x **32 px**（=2×4²）→ 与设计「点保留、上移 1 行」完全一致；无其它像素变化。
- 4 张候选面板截图与 textfix-glyph 交付证据 `cand_p4_*` **sha256 完全相同**（重建源码 == 交付二进制补丁的渲染）。
- `--panel-selftest`：**PASS=172 FAIL=0**。
- 游戏内 12x13 路径：交付 fontdb 记录解码 == 面板修后位图（§3.3）；CN5 的 97 帧不含「游」，故无回归。

证据：`evidence/panel_you_1x_menu_zoom.png`、`panel_you_1x_default_zoom.png`（左基线右候选，8×放大）、
`evidence/panel_p4_4x_menu_compare.png`。

### 4.6 JP title —— PASS

`title_game_jp` 快照 60 帧：候选 vs 基线 **7/7 PNG sha256 相同**，`[end] frames=2110 cycles=1191053119` 两侧完全一致。
证据：`evidence/title_jp_compare.png`。

### 4.7 name / panel / synth —— PASS

| 项 | 结果 |
|---|---|
| nameflow（20 项：typed EN/JP、空名默认男/女、预填男/女、mode-8 fail-safe） | **20/20 PASS**（`qa/logs/nameflow.out`） |
| name8（25 项：主角 4 字 base-vs-cand 0 回归、mode-8 8 槽镇名写入 16 B、7 字拒绝） | **25/25 PASS**（`qa/logs/name8.out`） |
| ESC / 回标题 / 双卡（62 项 T1/T1p/T1d/T1c/T2/T4/T5） | **62/62 PASS**（`qa/logs/gate_title.out`） |
| panel 自检 | PASS=172 FAIL=0 |
| SPU synth 一致性 | 候选 = 基线 = `A95FFED686DEA6D13806F5DBB2C19C0B829C0A2E0A85186302D09422B53929D7`，`[end] frames=8502` 双方相同 |

### 4.8 F5/F9 + 双卡 —— PASS

- 真窗口（`--window --gpu-hw`，`--memcard`+`--memcard2` 双卡挂载），真实按键 F5×2 / F9：
  `exit=0`、`[state] saved`=**3**、`[state] loaded`=**2**、`[audio] state load -> output ring flushed`=**1**、
  `[audio] audiofix stats: … deviceIdle=0ms … stateLoads=1`（与终验预期一致）。
- headless quickstate 双卡回环：`[quickstate-test] FAILS=0`，两卡文件 hash 前后不变。
- 标题返回门禁 T1d：两张私有卡都重新挂载、两卡 hash 不变。
- 证据：`qa/logs/f5f9_merge.json`、`qa/logs/f5f9.out`、`qa/logs/gate_title.out`。

### 4.9 回退 —— PASS（7/7）

用 `bin\final\rollback\` 资产组装回退包实测：

| 检查 | 结果 |
|---|---|
| 回退 exe == 6F1330C0 / 侧车 == v160 / uit == v160 / fontdb == 基线 | 4/4 PASS（sha256 逐一相同） |
| 回退后战绩画面 vs 6F1330C0 基线 | **0 px 差**（`价价定定`、`0时间/0回` 复现） |
| 回退后速度窗 vs 基线 | **0 px 差**（`消息/速度/变更`、`显示速度`、`はやい/おそい` 复现） |
| 回退后面板「游」 | 与候选差 2 px（旧位图复现） |

证据：`qa/work/rollback/rollback_summary.json`。

### 4.10 wide / 范围外

- 源码差异仅 `interp.cs` + `settings.cs`；`ws.cs`、`gpu*.cs`、启动器均未改；`bin\final` 不打包 wide 启动器。
- wide/16:9 未测（按任务范围），本合并对 wide 无影响（无相关代码/数据变化）。

---

## 5. 候选文件 / 部署 / 回退

`bin\final\`：

```
dq4pc.exe                         5E730582…2BE3   166,008,934 B   （= 基线源码 + 两个源码补丁，SDK 8.0.428 重建）
uitranslate.bin                   28D55299…38838C          446 B   （18 条：+快/慢）
data\cntext\cntext_inject.bin     468AEAFB…C0049C    1,485,766 B   （v160 + speed A + units）
data\fontdb\fontdb_font2.bin      239519C2…F41FEA32  1,197,177 B   （只差 3 B：游）
data\fontdb\font1_8x14.bin        51224711…E85AC1EE     51,666 B   （只差 2 B：游）
patch\                            源码/记录级补丁与 TSV（可复现）
docs\                             报告 / 部署回退 / SHA256SUMS / 验证汇总 / 构建·数据审计
rollback\                         6F1330C0 exe + v160 侧车/uit + 基线 fontdb（回退实测用）
```

最小部署：用上述 5 个运行时文件覆盖同名文件（`dq4pc.exe`、`uitranslate.bin`、`data\cntext\cntext_inject.bin`、
`data\fontdb\fontdb_font2.bin`、`data\fontdb\font1_8x14.bin`）→ 详见 `docs\DEPLOY_ROLLBACK.md`。
回退：用 `rollback\` 同名文件覆盖回去（见 §4.9 实测）。

---

## 6. 证据索引（相对 `build\tmp\textfix-merge\`）

| 路径 | 内容 |
|---|---|
| `work/audit_exe.txt` | 4 份构建逐字节审计（可复现性 / 两个补丁 / payload / IL 常量 / 源码树） |
| `work/publish_control.log`、`publish_interp.log`、`publish_settings.log`、`publish_merged.log` | 构建日志 |
| `work/verify_source.txt` | settings 两表/两数据文件 diff + 面板表与 fontdb 位图交叉核验 |
| `work/cntext_inject_merged.bin.audit.txt` | 侧车记录级/字节级合并审计（17,981 条、22/6 B 差、rec233 未动） |
| `work/verification_summary.json` | 全部门禁机器可读汇总 |
| `qa/logs/qa_cn.out`、`qa/work/cn/cn_summary.json` | CN 5×4 全量（388/388 PNG、结束帧、glyph 数） |
| `qa/logs/cn_textstats_expected.out` | CN 文本计数 20 项预期差异核验 |
| `qa/logs/run_targeted.out`、`qa/work/targeted/targeted_summary.json` | 速度窗/战绩/面板/JP title/synth/quickstate（44 检查） |
| `qa/logs/gate_title.out` | ESC/回标题/双卡 62 检查 |
| `qa/logs/nameflow.out`、`qa/logs/name8.out` | 取名门禁 20/20、25/25 |
| `qa/logs/f5f9.out`、`qa/logs/f5f9_merge.json` | 真窗口 F5/F9 双卡 + audio state-load flush |
| `qa/work/rollback/rollback_summary.json` | 回退 7 检查 |
| `evidence/speed_1x_compare.png`、`speed_4x_compare.png` | 速度窗 基线\|候选 对照（3× 放大 / 原生 4x） |
| `evidence/senreki_1x_compare.png`、`senreki_4x_compare.png` | 战绩 基线\|候选 对照 |
| `evidence/panel_you_1x_menu_zoom.png`、`panel_you_1x_default_zoom.png`、`panel_p4_4x_menu_compare.png` | 面板「游」8× 放大 基线\|候选 + 整页 4x |
| `evidence/title_jp_compare.png` | JP title 基线\|候选 |
| `bin/final/` | 交付包（exe + fontdb + 侧车 + uit + patch + docs/SHA + rollback） |

---

## 7. 纪律自查

- **写入范围**：仅 `build\tmp\textfix-merge\`（源码副本、4 份构建输出、QA 私有包/卡/state、证据、交付包）。
  任务开始（23:01）后 `pcport` 内本目录以外 0 个文件被修改（递归扫描）。
- **live D**：`D:\DQ4_PC_CN` 任务期间 0 文件被写，`dq4pc.exe` 仍为 6F1330C0（只读核对）。
- **其它 agent**：`textfix-speed` / `textfix-glyph` / `textfix-records` 的 deliver/rollback/tools 仅只读引用；
  SDK 只读引用（`textfix-records\dotnet`），NuGet 缓存为本目录私有副本。
- **测试唯一名**：所有运行使用本目录私有 `qa\bin\{base,cand,rollback}`、`qa\states`、`qa\cards`、`qa\work\*`，不共享写路径。
- **只改目标**：侧车 4 条记录、uit 2 条（原 17+新 1）、fontdb 各 1 字形记录、面板 2 表各 1 字形、interp 1 行；
  译文其它部分/字库其它字/面板其它字/标题第 4 行/wide 均未动。
- **不缩字不换字**：「游」保留原点并上移 1 行（墨点数 45→45）；单位仅「回→次」「时间→小时」（同义等宽，见 records 报告）。
- **wide 不碰**：源码/包均无 wide 变化，未启动 wide 测试。

---

## 8. 哈希清单

| 文件 | sha256 | 大小 |
|---|---|---|
| 基线 `dq4pc.exe`（6F1330C0） | `6F1330C036899841B5CAF6063061B038D22AC94A49D8F0E2D5D537F2A5059950` | 166,008,934 |
| **候选 `dq4pc.exe`** | **`5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3`** | 166,008,934 |
| 基线侧车 v160 | `94876D873E0FF2ED60C440FA96A3EC679462D3DE11B7934E60FB36487E1FEF11` | 1,485,766 |
| **候选侧车（合并）** | **`468AEAFB4EC0049CBEED37810B05D131C4E796E90C97F74CD187425424BFC089`** | 1,485,766 |
| 基线 uit 17 条 | `7E22C1CBF5459D89DE9EB1FC74A98FF354F0F0E40220AABF8D25F8FDCDE087D8` | 376 |
| **候选 uit 18 条** | **`28D552999C4B6E2234F27D90B576563A4AABAC48A583DD3665610B7CF338838C`** | 446 |
| 基线 fontdb_font2 | `117E230033194BDCEF569BEA1F0FD9FE8B9A5B9FB96F0E0CCA2DA1E7D7C79D93` | 1,197,177 |
| **候选 fontdb_font2** | **`239519C2543BCC790A09B43FAA6B4D722AA76BB9B5F1D70E9BE5A65AF41FEA32`** | 1,197,177 |
| 基线 font1_8x14 | `CB3DD3F215D5D6AF4C20F2AC368AF6B76D545E71453A78408ACE5D4AC1B674D6` | 51,666 |
| **候选 font1_8x14** | **`512247115359B248C7DB2DF195AD8D1F79DF360A4CEC8E5F21AAE692E85AC1EE`** | 51,666 |

（完整逐文件清单见 `bin\final\docs\SHA256SUMS.txt`。）
