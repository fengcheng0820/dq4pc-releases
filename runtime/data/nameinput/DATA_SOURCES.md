# build\nameinput 数据来源 / 许可

本目录是「中文拼音取名界面原型」的**宿主侧（PC 端）数据**。
只在调试入口 `--name-input-shot` / `--name-input-test` 时加载；**不进 PS1 内存、不改镜像/游戏 EXE/记忆卡、不参与正常游戏流程**。
（入口在 `src\program.cs`，实现见 `src\nameinput.cs`；方案背景见 `docs\CHINESE_NAME_INPUT_PLAN.md`。）

生成器：`build\tmp\nameui\tools\gen_nameinput_data.py`（Python 3.13 + Pillow，仅在 PC 上跑）。
复现：`py -3.13 build\tmp\nameui\tools\gen_nameinput_data.py`

## 文件清单

| 文件 | 大小 | 内容 |
|---|---|---|
| `pinyin_table.txt` | 84,291 B | 419 个拼音桶 / 27,292 条 拼音→汉字 映射，UTF-8 文本 |
| `name_chars.txt` | 6,161 B | 427 个常见名字用字排序表（每行带来源标签） |
| `forbidden_names.json` | 5,666 B | 禁止重名清单：29 人物 + 206 怪物（另有 32 条地名仅供参考不禁止） |
| `official_names.json` | 837 B | 官方主角名 2 条（索罗/索菲亚）+ 性别/来源 |
| `nameui_font8.bin` | 1,906 B | 105 个 8x14 1bpp 字形（ASCII + 方向键/光标/省略号/间隔点） |
| `third_party\pinyin.txt` | 985,560 B | 原始 pinyin-data 下载（保留，便于复核） |
| `third_party\LICENSE` | 1,076 B | pinyin-data 的 MIT 许可证原文 |
| `third_party\README.md` | 4,956 B | pinyin-data 原始 README |

合计约 **99 KB**（不含 third_party 原始下载；third_party 约 991 KB）。

---

## 1. `pinyin_table.txt` — 拼音→汉字候选表

- **来源**：[mozillazg/pinyin-data](https://github.com/mozillazg/pinyin-data) `pinyin.txt`，版本 **v0.16.1**（文件头 `# version: 0.16.1`）。
  下载地址：`https://raw.githubusercontent.com/mozillazg/pinyin-data/master/pinyin.txt`，下载日期 2026-12-05。
- **许可**：**MIT**（`third_party\LICENSE` 原文，Copyright (c) 2016 mozillazg）。
- **处理**（生成器读取后离线生成，运行时不联网）：
  1. 只保留本项目 **fontdb GBK 字集**内的汉字：以 `build\fontdb\fontdb_font2.bin`（`DQ4FDB2`，21,791 个 GBK 码）的码表为准，
     保证每个候选都能用我们的字库数据渲染（缺字会显示成占位框，故提前过滤）。
  2. 去掉声调符号（ā→a、ǖ/ü→v，因此 `lv`/`nv` 可直接输入）；4 个无法归一化的特殊条目（`m̀`/`m̄`/`ê̄`/`ê̌`）跳过。
  3. 多音字出现在多个桶里（每桶各自排序）。
  4. 桶内排序：官方名用字（索罗菲亚）→ 百家姓常见姓氏 → 常见名字用字 → v134 游戏名用字 → pinyin-data 原顺序。
     因此 `suo` 首候选是「索」、`luo` 首候选是「罗」、`fei` 首候选是「菲」、`ya` 首候选是「亚」。
- **格式**：`#` 开头为注释；数据行 `拼音<TAB>候选汉字（最佳在前）`。

## 2. `name_chars.txt` — 常用名字用字排序表

- **来源（手工整理，无授权障碍）**：
  - **百家姓**（宋代，公有领域）前 130 个常见姓氏，按现代大致频率排序；
  - 手工整理的男女常见名字用字（伟/强/敏/静/丽/华/芳 等）；
  - v134 语料里出现的角色/怪物名用字（索/罗/菲/亚/莱/安/莉/娜 等，保证游戏内名称用字优先）。
- 每行 `rank<TAB>char<TAB>source`，source = `official` / `surname` / `given` / `game`。
- 说明：这是**可替换的排序表**；后续若接入无授权障碍的大规模人名频率表，只需改生成器里 `SURNAMES`/`GIVEN`/`GAME_CHARS` 后重跑。

## 3. `forbidden_names.json` — 禁止重名清单

- **来源**：v134 汉化语料 `build\tmp\spec_v134\game_localization_compare_v134.tsv`（本项目翻译数据）。
  - `048B` rec 580–749、792–815：游戏「名称表」（怪物图鉴用），导出 206 条怪物名；
  - `048B` rec 750–791：BOSS/NPC/主角名，人工分为人物/怪物两类；职业称呼（诗人/旅行商人/佣兵等）跳过；
  - `048C` rec 148–190：人物名（人工挑出真实人名，如莱安/安莉娜/克里夫多/玛妮雅/特鲁尼克/皮萨罗/帕农/露西亚/罗莎莉…）；
  - `048C` rec 118–149：地名，只放入 `places_informational`（**不禁止**，仅供参考）。
- **规则**：完全匹配（exact match）才拒绝；1–4 字；官方名「索罗」「索菲亚」豁免；重名提示只是本原型的附加规则（游戏本身不做重名校验）。
- **局限**：清单覆盖名称表 + 主要人物，后续可从游戏数据块导出全量怪物名补全；角色名/称号类文本未全部纳入。

## 4. `official_names.json` — 官方主角名

- **索罗** = `048C` rec150（日文 ソロ，男），**索菲亚** = `048C` rec151（日文 ソフィア，女），均来自 v134 语料。
- 性别字段证据：`048C` rec557/662 `せいべつ→性别`、rec766 `おんな→女`、rec767 `おとこ→男`、block 1668 `性別：おとこ→性别：男`。
- 用途：输入 `suoluo` 时首候选「索罗（官方·男）」；输入 `suofeiya` 时首候选「索菲亚（官方·女）」；
  空输入时两条官方名都在候选区（按性别置顶），另有「官方名」一键填入操作。

## 5. `nameui_font8.bin` — 8x14 ASCII/符号字模

- **来源**：`assets\zpix.ttf`（Zpix 最像素，项目既有字体资产）12px 渲染 → 与 `src\font1atlas.cs` 的
  `ScaleGlyph` **完全相同的 12x13 → 8x14 横向区间 OR 压缩**；斜杠、方向键、光标 ▶/◀、▲/▼、`` `l` ``
  用手绘点阵覆盖（Zpix 12px 的 ▶/◀ 是空白，斜杠压缩后近似竖线，小写 l 会和光标竖线混淆）。
- **中文字形不在此文件**：运行时用 `build\fontdb\fontdb_font2.bin`（12x13 2bit RLE）按同一压缩逻辑生成，
  所以和游戏内汉化菜单的 8x14 字形是同一条管线。
- **许可提示**：Zpix 是项目既有字体资产（SolidZORO，**商业授权**，其 README「License and Pricing」明确禁止
  未授权再分发/反编译/拆分）。本项目沿用既有汉化 pipeline 生成字模；本原型不单独分发字体文件。
  **若要把原型或截图对外分发，需先确认 Zpix 授权范围。**

## 6. 格式与校验

- `nameui_font8.bin`：8 字节 magic `DQ4NAF8\0` + `u32 version=1` + `u32 count`，
  每项 `u32 codepoint` + 14 字节位图（每行 1 字节，bit0 = 最左像素）。
- `pinyin_table.txt` / `name_chars.txt`：UTF-8（无 BOM），以 `#` 注释；C# 侧显式按 UTF-8 读取。
- JSON：UTF-8，标准 JSON（`src\nameinput.cs` 内置 ~150 行迷你 JSON 解析器，避免给端口增加第三方依赖）。
- 自检：`--name-input-shot` 每次运行会校验桶数/禁止名/官方名/fontdb/font8 并打印 `PASS/FAIL`。


---

## 7. v2 新增：游戏取名界面背景/窗口底图（从真实游戏帧重建）

| 文件 | 大小 | 内容 |
|---|---|---|
| `bg_nameentry.png` | 256x240 | 重建的“蓝天+草地”背景（被窗口遮挡区域用 SOR 调和修复插值） |
| `entry_base_nameentry.png` | 256x240 | 背景 + 游戏三个窗口的边框/深青蓝渐变/内阴影（游戏假名文字已剔除） |
| `entry_windows.json` | — | 实测窗口矩形/z-order/修复参数 |
| `BG_REPORT.txt` | — | 修复/拟合/留出验证/采样报告 |

- **来源**：`build\tmp\lead\nameA\frame_04450.png`（256x240，本项目实机运行截图；DQ4 新游戏名字输入界面）。
  该帧是本项目内部测试产物，不对外分发；`bg_nameentry.png` 由其像素重建而来，随本项目构建目录内部使用。
- **方法**：SOR 调和修复（遮挡区背景）；窗口玻璃层逐行线性拟合 `observed = k*background + c`；
  详细统计见 `BG_REPORT.txt` 与报告 §3。
- **可替换**：若后续取得同场景无窗口帧，直接替换 `bg_nameentry.png` 并重跑 `make_bg_nameentry.py`
  即可零误差更新（C# 代码无需修改）。
