# textfix-gold-unit REPORT — 戦歴（战绩）画面单位「金币」改回原版 `Ｇ`

- 执行子任务：`textfix-gold-unit`（delegated by `lead`），2026-12-08 09:03 起（Asia/Shanghai）
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\textfix-gold-unit\`
  （未写 live `D:\DQ4_PC_CN`、未写 `pcport\src`、未写 D/镜像/BIOS/记忆卡/存档、未碰 wide/字库、未写其它 agent 目录）
- 基线：live `D:\DQ4_PC_CN\data\cntext\cntext_inject.bin`
  sha256 `468AEAFB…`（v160+22B，17,981 条，cmap 2,867，1,485,766 B）；exe 不变
  `D:\DQ4_PC_CN\dq4pc.exe` sha256 `AE61EA4B…`（166,094,950 B）

---

## 0. 结论（一句话）

**只改 1 条侧车记录（4 个文件字节）：`0x47E00377`（047E #18）由「金币」改回原版单位 `Ｇ`。**
侧车文件大小 / 17,981 条索引 / 2,867 条 cmap / 其余 17,980 条记录体**逐字节不变**；
运行时 1x/4x 实测 `0Ｇ`、`456Ｇ`，对话/商店/银行/教会等其它「金币」译文全部不变，JP 模式逐像素不变。

---

## 1. 目标记录（已核对原文与编码链）

| 项 | 值 |
|---|---|
| 记录 word | `0x47E00377` |
| 所属块 / 块内序号 | `0x047E` / 887（= 047E #18） |
| 侧车记录序号 | 第 15,246 条（`<IIII` 头 + cmap + index 中 word 升序） |
| 记录体文件偏移 / 长度 | `1442587` / `5` |
| 当前字节 / 译文 | `EE C1 E5 A9 00` = 「金币」 |
| 原版日文 | `Ｇ`（全角 G） |
| 新字节 | `F0 4E 00 00 00` = `Ｇ`（CN 码 `F04E` → GBK `A3C7`）+ 终止符 + 0 padding |

原文证据：
- live 文本对照表 `D:\DQ4_PC_CN\texts\DQ4_CN_text_v158_bilingual.tsv` 明确一行：
  `0x047E	18	0x47E00377	cn	Ｇ	金币`（JP 原文 `Ｇ` → 现译「金币」）。
- JP 模式战绩画面截图原版单位处即 `0G`（`evidence/senreki_jp_1x.png`）。
- 047E #11 标签 `全獲得ゴールド` → 「获得金币总数」按用户要求**保留不改**。

编码/字形可行性（不是新造字）：
- 侧车 cmap 反向表已有 GBK `A3C7` → CN 码 `F04E`；
- `fontdb_font2.bin` 21,791 个字形中已含 GBK `A3C7`；
- 现有译文已有 **24 条记录**使用 `F04E` 渲染全角 `Ｇ`（如「Ｇ·皮萨罗」、`１０００Ｇ` 价格等），
  说明「CN 码 F04E → 字形 → 1x/4x 渲染」链路在本版本已验证可用。

---

## 2. 候选侧车（只改 4 字节；记录长度/结构/控制码不变）

```
file  offset 1442587
before  EE C1 E5 A9 00     「金币」 (2 个 CN 汉字 + NUL)
after   F0 4E 00 00 00     「Ｇ」   (1 个 CN 汉字 + NUL + 2 字节 0 padding)
```

- **记录长度保持 5（不缩成 3）**：`data_len` 不变 ⇒ 文件大小、index 中全部
  `(word, data_off, data_len)`、后续所有记录偏移、cmap 偏移全部不变，零结构风险。
  运行时 `FontService.CopyText` 按线性文本流逐字节处理、**遇 `0x00` 即 break**（见
  `font_service.cs` CopyText），第一字节 NUL 之后的 padding 不会参与渲染。
- 实际变化文件字节：`[1442587, 1442588, 1442589, 1442590]`（前 2 字节换成 F04E，
  后 2 字节由 E5 A9 变为 00 00；原第 5 字节 00 不变）。
- 候选 sha256：`011B6B4946449EE69F4B9A977BAF7B306D3EA66A61E4FE4DB29C80808D853891`
  （1,485,766 B，与基线同大小）。
- 生成脚本：`tools/build_candidate.py`；脚本带基线 sha256 门禁，可复现。

### 2.1 结构验证（14/14 PASS，`evidence/verify_sidecar.json`）

| 检查 | 结果 |
|---|---|
| file size unchanged | ✔ 1,485,766 = 1,485,766 |
| rec_count / cmap_count | ✔ 17,981 / 2,867 |
| cmap 全 2,867 条字节 | ✔ 完全一致 |
| header（data_size、rsv） | ✔ 一致 |
| index words / (word,off,len) | ✔ 17,981 条全部一致（顺序、偏移、长度） |
| raw changed bytes | ✔ 仅 `[1442587..1442590]` |
| 其它 17,980 条记录体 | ✔ 逐字节一致 |
| 解码文本差异 | ✔ 仅 `0x47E00377`：`金币` → `Ｇ` |
| 文本计数 | ✔ 含「金币」记录 156 → 155；含「Ｇ」记录 24 → 25 |
| 块直方图 | ✔ 不变（047E 仍 22 条） |

047E 块全部 22 条记录（候选）：`幸福结局勇者等级 / 结局勇者等级 / 勇者等级 /
到幸福结局的时间 / 到结局的时间 / 称号 / 到图鉴完成 / 一击最大伤害 / 逃跑次数 /
全灭次数 / 胜利次数 / 获得金币总数 / 打倒只数 / 战斗次数 / 冒险时间 / 等级 /
点 / 次 / Ｇ / 只 / 分 / 小时`。

---

## 3. 运行时验证（exe 不变，只换侧车）

测试环境：live exe `AE61EA4B`（包内私有副本，166,094,950 B）、live `fontdb_font2.bin`、
BIOS/镜像读 live；记忆卡用私有副本；所有输出写本目录。
状态：`pre_senreki.bin`（战绩画面全 0；打开方式 = 载入状态后 Select）。
为覆盖任务要求的 `456Ｇ`，另用**测试专用**修改状态 `teststate/gold456_state.bin`：
把 RAM `0x10C98`（本作戦歴统计结构：0x10C90 战斗次数 / 0x10C94 打倒只数 /
**0x10C98 全获得金币** / 0x10C9C 胜利 / 0x10CA0 全灭 / 0x10CA4 逃跑 / 0x10CA8 一击最大）
由 16 改为 456，并重算 savestate payload/header CRC；仅用于取证，不属于交付。

| 场景 | 基线（现侧车） | 候选（新侧车） | 像素差 bbox / 差异 |
|---|---|---|---|
| 战绩 CN 1x（soft）0 金 | `0金币` | **`0Ｇ`** | (208,80)-(224,91)，16×11，70 px（只有单位字格） |
| 战绩 CN 4x（DS res4 scanout4）0 金 | `0金币` | **`0Ｇ`** | (832,320)-(896,364)，64×44 = 4× 字格，1,120 px |
| 战绩 CN 1x（soft）456 金 | `456金币` | **`456Ｇ`** | 同 1x 字格 bbox，70 px |
| 战绩 CN 4x（DS res4）456 金 | `456金币` | **`456Ｇ`** | 同 4x 字格 bbox，1,120 px |
| 战绩 JP 1x（`--no-cn`） | `0G`（原版） | 同左 | **逐字节相同** |
| 打开画面前的字段帧 | — | — | **逐字节相同**（差异只出现在单位字格） |

证据图：
- `evidence/compare_1x_0G.png` / `compare_1x_456G.png`（上：基线 `0金币/456金币`；下：候选 `0Ｇ/456Ｇ`，4× 放大）
- `evidence/compare_4x_0G.png` / `compare_4x_456G.png`
- `evidence/senreki_cn_0_1x_baseline.png` / `..._candidate.png`、`..._0_4x_...`、
  `senreki_cn_456_1x_*`、`senreki_cn_456_4x_*`、`senreki_jp_1x.png`
- 原始运行日志：`evidence/runs/<tag>/run.log`、`console.txt`

> 说明：`456Ｇ` 的数字 456 来自测试专用 savestate 的 RAM 注入（见上）；数字本身是动态统计值，
> 本次改动不触碰数字生成/排版路径，只把其后的单位记录换成 `Ｇ`。现存用户存档状态均显示 0；
> JP 原版同画面单位即 `Ｇ`。

---

## 4. 不变性验证（其它「金币」不动）

| 项目 | 结果 |
|---|---|
| 侧车数据层 | 仅 1 条记录体变化；其余 17,980 条逐字节一致（§2.1） |
| 对话/商店/银行/教会等「金币」 | 数据层 155 条「金币」记录全部保留；CN 5 场景 97 张截图逐字节一致 |
| CN 5/5 验收（候选侧车） | **PASS 5/5**，exit=0，cn_glyphs=1860（`evidence/cn_accept_candidate_console.txt`） |
| CN 5/5 验收（基线侧车） | **PASS 5/5**，exit=0，cn_glyphs=1860（`evidence/cn_accept_baseline_console.txt`） |
| CN 5 场景全部帧截图 | **97/97 PNG sha256 逐字节相同**（prologue 8 / church 13 / menu 20 / churchsave 31 / battle 25） |
| 商店画面 / 教会存档对话 | **逐字节相同**（`shop_cn_*`、`church_cn_*`） |
| JP 模式 | 逐字节相同（侧车在 JP 模式不参与注入） |
| exe / 镜像 / BIOS / 记忆卡 / 存档 / 字库 / 其它译文 | 未改 |

（页面差异统计见 `evidence/compare_shots.json`；CN 验收截图清单见
`evidence/cn_accept/candidate_manifest.txt`。）

---

## 5. 交付物

```
deliver/
  data/cntext/cntext_inject.bin        候选侧车（sha256 011B6B49…，1,485,766 B，可直接覆盖）
  rollback/cntext_inject.bin.orig      现 live 原侧车（回退用，sha256 468AEAFB…）
  patch/apply_gold_unit.py             应用/回退/校验脚本（sha256 门禁、幂等；--apply/--revert/--verify）
  patch/gold_unit.patch                人类可读字节补丁（offset/before/after + 不变性说明）
  patch/patch_gold_unit.json           机器可读清单（基线/候选/记录/验证结果）
  evidence/                            1x/4x 对比截图、JP/商店/教会截图、CN 验收日志与清单、JSON 证据
  tools/                               build_candidate / verify_sidecar / compare_shots / run_scene /
                                       savestate_patch / make_gold456_state（复现用）
  teststate/gold456_state.bin          **测试专用** savestate（RAM 0x10C98=456，重算 CRC；非交付运行时文件）
  teststate/gold456_run.log            该状态 1x 运行日志
```

### 5.1 部署（只换侧车；exe 不变）

1. 备份 live 侧车：`D:\DQ4_PC_CN\data\cntext\cntext_inject.bin`
   （= `rollback/cntext_inject.bin.orig`，sha256 `468AEAFB…`）。
2. 用 `deliver/data/cntext/cntext_inject.bin` 覆盖该文件（sha256 应为 `011B6B49…`）。
   或者对现有文件执行：`python patch\apply_gold_unit.py --apply <live>\data\cntext\cntext_inject.bin`
   （脚本会先校验基线 sha256，只改 4 字节）。
3. 启动器 `play_cn.cmd` 的 `--cntext` 即指向该文件，无需其它改动；进入战绩画面（Select）
   可见 `0Ｇ` / `456Ｇ`。

### 5.2 回退

- 把 `rollback/cntext_inject.bin.orig` 覆盖回 `data\cntext\cntext_inject.bin`
  （sha256 应恢复 `468AEAFB…`）；或 `python patch\apply_gold_unit.py --revert <live sidecar>`。
- exe/镜像/存档本次均未改，无需回退。

### 5.3 补丁脚本自测（已做）

对基线副本执行 `--verify`（BASELINE 且 exit=0）→ `--apply`（sha 变 `011B6B49…`）
→ 再次 `--apply`（幂等 no-op）→ `--verify`（CANDIDATE）→ `--revert`（恢复 `468AEAFB…`）
→ 再次 `--revert`（幂等）全部 exit=0。

---

## 6. 哈希

| 文件 | sha256 | 大小 |
|---|---|---|
| 基线侧车（live，回退基准） | `468AEAFB4EC0049CBEED37810B05D131C4E796E90C97F74CD187425424BFC089` | 1,485,766 |
| 候选侧车（交付） | `011B6B4946449EE69F4B9A977BAF7B306D3EA66A61E4FE4DB29C80808D853891` | 1,485,766 |
| exe（未改） | `AE61EA4B5C4F2B7921047D0BD771CB5D3DA8AB5C0416AB7B2F9E506F498DA5B7` | 166,094,950 |

（全量文件清单见 `SHA256SUMS.txt`。）

---

## 7. 备注 / 限制

1. **只改单位，不改对话译文**：侧车中 155 条含「金币」的对话/商店/银行/教会/赌博等记录
   全部保留（含 047E #11 标签「获得金币总数」）；只有战绩画面 #18 的单位字格变为 `Ｇ`。
2. **记录长度保持 5**：`Ｇ` + `NUL` + 2 字节 `0x00` padding。文本读取端遇首个 `0x00` 停止，
   padding 不会被渲染；换来文件大小/索引/偏移全部不变（最保守的结构）。
3. `456Ｇ` 的证据状态是本目录内测试专用 RAM 注入 savestate（`teststate/gold456_state.bin`），
   不代表交付运行文件；用户实机存档直接显示其真实数字 + `Ｇ`。
4. 未打开模拟器、未做实机人工试玩；所有验证为 headless 截图 + 逐字节比较 + 日志检查，
   用户可按 §5.1 在实机复核。
5. 控制台里中文显示乱码只是终端编码问题；侧车/JSON/截图内容本身正常（JSON 为 UTF-8）。
