# DIALOG-FONT2-ALL 报告（弹窗/确认框 font2 12x13 全量盘点与安全切换）· 候选交付

- 角色：`dialog-font2-all`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- 日期：2026-12-08 11:0x–12:0x（Asia/Shanghai）
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\dialog-font2-all\`
  （全程未写 live `D:\DQ4_PC_CN`、未写 `pcport\src` / `pcport\build\dq4pc.exe` / 镜像 / 用户存档 /
  字库 / 译文 / 宽屏 / 其它 agent 目录；基座包、state、卡、BIOS、镜像均为只读引用或本目录私有副本）
- 基座：`build\tmp\final-lite-merge\build\src`（61 个 .cs）与包 `build\tmp\final-lite-merge\bin\final`
  （`dq4pc.exe` sha256 `819DC04E99376BD528A0BF9C8505B53AEF91725B7641B4409F5548059A0AB8E2`，166,131,814 B）

## 0. 结论（先看这里）

| 项 | 结果 |
|---|---|
| **候选 exe** | `bin\cand\dq4pc.exe` **sha256 `3B07E45C7B440DDBD7B9844D6718B193B940FC1F4B77A30B51B4ACF40D820BF1`**，**166,144,102 B**（基座 +12,288 B） |
| **源码改动** | **仅 4 个文件**：`f2menu12.cs`（+42）、`win.cs`（toast/即时存档提示 font2 + 2 个 test-only 钩子）、`settings.cs`（确认弹窗 font2）、`f8toast12.cs`（长文本不截断、自动回退）；其余 **57 个 .cs 与基座逐字节相同** |
| **切换的弹窗** | ① 全部 CN toast 提示（自动存档/渲染器/贴图/语言等）→ font2 12x13 点阵，长文本/缺字自动回退矢量；② F5/F9/F7 即时存档/读档提示窗 → 原生 12x13（去掉 12x13→8x14 下采样糊字）；③ 设置面板确认弹窗（「保存更改？」/动作项二次确认）标题/正文/选项 → 12x13；④ 游戏内取名流程「性别」小窗 → 12x13 并在窗内水平居中（F2Menu12 新白名单 G1） |
| **明确不切（有实测理由）** | 商店购买/出售/通用 是·否 确认、旅馆/教会问句、教堂存档列表、记忆卡提示/插槽等**固定存档/记忆卡窗口**、取名名字预览窗、设置面板选项页——见 `docs\DIALOG_FONT2_ALL_INVENTORY.md`（白/黑名单逐项理由 + 窗口实测几何） |
| **回退（无需换 exe）** | `DQ4_TOAST_FONT2=0`（全部 toast 回旧矢量/仅 F8 点阵）/ `DQ4_QUICKNOTICE_FONT2=0`（即时存档提示回 8x14）/ `DQ4_PANEL_CONFIRM_FONT2=0`（设置确认弹窗回 8x14）/ `DQ4_F2MENU12_GENDER=0`（性别小窗回 8x14）/ `DQ4_F2MENU12=0`（整个 font2 部分切换全关）；换回基座 exe 见 `bin\final\rollback\` |
| **门禁** | **全 PASS**：性别窗 1x/4x A/B（CN 只有 83 帧、全部像素落在窗口矩形内，4x 变化像素全为精确 4x4 块；JP 逐帧 130/130 相同；env 回退 130/130 相同）、CN 5/5（**97/97 PNG 与 P0 参考逐字节相同**）、JP 标题 61/61 帧相同、设置面板自测 174/0、取名 UI 177/0、记忆卡 71/0、金手指 22/0、F5/F9 FAILS=0 双卡不变、取名流程（输入「张伟」+ 女）hero/gender 字节正确 |

## 1. 需求与判定口径

用户要求：把**所有适合**的弹出/确认窗口从 font1 8x14 换成 font2 12x13；**不能强行改长文本/固定存档/记忆卡窗口**；
逐个 1x/4x 截图、CN/JP 对照；不改译文、不碰宽屏、不做大矩阵。

判定“适合”的硬条件（全部实测取证，不靠猜）：
1. 窗口内文字**只由 font1 UI 渲染器**（0x80087284，`ra=0x80088730`）绘制 —— 因为本机制只在该渲染器
   sprite 提交点（0x80087604）替换字形/步进；
2. 12px 行**不超窗内右界**且右侧余量 ≥10px（或可用居中公式对称补齐）；
3. 窗内**不出现 8px/12px 混排**（含 ASCII 价格/数字列、问句正文混排等）；
4. 固定存档/记忆卡窗口、布局固定窗（列表/网格/状态栏）一律不动。

> 关键机制实测：对话/确认框的**问句正文**走另一条消息渲染器（0x8002D65C），F2Menu12 不覆盖。
> 因此「是/否」选项窗虽然本身是 2 字短文本，但只切它会造成 8px 问句 + 12px 选项同框混排 →
> 这些确认框整体保持 8x14（商店购买/出售、记忆卡提示、旅馆类问句均属此列，见盘点文档 B3/B6/B7/B8）。

## 2. 盘点结果

完整白/黑名单（窗口标识 `wx/wy/w/h/desc d0/map`、文本、边距、证据路径）见
**`docs\DIALOG_FONT2_ALL_INVENTORY.md`**。摘要：

### 2.1 白名单（本次切换）

| id | 界面 | 层 | 文本规模 | 12px 排版结论 |
|---|---|---|---|---|
| F1 | 全部 CN toast（自动存档/渲染器/贴图/语言…） | PC 合成层 `DrawToast`+f8toast12.cs | 18 字/行 ×≤4 行 | 窗口按 12px 文本实测宽度，左右各 10px；超 4 行或缺字**自动回退矢量**（实测长文本回退成功） |
| F2 | F5/F9/F7 即时存档/读档提示窗 | PC 合成层 `DrawQuickNotice` | 12 字=144px | 窗口 172x31，左右余 14px；1x 原生、4x 精确 4x4 块 |
| F3 | 设置确认弹窗：保存更改？/动作项二次确认 | PC 合成层 `settings.cs DrawConfirm` | 标题最长 12 字=144px、正文 7 字=84px | 窗口内容宽 202px；行 y/行距/居中与 8x14 基线**逐像素同带** |
| G1 | 取名流程游戏原生「性别」小窗 | 游戏 UI 渲染器（F2Menu12 新白名单） | 性别/男/女 | `wx=144,wy=88,48x56,map=5,d0hi=0002`：标题 12px 居中后左右余 10/12px、选项右余 20px |

### 2.2 黑名单（保持 8x14，逐项有实测理由）

商店主菜单（12px **越框 2px**）、商店商品列表（中文名+ASCII 价格混排）、商店/记忆卡/通用 是·否 选项窗
（问句来自消息渲染器 → 混排）、旅馆/教会问句（长文本消息渲染器）、教堂存档列表 / 记忆卡插槽 / 记录冒险书提示
（**固定存档/记忆卡窗口**，用户明确不动）、取名名字预览窗（城镇 8 字模式 12px 越框）、设置面板选项页
（整页 8x14 版式）、取名覆盖层帮助/错误/默认名面板（非本任务确认窗，固定版式）。
**ESC 退出确认 modal**：代码存在但 `OpenExitConfirm()` 无调用点（ESC 退出已被此前用户要求取消）→ 当前不可达，未改。

## 3. 实现（4 文件）

### 3.1 F1 — 全部 toast → font2 12x13（`win.cs` + `f8toast12.cs`）
- `ShowToast` 新增默认路径：非显式 font2 的 toast 也走 `Font2ToastRenderer`（默认开，`DQ4_TOAST_FONT2=0` 回退）；
  F8 语言提示仍由 `DQ4_LANGTOAST_FONT2` 单独控制；日志前缀 `[toast12]`（F8 仍 `[langtoast]`）。
- **健壮性修复（f8toast12.cs）**：`Wrap` 在超过 4 行时返回 null（原先会**静默截断第 5 行以后文字**），
  调用方回退原矢量 toast —— 保证「全部 toast 走 12x13」后**长文本不丢字、不截断**。实测 98 字长提示
  日志 `[toast12] fallback to GDI vector: missing=0` 并正常显示原矢量提示。

### 3.2 F2 — 即时存档/读档提示窗（`win.cs DrawQuickNotice`）
- 新增 font2 12x13 **原生点阵**路径（`Font2ToastGlyphs` + `PanelCanvas.DrawGlyph2`）：1x=12x13、
  4x=48x52 整数块；窗口 172x31、居中；不再把 12x13 下采样成 8x14 的糊字。
- 回退：短消息放不下/缺字/字库不可用/`DQ4_QUICKNOTICE_FONT2=0`/JP 模式 → 原 8x14/ASCII 路径（与基线一致）。
- [test-only] `DQ4_QUICKNOTICE_SHOT_DIR` 截图钩子（未设置=零影响）。

### 3.3 F3 — 设置面板确认弹窗（`settings.cs DrawConfirm`）
- 标题/正文/选项 用 font2 12x13；**行距保持 20px、字形下移 1px**，ink 行带与 8x14 基线逐像素同 y
  （实测标题 95..105、选项 115..125、正文 105..115、提示 135..145 全部与基座相同）。
- 按键提示行 25 字 @12px=300px > 1x 可用宽（≤248）→ 按“长文本不硬改”**保持内嵌 8x14 点阵**（清晰、非糊字）；
  窗口几何仍由提示行决定（216x68/216x88，位置不变）。
- 回退：`DQ4_PANEL_CONFIRM_FONT2=0` → 整窗 8x14（实测 ink 行列坐标与基座**完全一致**）。

### 3.4 G1 — 游戏内取名「性别」小窗（`f2menu12.cs`）
- 新增白名单 Win G1：`WX=144,WY=88,MapId=5,D0Hi=0x0002,W=48,H=56`，sprite 矩形 `x=156..184,y=88..128`；
- 标题「性别」按游戏 8px 居中规则用 `CenterX=168`（12px 行左移 4px）：base x160..175(w16) → cand
  x156..178(w23)，窗内 146..190 左右余 **10/12px**；选项「男/女」单字不位移，右余 20px；
- 行 y/行距不变（92..102 / 108..118 / 124..134），窗口边框/光标零改动；
- 回退：`DQ4_F2MENU12_GENDER=0`；JP 模式整条 CN 管线关闭 → 逐帧不变。
- [test-only] `DQ4_TOAST_TEST_MSG` / `DQ4_QUICKNOTICE_TEST_MSG`：启动 ~2.4s 后显示指定提示，供截图钩子
  确定性取证（正常游玩未设置 = 零影响）。

## 4. 验证（全部实跑；证据在本目录）

### 4.1 游戏内「性别」窗 A/B（`tools\ab_nameflow.py` / `tools\ab_nameflow4x.py`）
同一 recipe（`entry2.bin` + 取名 autotest），基座 vs 候选逐帧比较：

| 项 | 结果 | 证据 |
|---|---|---|
| CN 1x：候选 vs 基座 | **只有 83 帧有差异，全部 diff 像素在性别窗矩形 (144,88)-(192,144) 内**（bbox (156,92)-(178,134)），窗外 0 像素 | `logs\ab_nameflow_final3.txt`、`work\ab_nameflow\` |
| CN 4x（DS 原生 1024x960） | 83 帧有差异，全部在 ×4 窗口矩形内；**变化像素 100% 是精确 4x4 逻辑块**（无插值/糊边） | `logs\ab_nameflow4x_final3.txt`、`work\ab_nameflow4x\` |
| JP（--cn 关闭）1x | **130/130 帧逐字节相同** | 同上 |
| 回退 `DQ4_F2MENU12_GENDER=0` | **130/130 帧逐字节相同**（=基座） | 同上 |
| 布局实测 | 见 §3.4：标题左右余 10/12px、选项右余 20px、行 y 与基座相同 | `tools\measure_gender.py` |

### 4.2 PC 合成层弹窗

| 项 | 结果 | 证据 |
|---|---|---|
| 设置确认弹窗 1x/4x（保存更改？/动作确认） | 候选 12x13：文本行 y 带与基座**相同**、全部在窗内、标题中心偏移与基座一致（Δ0）；4x 截图 1024x960 | `shots\ev_confirm_1x_*.png`、`ev_confirm_4x_*.png`、`work\panel\measure.json` |
| 确认弹窗回退 `DQ4_PANEL_CONFIRM_FONT2=0` | ink 行带/列坐标与基座**完全一致**（8x14） | `work\panel\cand_1x_font2off\` |
| 即时存档提示 font2 vs 回退 | 1x：候选 12x13（172x31）vs 回退 8x14；DS 4x：1024x960、文字/边框像素为精确 4x4 块 | `shots\ev_quicknotice_1x_*.png`、`ev_quicknotice_ds4x_*.png`、`logs` 内 `[quicknotice] font2 12x13 …` |
| 全部 toast font2 | 1x 与 DS 4x 全帧截图；回退 `DQ4_TOAST_FONT2=0` 为原矢量路径（mode=vector） | `shots\ev_toast_1x_*.png`、`ev_toast_ds4x_*.png`、`[toast12] font2 12x13 …` 日志 |
| 长 toast 自动回退 | 98 字提示：日志 `[toast12] fallback to GDI vector: missing=0`，截图 mode=vector（不截断不丢字） | `work\notice\toast_long\` |

### 4.3 回归

| 门禁 | 结果 | 证据 |
|---|---|---|
| CN 5/5（1x soft，官方 harness） | **PASS 5/5**（27.64s，end frames 精确）；**97/97 PNG 与 P0 参考逐字节相同** | `logs\cn_1x_soft_final3.txt`、`work\cn_final3\` |
| JP 标题 A/B | 61/61 帧与基座相同 | `logs\regress_final.txt` |
| 设置面板自测 | PASS=174 FAIL=0（基座 172 + 本任务新增 2 项 font2 弹窗断言） | 同上 |
| 取名 UI / 记忆卡 / 金手指 | 177/0、71/0、22/0 | 同上 |
| F5/F9 quickstate 双卡 | exit=0、**FAILS=0**、双卡 sha 不变 | 同上 |
| 取名流程 smoke（输入「张伟」+ 选女） | hero=`E5E0E0C500000000`、genderByte=0x81，gender 窗打开→确认→记忆卡提示链正常 | `work\nameflow_typed\` |

### 4.4 纪律审计

| 项 | 结果 |
|---|---|
| 源码差异 | 仅 `f2menu12.cs`/`win.cs`/`settings.cs`/`f8toast12.cs`；其余 57 个 .cs 与基座逐字节相同（`patch\manifest.json`） |
| 包内数据 | `data\fontdb\*`、`data\cntext\cntext_inject.bin`、`data\nameinput\*`、`uitranslate.bin`、启动器/DLL 全部自基座包逐字节复制（`bin\final\SHA256SUMS.txt`） |
| live/其它 | 未写 `D:\DQ4_PC_CN`、`pcport\src`、`pcport\build\dq4pc.exe`、镜像、用户存档、其它 agent 目录；未改译文/字库/宽屏 |

### 4.5 交付包自校验（`tools\verify_package.py`，全部 PASS）

| 项 | 结果 |
|---|---|
| P1 `SHA256SUMS.txt` | **74/74 文件哈希自校验通过** |
| P2 包内运行期文件 vs 基座包 | **0 差异**（data/dll/启动器/uitranslate 逐字节相同） |
| P3 候选 exe 特征串 | `[quicknotice] font2 12x13`/`[toast12]`/`[testnotice]`/`DQ4_QUICKNOTICE_FONT2`/`DQ4_TOAST_FONT2`/`DQ4_PANEL_CONFIRM_FONT2`/`DQ4_F2MENU12_GENDER` **全部存在**；基座 exe **全部不存在**（UTF-16 串扫描） |
| P4 live `D:\DQ4_PC_CN` | **未改动**：`dq4pc.exe` sha256 仍为基座 `819DC04E…`（非本候选） |
| P5 基座包 exe | 仍为 `819DC04E…`（只读引用，未被本任务写） |

证据：`work\package_verify.json`、`logs\`、包内 `SHA256SUMS.txt`。

## 5. 交付物（本目录）

```
build\tmp\dialog-font2-all\
├─ bin\cand\dq4pc.exe              ★ 候选 exe（3B07E45C…，166,144,102 B）
├─ bin\final\                      ★ 完整候选包（基座运行期文件 + 候选 exe + docs/patch/shots/rollback/SHA256SUMS）
├─ patch\dialog-font2-all_vs_final-lite-merge.patch   源码 unified diff（4 文件）
├─ patch\{f2menu12,f8toast12,settings,win}.cs          修改后完整文件
├─ docs\DIALOG_FONT2_ALL_REPORT.md                     本报告
├─ docs\DIALOG_FONT2_ALL_INVENTORY.md                  白/黑名单盘点（窗口几何+理由+证据）
├─ docs\DIALOG_FONT2_ALL_DEPLOY_ROLLBACK.md            部署/回退
├─ shots\ev_*.png                性别窗 1x/4x 对比、确认弹窗 1x/4x 对比、即时存档提示、toast 1x/4x
├─ work\probe_*\work\panel\work\notice\…            全部原始探针/截图/日志
├─ build.ps1 / tools\                                构建与可复跑门禁脚本
└─ logs\                                              构建/门禁日志
```

## 6. 复跑（本目录内自足；基座包/state/卡只读）

```powershell
$W='D:\dq4-kit\dq4-port\pcport\build\tmp\dialog-font2-all'; cd $W
# 1) 构建（.NET 8.0.428，SC/R2R，与基座同参数）
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1 -R2R
# 2) 游戏内性别窗 A/B（1x + 4x，含 JP/回退）
py -3 tools\ab_nameflow.py ; py -3 tools\ab_nameflow4x.py
py -3 tools\measure_gender.py
# 3) PC 弹窗取证（真实窗口；基座对比用 final-lite-merge\bin\final\dq4pc.exe）
powershell -NoProfile -File tools\run_panel_confirm.ps1 -Tag cand_1x -Scale 1 -Script <panel_script_1x.txt>
powershell -NoProfile -File tools\run_panel_confirm.ps1 -Tag cand_4x -Scale 4 -Script <panel_script_4x.txt>
py -3 tools\measure_confirm.py
powershell -NoProfile -File tools\smoke_notice_env.ps1 -Tag toast_1x_f2 -Kind toast -Scale 1 -Msg <...>
powershell -NoProfile -File tools\smoke_notice_env.ps1 -Tag quick_ds4x_f2 -Kind quick -Scale 4 -Ds -Msg <...>
py -3 tools\make_evidence.py
# 4) 回归
powershell -NoProfile -File tools\regress.ps1
powershell -NoProfile -File D:\dq4-kit\dq4-port\pcport\build\tmp\p0-qa-merge\tools\run_cn_accept.ps1 -Exe ...\bin\cand\dq4pc.exe -CnFlags ...
```

## 7. 边界 / 未做（给 lead）

1. **不新增消息渲染器（0x8002D65C）钩子**：因此所有“问句 + 是/否”确认框（购买/出售/存档/删除/旅馆）保持 8x14。
   要全切需另开任务（消息文本可能是动态长句，风险另评）。
2. **固定存档/记忆卡窗口**（教堂冒险之书列表、插槽选择、记忆卡提示）按用户要求未动。
3. **ESC 退出确认 modal** 当前不可达（`OpenExitConfirm()` 无调用点，ESC 退出被取消）；未改，若重新启用按 F3 同法处理。
4. **设置面板二级选项页**仍 8x14（`OptionsFont2` 需显式 `--panel-font2 all` 才 12x13；非本任务弹窗范围）。
5. 未跑全矩阵：8x、宽屏、长 FPS、388 PNG 全量、keybind/panel/nameflow 全量门禁（按任务纪律）；已跑与本次改动直接相关的
   CN 5/5、JP、性别窗 A/B、面板/取名/记忆卡自测、F5/F9、取名流程 smoke。
6. 旅馆/教会问句无独立 state 实机取证，按“消息渲染器长文本”机制判为黑名单（与商店/存档确认同类）。
