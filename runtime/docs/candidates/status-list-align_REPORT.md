# status-list-align REPORT — 强度页左列表名字左对齐到标题「强度」ink x

- 角色：subagent `status-list-align`（delegated by `lead`），2026-12-08 10:54–11:3x（Asia/Shanghai）
- 工作目录：`D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\status-list-align\`
  未改 live `D:\DQ4_PC_CN`、`pcport\src`、`pcport\build\dq4pc.exe`、镜像/BIOS/字库/译文/侧车/存档/其它 agent 目录。
- 基座：`build\tmp\final-lite-merge`（exe `819DC04E…`，166,131,814 B）源码 + 交付包
- 一句话结论：**PASS**。强度页左上窗口（1 人 56x56 / 2 人 56x72 @(8,16)）里
  「成员名行」与「全员行」统一左对齐到标题「强度」的实际字形 ink 起点 x=28（1x 坐标）；
  ▶ 光标、数字列、等级/HP/MP、右侧详情卡全部不动；野外/战斗 HUD 名字居中、菜单角色选择窗
  居中、JP 模式全部与 819DC04E 逐像素 0 差。

## 0. 结论表

| 项 | 结果 |
|---|---|
| 候选 exe | `bin\cand\dq4pc.exe` **sha256 `31A3481770925EEA088670EB8236C17ACDBC89DA264205A9E3050BC35610C029`**，166,140,006 B（SC 单文件 / .NET 8.0.428 / PublishReadyToRun；比基座 +8,192 B） |
| 源码改动 | 仅 `build\src\namecenter.cs`（1 文件；HUD/菜单居中逻辑保留，新增强度页左列表分支） |
| patch | `patch\status_list_align_vs_819DC04E.patch`（vs 819DC04E 基座 `build\src`，可直接 `git apply`） |
| 对齐目标 | 标题「强度」2 个 8px 字按窗口水平居中 → pen x = wx + w/2 − 8 = **28**（1x）；名字行按首字形 ink 左空列反推 pen，使 ink 起点 = 28 |
| 覆盖 | 1 人/2 人窗口、2/3/4 字名、全员行、1x/4x、CN 模式；JP 模式保持基座行为 |
| 回归 | 18 场景 1x A/B：除强度页名字行外 **全部逐像素 0 差**（HUD 野外/战斗、菜单角色窗、JP 强度页、标题/教会/商店/战斗指令窗）；26 个存档场景 false-positive sweep：门控 0 次误命中 |
| 回退 | ① 运行期 `DQ4_NAMELISTALIGN=0`（只关本项，与 819DC04E 逐像素 0 差，已实测）② `DQ4_NAMECENTER=0`（关全部名字行处理，与基座 0 差，已实测）③ 整包换回 `rollback\dq4pc_819DC04E.exe` |
| 写入纪律 | 只写 `build\tmp\status-list-align\`；候选包 data/dll/字库/侧车与基座包逐字节相同（§3）；live D 未动（§7） |

## 1. 问题复现与坐标实测（全部来自运行期 trace，256x240/1x 内部坐标）

复现配方（与 name-center-fix 一致，1 人）：`town1_n2.bin --frames 520 --press 20:13:10 --press 80:6:8 --press 140:6:8 --press 200:13:8 --cn --gpu-soft`，强度页在 f=8406 建立（窗口是**单次绘制后静止**）。
2 人：`title_game_cn.bin` + 用户记忆卡副本（`--memcard`，见 §5），在标题菜单读第 1 号冒险之书，
进入教会场景后 `--press ... 1500:13:8 --press 1650:6:8 --press 1700:6:8 --press 1750:13:8`，
强度页在 f=3804 建立（伙伴：莱安 + 霍伊敏，窗口 56x72）。

### 1.1 窗口与行几何（`DQ4_NAMECENTER_TRACE=1`）

| # | 界面 | 窗口原点 | 宽x高 | 行（cursor y） | 行首 cursor x | 行 pen x |
|---|---|---|---|---|---|---|
| 1 | 强度页左列表（1 人） | (8,16) | 56x56 | 标题 cy=0 / 成员 cy=16 / 全员 cy=32 | 标题 8；成员/全员 16 | 成员/全员 pen=wx+cx=24；标题由游戏居中 pen=28 |
| 2 | 强度页左列表（2 人） | (8,16) | 56x72 | 标题 cy=0 / 成员1 cy=16 / 成员2 cy=32 / 全员 cy=48 | 同上 | 同上 |
| 3 | 野外 HUD（回归） | (192,160) | 48x64 | 名字 cy=0 | 8 | 24 字名 = 200（v=819DC04E 时居中） |
| 4 | 战斗 HUD（回归） | (8,16) | 48x64/50 | 名字 cy=0 | 8 | v=819DC04E 时居中 |
| 5 | 菜单角色选择窗（回归） | (8,32) | 64x40 | 名字 cy=16 | 16 | v=819DC04E 时居中 |
| 6 | 战斗指令窗 S2 / 强度详情卡（回归） | — | 96x72 / 88x72 | — | — | 游戏原生居中原样 |

窗口高 = 8 + 16 × 行数（标题+成员+全员）：1 人 56、2 人 72（3/4 人按公式为 88/104，见 §6 限制）。

### 1.2 标题「强度」实际 ink 起点（`DQ4_F2TRACE=1`，font1 CN 字形 sprite 坐标）

f=8406（1 人）/ f=3804（2 人）均实测：标题两字 sprite x = **28, 36**（y=18，8px 步进）→ 标题 pen/ink 起点 = 28（「强」字模 ink0=0）。
名字行 native（`DQ4_NAMECENTER=0`）实测 pen/ink 起点 = **24**；819DC04E 交付版（name-center-fix 居中）为 2 字名 32、3 字名 28、4 字名 24；「全员」行 a0 不是名表指针、旧逻辑不动它 → 一直 24。这就是用户截图里「不等宽/偏中」的来源：

| 行 | native(24) | 819DC04E 现况 | 本次候选 |
|---|---|---|---|
| 1 莱安（2 字） | 24 | 32（+8） | **28** |
| 1 安莉娜（3 字） | 24 | 28（+4） | **28** |
| 1 克里夫多（4 字） | 24 | 24（0） | **28** |
| 2 霍伊敏（3 字） | 24 | 28（+4） | **28** |
| 全员 | 24 | 24（未处理） | **28** |
| 标题 强度 | 28 | 28 | 28（不动） |

### 1.3 首字形 ink 左空列必须逐字实测（font1_8x14 侧车）

`font1_8x14.bin`（2869 字形）解析 ink0 分布：**2824 个 =0，34 个 =1，5 个 =2，1 个 =3，2 个 =4，2 个 =5，1 个无墨**。
队伍名首字（莱/雷/安/克/布/特/米/玛/爷/芙/霍/小/全）与「强/度」均为 0，但玩家可自定义主角名，
首字可能是 ink0>0 的字（如「日/申/自/肖/…」=1）。因此实现里按*实际字形*反推 pen，而不是一律 +4。

实测验证（新增 state：把 1 人档 slot0 名字注入为「日安」，日 ink0=1）：
候选 trace `[names] slot=0 ink0=1 dx=3`；1x 截图名字 ink 起点 = 28（819DC04E 为 33）→ **按字形 ink 对齐成立**。

## 2. 实现（仅 `src/namecenter.cs`，1 文件）

1. **新增强度页左列表分支**（在既有 HUD/菜单居中逻辑之前）：
   门控 = `DQ4_NAMELISTALIGN!=0 && LangToggle.CnOn && FontService.Active && w==56 && wx==8 && wy==16 && cx==16 && cy>=16 && 56<=h<=104 && (h-56)%16==0`。
   命中后：`ink0 = 首字形 8x14 字模最左墨列`（名表指针 → 2 字节大端 CN 码 → `FontService.TryResolve` → `Font1Glyphs.TryDecode`）；
   `target = wx + w/2 - 8`（标题 2 字居中 pen = 28）；`dx = target - (wx+cx) - ink0`；
   把全局行首 cursor x `[0x800FFA3C] += dx`，在打印函数返回点 `0x80088794` 前恢复（`OnPrintExit`，与旧逻辑同一机制）——
   **只平移本行名字墨迹，行尾/后续元素/窗口其它内容完全不变**。
2. **「全员」行**：a0 是窗口文本对象（非名表指针，`0x9FF4xxxx`），文本固定为「全员」，
   首字「全」的 8x14 字模 ink0=0（已实测），因此按 ink0=0 处理，同样对齐到 28。
3. **保留原逻辑**：HUD 48x64 名字行居中、菜单角色选择窗 64x40 居中、JP 模式（`LangToggle.CnOn==false`）
   以及 `DQ4_NAMECENTER=0` 行为完全不变；强度页在 JP 模式（标题 3 字「つよさ」）也走旧居中逻辑
   → JP 画面与基座逐像素 0 差。
4. **env**：
   - `DQ4_NAMELISTALIGN=0` 只关本项（回退到 819DC04E 的居中行为）
   - `DQ4_NAMECENTER=0` 关全部名字行处理（逐字节回到基座行爲）
   - `DQ4_NAMECENTER_TRACE=1` 打印 `[names]`（本项）/`[namec]`（HUD/菜单）取证日志
5. dev 状态行新增 `statalign=… statRows=… statShifted=… statInk!=0=…`。

## 3. 源码 / 补丁 / 构建 / 数据一致性

- 源码：`build\src\` = 819DC04E 基座 63 个 .cs 全量 + 仅 `namecenter.cs` 改动（其余逐字节相同）。
- patch：`patch\status_list_align_vs_819DC04E.patch`（unified diff，`git apply` 可用；`-R` 可反向）。
- 构建：`tools\build_exe.ps1 -R2R`（.NET 8.0.428 portable SDK 只读引用 `build\tmp\textfix-records\dotnet`，
  `dotnet publish -c Release -r win-x64 --self-contained -p:PublishSingleFile=true -p:PublishReadyToRun=true`）。
- 数据一致性（候选包 vs 基座包，逐文件 sha256）：`data\fontdb\fontdb_font2.bin`、`font1_8x14.bin`、
  `fontdb_extras.bin`、`data\cntext\cntext_inject.bin`、`data\nameinput\*`、`gpu_ds.dll`、`spu_ds.dll`、
  `System.Text.Encoding.CodePages.dll`、`uitranslate.bin` —— **全部 SAME（未改字库/译文/侧车）**。

## 4. 验证

工具：`tools\run_ab.ps1`（同一 state/按键/帧号，base=819DC04E 默认 vs cand=本包；`--shot-every=总帧数` 取 final 帧）
+ `tools\compare_ab.py`（逐帧像素 diff + bbox/行/窗内判定）+ `tools\measure_align.py` / `measure_rows.py`（ink 起点实测）
+ `tools\capture_4x.ps1`（DuckStation 4x）+ `tools\sweep_check.ps1`（误命中扫描）+ `tools\package_selftest.ps1`。

### 4.1 1x A/B（18 场景 × base/cand 各 2 帧；`DQ4_NAMECENTER_TRACE=1` 仅 cand）

| 场景 | 变化帧 | 变化像素 | 变化行 | 变化列 bbox | 窗内名字带以外 |
|---|---:|---:|---|---:|---:|
| stat_n2（1 人 2 字名） | 1/2 | 174 | 36–62 | x24–47 | **0** |
| stat_n3（1 人 3 字名） | 1/2 | 88 | 52–62 | x24–43 | **0** |
| stat_n4（1 人 4 字名） | 1/2 | 262 | 36–62 | x24–59 | **0** |
| stat_2p（2 人：2 字+3 字+全员） | 1/2 | 174 | 36–78 | x24–47 | **0** |
| hud_field_n2/n3/n4（野外 HUD 居中） | **0** | 0 | — | — | — |
| hud_bat_n2/n3/n4（战斗 HUD 居中） | **0** | 0 | — | — | — |
| menu_char_n2/n3（菜单角色选择窗居中） | **0** | 0 | — | — | — |
| jp_stat_n2/n3（JP 模式强度页） | **0** | 0 | — | — | — |
| title / church / shop / battle_s2 | **0** | 0 | — | — | — |

- 变化 bbox 的 x 最小值 = 24（名字区 native 起点），**x<24 的 ▶ 光标/数字列 0 变化**；标题行 y17–31 0 变化；
  等级/HP/MP/右侧详情卡/窗口边框 0 变化。
- ink 起点实测（1x，`measure_align.py`，x≥22 以避开数字/光标）：

| 场景 | 标题 | 成员名1 | 成员名2 | 全员 |
|---|---:|---:|---:|---:|
| stat_n2 base → cand | 28 → 28 | 32 → **28** | — | 24 → **28** |
| stat_n3 base → cand | 28 → 28 | 28 → **28** | — | 24 → **28** |
| stat_n4 base → cand | 28 → 28 | 24 → **28** | — | 24 → **28** |
| stat_2p base → cand | 28 → 28 | 32 → **28** | 28 → 28 | 24 → **28** |

- cand trace（`[names]`）：1 人 2 行（`dx=4`，slot0 + 全员）；2 人 3 行（`dx=4`，slot0/slot9/全员）；
  dev 行 `statRows=2/3 statShifted=2/3 statNoop=0`，`hits/shifted`（HUD 居中）仍在旧路径计 4。

### 4.2 4x（DuckStation res4/scanout4，1024x960）

stat_n2 / stat_n4 / stat_2p：diff 仅名字行（bbox x=96=24×4 起），4x 实测 ink 起点与 1x 完全一致
（标题 28、成员名/全员 28；base 对应 32/24 等）。见 `shots\ev_stat_*_4x.png`。

### 4.3 回退/等价性

| 项 | 结果 |
|---|---|
| cand + `DQ4_NAMELISTALIGN=0` vs base 默认（stat_n2/n3/n4/2p、hud_field_n2、hud_bat_n2、menu_char_n2、jp_stat_n2） | **0 像素差**（8/8 场景） |
| cand + `DQ4_NAMECENTER=0` vs base + `DQ4_NAMECENTER=0`（stat_n2/n4/2p） | **0 像素差**（3/3） |
| cand 门控 false-positive sweep（26 个存档 × 120 帧，无输入） | `[names]` **0 次命中** |
| 包自检：1x 启动（boot 快照 3600 帧）/ 4x 启动（1800 帧）/ `--quickstate-test 3` | exit=0；final 非黑；`[quickstate-test] FAILS=0` |

### 4.4 逐字 ink 对齐专项（ink0=1 的「日安」注入档）

候选 trace `[names] slot=0 ink0=1 dx=3`；1x 名字 ink 起点 28（819DC04E：33，native：25）。
证据 `evidence\ev_ink0_1_dayan*.png`、`trace_ink0_1_test.log`。

## 5. 复现

- state：`states\`（town1_n2/n3/n4、townC_*、batok_*、jptown_*、title_game_*、boot_game_cn、
  `user_dq4_cn2.mcr` 为用户记忆卡的工作副本——只为 2 人档复现，未改原卡/存档）。
- 1 人强度页：`run_ab.ps1 -Only stat_n2,stat_n3,stat_n4`
- 2 人强度页：`run_ab.ps1 -Only stat_2p`（内部即加载 `title_game_cn.bin` + 用户卡副本 → 读第 1 号书 → 开菜单→强度）
- 全量 A/B：`run_ab.ps1` → `compare_ab.py`；4x：`capture_4x.ps1`；回退：`run_ab.ps1 -Env DQ4_NAMELISTALIGN=0 -OutRoot ...`
- 构建：`build_exe.ps1 -R2R`；组包：`assemble_final.ps1`。

## 6. 限制 / 边界

- 只改 CN 运行模式（`LangToggle.CnOn`）。JP 模式标题是 3 字「つよさ」（ink 起点 24 ≠ 28），
  保持基座行为（逐像素 0 差）；若以后要 JP 也对齐需另立口径。
- 标题目标 x 用「强度」为 2 个 8px 字、按窗口水平居中的实测公式 `wx + w/2 − 8`；
  改译文导致标题字数变化时需相应改公式（当前译文固定 2 字）。
- 「全员」行按固定串首字「全」ink0=0 处理（字模实测）；若该行文案改动需复核。
- 3/4 人队伍窗口（h=88/104）门控已按公式纳入，但本机无 3/4 人存档，**未实测**。
- `font1_8x14` 侧车缺失（横压回退路径）时 ink0 回退为 0（本交付包含侧车，正常路径不受影响）。
- 未做真人窗口试玩；headless 逐帧 + 1x/4x 截图为验收依据。

## 7. 写入/侧效应核查

- 未写 live `D:\DQ4_PC_CN`：结束时 `D:\DQ4_PC_CN\dq4pc.exe` 仍 = **819DC04E…**（166,131,814 B，时间戳 2026/12/8 10:18:32 未变），
  `data\cntext\cntext_inject.bin` 仍 = 011B6B49…（未变）。
- 未改 `pcport\src`、`pcport\build\dq4pc.exe`、镜像/BIOS/字库/译文/侧车/其它 agent 目录；测试唯一名（`status-list-align` 私有 state/卡/work）。

## 8. 证据索引

| 路径 | 说明 |
|---|---|
| `bin\cand\` | **候选包**（dq4pc.exe + 运行时 data/dll + docs + evidence + rollback + SHA256SUMS.txt） |
| `patch\status_list_align_vs_819DC04E.patch` | 源码补丁（仅 namecenter.cs） |
| `shots\ev_stat_n2_1x.png` / `ev_stat_n3_1x.png` / `ev_stat_n4_1x.png` / `ev_stat_2p_1x.png` | 1x 前后对照（base 左 / cand 右，7x 放大） |
| `shots\ev_stat_n2_4x.png` / `ev_stat_n4_4x.png` / `ev_stat_2p_4x.png` | 4x DuckStation 前后对照 |
| `shots\ev_native_vs_cand_n2_1x.png` | native 左对齐起笔（24）vs 候选（28） |
| `work\ab\ab_summary.json` | 18 场景 1x 逐帧 diff 汇总 |
| `work\ab_fallback\ab_summary.json` / `work\ab_native\ab_summary.json` | 回退等价 / native 等价 |
| `work\shots4x\` | 4x 原始帧（base/cand × 3 场景） |
| `work\sweep\` | 26 存档误命中扫描日志 |
| `work\selftest\` | 包自检（1x/4x 启动、quickstate FAILS=0） |
| `work\runs\` | 逐次 trace/截图（含 ink0=1「日安」专项） |
| `tools\` | run_ab / compare_ab / measure_* / capture_4x / sweep_check / package_selftest / build_exe / assemble_final / state_patch / glyph_ink / make_patch / compose_evidence |
