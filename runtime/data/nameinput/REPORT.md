# 中文拼音取名界面 — 独立原型报告（v2：游戏底色/窗口对齐 + 键盘/手柄双模式 + 三套手柄外观）

日期：2026-12-05 · agent `nameui` · 方案依据：`docs\CHINESE_NAME_INPUT_PLAN.md`
状态：**原型完成，未接入游戏**。数据/背景全部宿主侧；只能通过调试入口进入；不传参数时游戏行为不变。

---

## 0. TL;DR（v2 增量）

1. **背景与窗口改为从真实游戏取名界面重建**：以 `build\tmp\lead\nameA\frame_04450.png`（256x240）为源，
   用 SOR 调和修复重建被窗口遮住的"蓝天+草地"背景，得到 `build\nameinput\bg_nameentry.png`；
   再把三个游戏窗口（列表窗/名字预览窗/大窗）的半透明玻璃层按行拟合 `observed = k*background + c`
   重建出**无文字窗口底图** `build\nameinput\entry_base_nameentry.png`，原型直接以它为画布底板。
   - 同位置采样色差：背景 **max|Δ|=0**（逐像素一致）；窗口内部空白点 **max|Δ|=3~7**；
   - 窗口底图（chrome）与游戏帧逐像素（排除游戏文字）对比：主窗 mean|Δ|=3.98 / p95=7；预览窗 4.83；列表窗 9.85。
2. **窗口位置/尺寸直接采用游戏实测矩形**：列表窗 x16..127 y16..55（下半被大窗遮住）、
   预览窗 x88..166 y24..47、大窗 x16..239 y56..175（含标题栏分隔线 y=73）。边框/渐变全部来自游戏帧。
3. **键盘/手柄双模式 + 自动切换**：键盘一动即键盘 UI，XInput 手柄一动即手柄 UI（状态保留、即时重绘）。
   - 键盘 UI：a-z 拼音、1-0 选候选、↑↓ 选择、←→ 翻页、Tab 换栏（候选→性别→官方名→操作）、Enter、ESC、F1；
   - 手柄 UI：**26 字母网格**（2×13，十字键选择、○/A 确认）+ 1 行候选 + 6 个动作格（退格/清空/翻页/确定/返回/帮助），
     全部提示/动作按钮使用平台符号像素图标。
4. **三套手柄外观（Xbox / PlayStation / Switch Pro）自动识别**：
   - HID 枚举（SetupAPI `GUID_DEVINTERFACE_HID` + `HidD_GetAttributes`）读 VID/PID/产品名：
     Sony `0x054C`→PS，Nintendo `0x057E`→Switch Pro，Microsoft `0x045E`/未知→Xbox；
   - 手动覆盖 `--pad-style auto|xbox|ps|switch`；窗口测试 F4 循环切换；无手柄安全降级键盘模式。
   - 确认/取消语义按平台：Xbox A/B、PS ○/×、Switch A(右)/B(下)。
5. 验收：`--name-input-shot` 自检 **PASS=90 / FAIL=0**；**26 个状态截图**（各 1x+4x）+ 状态总览 + 游戏并排/叠加/色差表/三外观对比。
6. 独立构建 `build\tmp\nameui\bin\dq4pc_nameui.exe`（814,080 B）；**未改** `build\dq4pc.exe`/镜像/记忆卡；
   无参数、`--settings-info`、`--fontdb-info`、`--panel-shot`、301 帧无头引导均与旧 exe 逐字节一致（§7）。

---

## 1. 范围与「不进游戏」保证

- 不 hook 游戏输入/名字流程；不读游戏内存/不写游戏状态；不改 `interp.cs` hook 表、`font_service.cs`、`win.cs`；
- 新入口在 `program.cs` 里位于 `Psx psx = new Psx(...)` **之前**提前 return，不创建模拟器、不加载镜像/BIOS/侧车；
- 只读加载宿主侧文件：`build\fontdb\fontdb_font2.bin`、`build\nameinput\*`；
- 无头/离屏模式不调用 XInput、不需要真实手柄（手柄输入用模拟事件驱动）；窗口模式才轮询真实 XInput。

---

## 2. 构建 / 运行

```bat
powershell -NoProfile -ExecutionPolicy Bypass -File build\tmp\nameui\build_nameui.ps1

:: 离屏：26 状态截图（1x + 4x），不需要镜像/手柄
build\tmp\nameui\bin\dq4pc_nameui.exe --name-input-shot build\tmp\nameui\shots

:: 离屏：强制某种手柄外观（用于无对应设备时验收三套 UI）
build\tmp\nameui\bin\dq4pc_nameui.exe --name-input-shot build\tmp\nameui\shots3 --pad-style ps
build\tmp\nameui\bin\dq4pc_nameui.exe --name-input-shot <dir> --pad-style auto --pad-hid-sim 054C:09CC

:: 窗口模式：键盘 + 真实 XInput 手柄自动切换；F1 帮助 / F2 截图 / F3 缩放 / F4 循环手柄外观 / ESC 退出
build\tmp\nameui\bin\dq4pc_nameui.exe --name-input-test --pad-style auto
```

数据/背景重建（PC 端，需 numpy+Pillow；用 DSH 捆绑 Python）：
```bat
<dsh-python> build\tmp\nameui\tools\make_bg_nameentry.py     :: bg_nameentry.png + entry_base_nameentry.png
py -3.13 build\tmp\nameui\tools\gen_nameinput_data.py        :: 拼音表/禁止名/官方名/8x14 ASCII 字模
<dsh-python> build\tmp\nameui\tools\make_compare.py          :: 验收对比图 + 色差表
```

---

## 3. 背景与窗口：从真实游戏帧重建（v2 核心修复）

### 3.1 方法（`tools/make_bg_nameentry.py`）

1. 源帧 `frame_04450.png`（256x240，DQ4 新游戏名字输入界面）。窗口矩形实测（含 2px 边框）：
   - 列表窗（冒险之书列表）x=16..127, y=16..55（下半被大窗遮住）；
   - 名字预览窗 x=88..166, y=24..47；
   - 大窗（标题栏+假名网格）x=16..239, y=56..175；标题栏分隔线 y=73；
   - 上下黑边 y=0..7 / 232..239（与原型一致）。
2. **背景重建**：遮住三窗后，对遮挡区做红黑 SOR 调和修复（Laplace 插值），
   `iters=1051, last_delta=0.019`；留出验证测试（对已知背景区域人为遮挡再修复）：mean|Δ|=3.07, max|Δ|=12。
   输出 `bg_nameentry.png`（256x240，含黑边）。游戏背景本身是"左侧草地绿 + 右上蓝天"的平滑渐变，修复误差很小。
3. **窗口玻璃层重建**：对每个窗口逐行做稳健线性拟合 `observed = k * background + c`
   （k=1-alpha，c=alpha*tint；文字像素按"过亮/过暗"剔除；边框按行列分别拟合），
   得到"无文字窗口底图" `entry_base_nameentry.png`：背景 + 游戏窗口的边框/深青蓝渐变/内阴影。
   逐窗 k：列表窗 0.448、预览窗 0.341、大窗 0.526（不同窗口透明度不同，均由数据拟合）。
   与游戏帧对比（排除游戏文字像素）：主窗 mean|Δ|=3.98 p95=7.0 max=41.7；预览窗 4.83 p95=9；
   列表窗 9.85 p95=48（小窗+选中高亮行，样本少）。
4. 原型渲染 = `entry_base_nameentry.png` 底板 + 我们的文字/图标/高亮；因此背景/窗口风格与游戏同位置一致，
   不同之处只剩"我们自己的 UI 内容"（游戏假名文字 vs 我们的拼音 UI）。

### 3.2 同位置采样色差表（`shots\compare_color_table.txt/.png`）

| 采样点 | 位置 | 游戏 RGB | 原型 RGB | maxΔ |
|---|---|---|---|---|
| 草地左 | (4,120) | (165,231,156) | (165,231,156) | **0** |
| 草地底 | (128,225) | (82,189,74) | (82,189,74) | **0** |
| 草地右 | (250,200) | (74,165,99) | (74,165,99) | **0** |
| 天空右 | (248,30) | (57,148,239) | (57,148,239) | **0** |
| 天空上 | (200,12) | (99,165,247) | (99,165,247) | **0** |
| 列表窗空白 | (100,18) | (82,107,123) | (84,104,122) | 3 |
| 预览窗空白 | (95,30) | (82,107,115) | (76,101,115) | 6 |
| 大窗左上 | (30,62) | (90,115,99) | (93,113,99) | 3 |
| 大窗右上 | (232,100) | (33,74,90) | (26,77,89) | 7 |
| 大窗中缝 | (30,120) | (74,107,74) | (68,106,75) | 6 |
| 大窗右下 | (230,152) | (33,82,66) | (29,79,68) | 4 |
| 大窗底右 | (232,168) | (33,82,57) | (30,80,61) | 4 |

背景像素逐点 0 误差（原型直接使用该帧未遮挡像素）；窗口内部误差 3~7（半透明拟合残差），
满足"采样点误差 ≤ 小几十"的要求。

### 3.3 界面布局（窗口位置/尺寸 = 游戏实测）

| 区域 | 游戏矩形 | 原型内容 |
|---|---|---|
| 列表窗 | (16,16)-(127,55) | 性别行（y=22）、官方名一键填入行（y=40）；键盘模式 ←→/Enter 可聚焦 |
| 预览窗 | (88,24)-(166,47) | 名字 4 槽（y=29，空槽画 ✳） |
| 大窗 | (16,56)-(239,175) | 标题栏 y=59（居中"中文名字输入" + 右上模式徽标"键盘 / 手柄·Xbox|PS|Switch"）、分隔线 y=73（来自底图）、拼音行 y=78、候选/字母区 y=96..126、标签/说明 y=131、动作区 y=145、底行 y=160 |
| 帮助弹窗 | 自绘 (16,22,224,188) | 键盘/手柄两套键位说明 + 平台图标 + 当前手柄外观 |
| 重名弹窗 | 自绘 (40,84,176,80) | 重名提示 |

字体：中文 = `fontdb_font2.bin` 12x13 2bit RLE → 8x14 横压（与 `font1atlas.cs` 同逻辑）；
ASCII/符号 = `nameui_font8.bin`（同一压缩管线，105 字形）。窗口颜色不再手调：全部来自底图。

---

## 4. 键盘 / 手柄双模式

### 4.1 键盘模式（默认）

| 键 | 行为 |
|---|---|
| a-z | 输入拼音（实时候选） |
| 1-9 / 0 | 选第一行第 1-10 个候选 |
| ↑↓ | 候选区：移动选中；其它栏：切换焦点栏 |
| ←→ | 候选区：翻页；性别行：切男女；操作行：移动操作项 |
| Enter / Space | 加入候选 / 切换性别 / 填入官方名 / 执行操作 |
| Backspace | 删除拼音字母或名字最后一字 |
| Tab | 焦点循环：候选 → 性别 → 官方名 → 操作 |
| F1 / ESC | 帮助 / 清空拼音或返回 |

手柄一动会自动切到手柄 UI；键盘再动切回键盘 UI（输入状态保留）。

### 4.2 手柄模式

- **字母网格**：A-Z 26 格（2 行 ×13 列），十字键选择、○/A 确认输入字母；字母拼成拼音后下方出现候选行；
- **候选行**：十字键 ←→ 选候选/翻页（↑↓ 在候选/字母/动作三区之间移动），○/A 选字；
- **动作格**（大窗底部 6 格，图标+文字，十字键可选中执行）：
  `退格`（取消键）、`清空`（L1/L/LB）、`翻页`（R1/R/RB）、`确定`（Start/Menu/+）、`返回`（Select/View/−）、`帮助`（△/Y/X）；
- **按钮直连**：△/Y/X=帮助、□/X/Y=填入官方名、L1/LB=退格、R1/RB=切性别、Start=确定名字、Select=返回/清空拼音；
- 所有提示行/动作格均使用**平台符号像素图标**（不是纯文字），底行提示如"十字 选择 [A]确认 [Y]帮助 [L]退格 [R]性别 [View]返回"。

### 4.2b 对齐网格 & D-Pad 图标（v3）

**统一内容盒**：大窗内部 x∈[18,238) = 220 px；每行左侧保留 8 px 光标列（x=18），内容从 x=28 开始；
所有右对齐元素右边缘 = 238（半开区间），左右对称。

**动作行**（同一 y=145，文字 8x14 基线与图标墨迹带共中心 y+7）：

| 模式 | 列数 | 列宽 | 列 x 起点 | 单元格内容 | 备注 |
|---|---|---|---|---|---|
| 手柄 | 6 | 35 px | 28,63,98,133,168,203 | 8 px 图标 + 3 px 间隔 + 16 px（2 汉字）标签 = 27 px，组内居中（左右各 4 px） | 覆盖 28..238，左右留白 4/4 对称 |
| 键盘 | 5 | 42 px | 28,70,112,154,196 | 2–3 汉字标签按列居中 | 覆盖 28..238，左右留白 4/4 对称 |

**垂直基准**：文字字形墨迹带约 y+2..y+12（中心 y+7）；A/B/X/Y 圆钮、○×△□、肩键、View/Menu、± 全部按
**墨迹带 y+4..y+10（圆钮）/ y+5..y+9（肩键等）绘制，中心统一 y+7**；D-Pad 为 7×7 十字，墨迹盒 x1..7 / y4..10，
中心同样 y+7。三套外观共用同一格位/墨迹盒，仅颜色不同（Xbox 深灰+亮白高亮、PS 深灰、Switch 浅灰无彩色）。

**D-Pad 图标替换**（手柄 UI 不再出现“十字/十字键/↑↓←→”文字）：
- 底部提示行：「[D-Pad] 选择  [A] 确认  [Y] 帮助  [LB] 退格  [RB] 性别  [View] 返回」；
- 候选焦点行右侧：「[D-Pad↔] 翻页  [D-Pad↕] 选择  [A] 选字」，右边缘贴内容盒；
- 帮助页第 1 行：「[D-Pad] 移动光标」（其余行仍为按钮图标）；
- 状态提示去掉“十字键”措辞（改为“用方向图标选字母”）；键盘模式提示仍保留 ↑↓←→ 文字键位（按要求不变）。
- D-Pad 变体：全向（默认）、↕（上下高亮）、↔（左右高亮）、单方向高亮；自测校验三平台几何一致。

**D-Pad 可见性修正（v3b，用户反馈 1x 下看不清）**：
- 造型改为 **7×7 格内 3px 粗十字（33 像素实心）**，墨迹盒保持 x1..7 / y4..10、中心 y+7、8×14 格位
  （对齐网格不变）；
- 配色改成高对比：**普通方向中灰 + 中心与高亮方向亮白**，三平台分别：
  Xbox 普通 `(150,158,170)`、PS `(145,152,165)`、Switch `(168,176,186)`，高亮一律 `(252,253,255)`；
- 实测（1x 渲染像素，`shots\dpad_contrast.txt`）：每个 D-Pad 图标 **33 个亮像素（改前仅 21–25 个）**，
  图标最亮 `(252,253,255)` / 亮度 253，窗口底 `(31,82,62)` / 亮度 65，**对比度 8.17–8.91:1**（改前高亮臂也亮，
  但普通臂几乎不可见，十字形状读不出）；方向高亮态亮度差 **78–101**（自测阈值 ≥20）；
- 三平台同格位/同墨迹盒/同基线，仅普通臂灰度不同；键盘 UI 不变。
- 状态提示「用方向图标选字母」改为 **D-Pad 图标 + 「选字母（翻页 / 选择）」**（图标由 `StatusIcon` 机制绘制，
  1x 下可见；不再依赖“方向图标”文字）。
- 验收图：`shots\compare_dpad_visibility.png`（三平台 before/after 1x + 10x 特写 + 参考线）、
  `compare_dpad_icons_10x.png`（三平台候选提示行 D-Pad 10x）、`dpad_contrast.txt`（亮像素/对比度数据）。

**修正前后对比**（`shots\compare_action_row_before_after.png` 10x、`alignment_report.txt`）：
- 修正前：手柄动作格 6×36 px 从 x=18 起、图标在格内 +2、文字 +13 → 首个图标左边距 2 px、末列右边距 10 px（左右不对称），
  图标墨迹中心 y+6 而文字中心 y+7（图标偏上 1 px，且肩键/圆形图标墨迹大小不一）；
- 修正后：6×35 px 从 x=28 起、图标/文字组内居中、左右留白 4/4 对称，图标与文字中心均 y+7（测量 dy=0，
  首列量测受相邻候选高亮像素污染除外，见 alignment_report）；键盘动作行同样改为 5×42 px 居中。

### 4.3 自动切换

- `NameInputUi.HandleKey()` 首行 `SetMode(Keyboard)`；`HandlePad()` 首行 `SetMode(Gamepad)`；
  `SetMode` 重置焦点/页码并重算分页（手柄模式候选页为 1 行/页），状态提示"已切换到 X 模式"，立即重绘；
- 窗口模式：`NameInputForm` 16ms 轮询 XInput（真实手柄），按钮边沿驱动；方向键支持 350ms 后 110ms 自动重复；
  热插拔（连接状态变化）与每 2s 重新检测手柄外观；无 XInput DLL/无手柄时 `Available=false` 安全降级键盘模式；
- 离屏模式：用 `ui.HandlePad(id)` 模拟手柄事件（状态截图 `14~18`），不依赖真实设备。

---

## 5. 三套手柄外观与自动识别

### 5.1 外观差异（像素图标，自绘）

| 平台 | 确认 | 取消 | 帮助 | 动作键 | L/R | Select/Start |
|---|---|---|---|---|---|---|
| Xbox | 绿底 A | 红底 B | 黄底 Y | 蓝底 X | LB/RB 肩键 | View/Menu 图标 |
| PlayStation | 红 ○ 环 | 蓝 × | 绿 △ | 粉 □ | L1/R1 肩键 | Select/Start 图标 |
| Switch Pro | 深灰 A（右） | 深灰 B（下） | 深灰 X（上） | 深灰 Y（左） | L/R 肩键 | −/+ 圆形图标 |

确认/取消语义按平台：Xbox A/B、PS ○/×、Switch A(右)/B(下)（XInput 只暴露位置，代码里做品牌相关映射）。

### 5.2 自动识别（HID VID/PID）

- `SetupDiGetClassDevs(GUID_DEVINTERFACE_HID)` → `SetupDiEnumDeviceInterfaces` → `SetupDiGetDeviceInterfaceDetail`
  → `CreateFile` → `HidD_GetAttributes`（VID/PID）+ `HidD_GetProductString`；
- 过滤：已知厂商 VID 或产品名含 gamepad/controller/joystick/game pad/pro controller；
- 映射表：`0x054C` Sony→PlayStation、`0x057E` Nintendo→Switch Pro、`0x045E` Microsoft/未知→Xbox；
- 日志打印每个设备的 `VID/PID/product/→style` 与最终 `pad style: ... (source)`；
- 多设备时：最近活动的模拟列表取最后一项；真实设备无法把 XInput slot 映射回 HID 设备，
  因此多厂商同时接入时按 Sony>Nintendo>Microsoft 优先级选择（**已知限制**，手动覆盖兜底）；
- 热插拔：窗口模式连接状态变化/每 2s 重新枚举并更新外观；无设备→键盘模式 + Xbox 外观 fallback；
- 手动覆盖：`--pad-style auto|xbox|ps|switch`；窗口测试 `F4` 循环（auto→xbox→ps→switch）；
- 离屏测试：`--pad-hid-sim 054C:09CC,...`（模拟 HID 列表）用于 `22~24` 自动识别截图；`none` 模拟无设备，
  验证 fallback（真实路径的 SetupAPI 枚举仍会在默认 `auto` 下真跑并打印设备）。

**已知限制**：XInput 不暴露设备身份/品牌；RawInput 未接入（若需要"多手柄中最近输入者精确判定"，
后续可用 RawInput WM_INPUT + `GetRawInputDeviceInfo` 映射 hDevice→VID/PID）；HID 枚举拿不到"当前活动"手柄；
无 HID 访问权限/被安全软件拦截时枚举为空 → fallback Xbox + 键盘模式（日志会打印失败原因）；
部分手柄以 XInput 独占模式出现但 HID 枚举不到产品名 → 按 Xbox 处理。

---

## 6. 数据（详见 `build\nameinput\DATA_SOURCES.md`）

| 文件 | 大小 | 说明 |
|---|---|---|
| `pinyin_table.txt` | 84,291 B | 419 桶/27,292 映射；mozillazg/pinyin-data v0.16.1（MIT），去声调、ü→v、按 fontdb GBK 21,791 字过滤、名字用字优先 |
| `name_chars.txt` | 6,161 B | 427 名字用字排序（百家姓+常见名字用字+游戏名用字） |
| `forbidden_names.json` | 5,666 B | 29 人物 + 206 怪物（v134 语料 048B/048C） |
| `official_names.json` | 837 B | 索罗(048C r150)/索菲亚(048C r151)+性别来源 |
| `nameui_font8.bin` | 1,906 B | 105 个 8x14 ASCII/符号字模 |
| **`bg_nameentry.png`** | ~26 KB | **重建的 256x240 蓝天+草地背景（新）** |
| **`entry_base_nameentry.png`** | ~26 KB | **背景+游戏窗口玻璃层（无文字）底图（新）** |
| **`entry_windows.json`** | — | 实测窗口矩形/z-order/修复参数（新） |
| **`BG_REPORT.txt`** | — | 背景修复/拟合/留出验证/采样报告（新） |

---

## 7. 验证

### 7.1 自检（`shots\shot_selftest.log`）

`--name-input-shot` 内置断言：数据/资产 11 项 + 原 12 个键盘状态 + 双模式/三外观/自动识别/降级/语义 30 余项，
本轮 **PASS=90 FAIL=0**（原有 38 项 + v2 双模式/三外观 34 项全部保留且通过，另加对齐/D-Pad 18 项）。覆盖：
- 键盘 12 状态（空输入/拼音/官方名男女/2-3 字/4 字满/确认/重名/帮助/性别/官方名一键填）；
- 双模式：默认键盘、手柄事件切手柄、字母网格移动、手柄拼 suo+候选、键盘/手柄互相切换且状态保留；
- 三外观：`--pad-style` 强制 xbox/ps/switch 渲染；
- 自动识别：模拟 HID `045E/054C/057E` → 对应外观；空列表 → Xbox fallback + 键盘模式；
- VID 映射表、各平台确认/取消语义、手柄帮助、动作格导航与执行。

### 7.2 截图（`build\tmp\nameui\shots\`，26 状态 × 1x + 4x）

| 组 | 文件 |
|---|---|
| 键盘 12 状态 | `01_empty` `02_pinyin_suo` `03_official_suoluo_male` `04_official_suofeiya_female` `05_three_chars` `06_four_chars_full` `11_confirmed` `07_duplicate_error` `08_help_keys` `09_official_both_female` `10_gender_focus` `12_official_filled` |
| 双模式 | `13_keyboard_mode` `14_gamepad_mode` `15_gamepad_grid_nav` `16_gamepad_pinyin_candidates` `17_auto_switch_pad_to_keyboard` `18_auto_switch_keyboard_to_pad` |
| 三外观 | `19_gamepad_xbox` `20_gamepad_ps` `21_gamepad_switch` |
| 自动识别 | `22_gamepad_auto_detected_xbox` `23_gamepad_auto_detected_ps` `24_gamepad_auto_detected_switch` |
| 降级/帮助 | `25_no_gamepad_fallback` `26_gamepad_help` |
| D-Pad 可见性 | `compare_dpad_visibility.png`（before/after 1x+10x）、`compare_dpad_icons_10x.png`、`dpad_contrast.txt`（33 亮像素/8.2–8.9:1 对比度） |
| 对齐验收 | `compare_action_row_before_after.png`（三外观动作行 before/after 10x + 35 px 列参考线）、`compare_dpad_icons_10x.png`（三平台 D-Pad 10x）、`alignment_report.txt`（每列 x/图标框/文字框/中心线数据） |
| 对比图 | `00_contact_sheet.png`（26 状态总览）、`compare_nameentry_vs_proto.png`（与游戏取名界面并排 4x）、`compare_nameentry_overlay.png`（游戏/原型/50% 混合/色差热图）、`compare_color_table.png/.txt`（同位置色差表）、`compare_pad_styles.png`（三外观并排）、`compare_keyboard_vs_gamepad.png`、`compare_font_8x14.png` |

### 7.3 「不传参数时行为不变」等价性（A/B：当前 src 去掉 nameinput.cs 的基线 vs 原型 exe）

说明：本轮进行中主线在 12:41 重新构建了 `build\dq4pc.exe`（最近一次已把本原型 src 一并编入，非本原型写入）；
为了给出严格 A/B 证据，本轮用**同一份当前 src** 编译了两个 exe：
基线 = `src` 去掉 `nameinput.cs` + `NameInputPrototype` 空桩（`build\tmp\nameui\baseline\dq4pc_baseline.exe`，744,448 B），
原型 = 当前 src（`build\tmp\nameui\bin\dq4pc_nameui.exe`，814,080 B）。

| 对比（基线 vs 原型） | 结果 |
|---|---|
| 无参数运行 | 日志逐字节一致，exit=2 |
| `--settings-info` | 逐字节一致 |
| `--fontdb-info` | 逐字节一致 |
| `--panel-shot --panel-scale 2 --no-config` | PNG sha256 相同 `AE2374472EA1C2EA5C05A6FBCAA730FD932C7AE09E9182F46469E7F20F88E3F0` |
| 无头 BIOS 引导 301 帧（无记忆卡） | 两者 exit=0；`frame_00300.png` sha256 相同 `E7750849BB1A865C4DA2092610C98B2B1024F61EBC61F2EF590EB710E306430F` |

日志在 `build\tmp\nameui\regress\`（`base_*` vs `new_*`、`ab_old/ab_new`）。
另：v1 期间（12:18）曾用当时的 `build\dq4pc.exe` 做过同样对比，`--panel-shot` 与 301 帧也逐字节一致；
`build\dq4pc.exe` 本身本轮从未被本原型写入。未重跑完整 3560 帧 JP 基线（避免与并发测试抢 CPU），
用 301 帧引导逐字节对比证明执行路径未变。

---

## 8. 后续进游戏需要 hook 的点（本轮**不实现**）

（同 v1 §9，此处摘要）
1. **名字槽地址**（4×2 字节）：savestate RAM diff + `--watch/--probe/--dump-ram`，对比不同假名输入的快照；
2. **界面状态/输入处理函数**：`--watch` 名字界面 PC 范围 + 对照 `build\tmp\settings\dis_*.txt` 反汇编；
3. **确认提交路径**：原生「おわる」处理函数；写槽后优先直接调用，兜底 `--press` 模拟；
4. **性别字段/流程**：048C r557/662/766/767、block 1668；确认原生性别选择位置后决定覆盖层初始值；
5. **端口侧集成**：复用 `GameWindow` 的叠加层+吞键机制（SettingsPanel 模式），`NameInputUi.Render()` 已是 256x240 画布；
   写回 GBK 2 字节名到名字槽，名字显示走既有 CN 字体路径；覆盖层打开时暂停输入转发；
6. 原生名字界面字体是 font2 12x13（本原型按要求用菜单 8x14）；接入时如需像素完全一致可切同一 fontdb 数据渲染 12x13。

---

## 9. 风险与限制

1. 背景重建：窗口遮挡区为插值估计（留出验证 mean|Δ|≈3），非真实像素；窗口玻璃层为逐行线性拟合（残差 mean≈4~10）。
   若后续能拿到无窗口的同一背景帧，可零误差替换 `bg_nameentry.png`（代码不改）。
2. 布局：窗口矩形/边框/渐变与游戏一致；但游戏原名界面内容是假名网格，我们的拼音 UI 内容不同（有意）；
   列表窗第一行的"选中高亮"是游戏帧残留（底图特性），原型未再做动态高亮。
3. 输入能力：单字拼音 + 官方整名；无多字词/整句输入引擎。
4. 手柄：XInput 无法识别品牌，用 HID VID/PID 近似；多手柄/最近输入精确判定受限制（见 §5.2）；
   无 HID 权限时 fallback；RawInput 未接入。
5. 手柄 UI 的字母网格用 2×13 布局（26 字母）；候选 1 行/页（←→ 翻页），动作格 6 个；
   PS/Switch 的确认/取消位置语义已做映射，但不同游戏习惯可能不同（帮助弹窗写明当前语义）。
6. 重名清单不完整（29 人+206 怪物，来自名称表/主要人物），可后续补全；重名规则是附加规则，接入时做开关。
7. 官方名 索罗/索菲亚豁免禁止清单；CN/JP 存档兼容问题沿用方案既定结论。
8. Zpix 字体为项目既有商业授权资产；本原型不单独分发字体文件，对外分发截图/原型前需确认授权。
9. 完整 JP 3560 帧基线未重跑（§7.3）；窗口模式只做进程级启动验证（真实键盘/手柄交互未人工逐键验收）。

---

## 10. 产物 / 改动

| 路径 | 说明 |
|---|---|
| `src\nameinput.cs` | 新增（约 2,900 行）：背景/窗口底图加载、8x14 字形、DQ 窗口、双模式状态机、手柄三外观像素图标、XInput/HID 检测、离屏/窗口入口 |
| `src\program.cs` | 小改：`--name-input-shot/--name-input-test/--name-input-data/--pad-style/--pad-hid-sim` + 提前 return（`build\tmp\nameui\nameui.patch`） |
| `build\nameinput\bg_nameentry.png`、`entry_base_nameentry.png`、`entry_windows.json`、`BG_REPORT.txt` | 新增背景/窗口底图与报告 |
| `build\tmp\nameui\bin\dq4pc_nameui.exe` | 独立构建（814,080 B） |
| `build\tmp\nameui\shots\*` | 26 状态 ×1x/4x + 对比图 + 色差表 + 自检日志 |
| `build\tmp\nameui\regress\*` | 旧/新 exe 等价性日志 |
| `build\tmp\nameui\tools\*` | 背景重建、数据生成、对比图、补丁脚本 |
| 未改动 | `win.cs`、`font_service.cs`、`interp.cs`、`gpu.cs`、`build\build.ps1`、`build\dq4pc.exe`、镜像、记忆卡 |
