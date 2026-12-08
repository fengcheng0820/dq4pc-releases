# 文本排版修复 v151（textlayout2）· 纯换行/分页修复，文字零改动

- 执行：subagent `textlayout2`，2026-12-06 05:27–06:0x（Asia/Shanghai）
- 工作目录：`D:\dq4-kit\dq4-port\pcport\build\tmp\textlayout2\`
- **纪律**：只写本目录；未改 live `build\cntext\cntext_inject.bin`、`build\dq4pc.exe`、`src\`、D 盘包、
  用户存档/记忆卡。live 侧车 sha256 前后一致（`2E1F1E61…C0689`），live 侧车 ↔ v150 TSV 逐条 0 差异（见 §6.4）。
- 对象：`build\tmp\review\merged_final_v150.tsv`（17,976 条，sha256 `A4FE8151…82F6B2`）
- 产物：`build\tmp\textlayout2\merged_final_v151.tsv`（sha256 `B457FD87…C499F`）、`CHANGES.tsv`、
  `out\cntext_v151_test.bin`（候选侧车，仅用于验证，未安装）、`out\*.txt` 证据。

---

## 1. 结论（先看这里）

1. **28 条记录已修好，全部是纯排版改动**（9 条单标点孤行 + 19 条“4 行/页”）：
   - 9 条固定排版块单标点：把末尾一个 `{7F01}` 换成 `{7F02}`（两者同为普通换行，见 §3），
     使 CopyText 在该处重置 17 槽行宽计数 → 自动换行不再把第 17 字 `！`/`？` 挤成孤行；
     其中 `0x47B01D40` 由 4 显示行降为 3 行（消除商店窗口上滚丢首行）。
   - 19 条“4 行/页”：重排页内 `{7F02}`（必要时**移动现有** `{7F0A}` 分页点）→ 每页 ≤3 显示行、
     每行 ≤16 全角（validator ≤32 半角），不再触发引擎额外翻页。
2. **可见文字 0 改动**：17,976 条逐条去掉 `{7F01}/{7F02}/{7F0A}` 后与 v150 **完全一致**；
   `{7F0A}` 数量不变；非换行 `{7Fxx}` 顺序/数量不变；仅 9 条固定块各少 1 个 `{7F01}`（换成 `{7F02}`）。
3. **validate_chunk.py v6：HARD 0**（与 v150 基线相同；`bad=[]`）。
4. **模拟器验收**：28 条目标全部“无孤标点 / 每页 ≤3 行 / 无额外翻页 / 行宽 ≤32”；
   全量对比 v150：孤标点行 15→6、引擎额外翻页记录 20→1、单页 >3 行记录 8→7
   （**剩余项全部是 lineverify 清单之外的既有问题，本轮未动**，见 §7）。
5. **侧车字节级预检通过**：以 live v150 侧车为底只替换 28 条，生成候选侧车
   `out\cntext_v151_test.bin`（17,981 条、cmap 2,866、1,485,455 B）；仅 28 条字节变化，
   解码文本 == v151 TSV；live 侧车 sha 未变。**lead 可直接用它或按 §8 命令重建。**

---

## 2. 基线（v150）

| 项 | 值 |
|---|---|
| TSV | `build\tmp\review\merged_final_v150.tsv` 17,976 条，sha256 `A4FE8151 3426CF95 E3073AD2 A039AC9D 562BDDAB 98823EA1 4F0644DC 5A82F6B2` |
| live 侧车 | `build\cntext\cntext_inject.bin` sha256 `2E1F1E61 53ADF853 E9660B86 ABAF2DFE D064E250 A32A436A 4D7943E8 9B3C0689`（= lineverify 报告中的 v150） |
| 侧车 ↔ TSV | 17,981 条中 17,976 条逐条解码 == v150 `cn_final`（0 差异），另 5 条侧车独有条目 |
| validator v6 | `HARD 0`；stats `lines_gt_jp=157, width_31_32=164, excluded_changed=65` |

---

## 3. 排版引擎模型与这次改动的依据

用自写 `tlsim.py` 忠实复刻两阶段（与 `src\font_service.cs::CopyText()` 一致，并对照
`build\tmp\lineverify\simulate_layout.py` 的结果）：

1. **CopyText（Cell2）**：CN 字 1 槽/字，17 槽/行；**每条记录首行因自动 `＊「` 前缀只放 16 字**；
   每页 3 行；超宽时自动插 `{7F02}`，第 4 行自动插 `{7F0A}{7F02}`；
   **`{7F01}` 被原样透传，不重置 lineUnits/firstLine**（固定块问题的根因）。
2. **游戏打印器**：`{7F01}` 与 `{7F02}` **都是普通换行**（`tools\DQIV_PSX_TOOLS\FORMAT.md`
   §“0x7F01 and 0x7F02, the two new lines”：宽度例程对 `0xFF01 <= code <= 0xFF02` 同一处理；
   “The two differ by which renderer consumes the string, not by what they mean”），
   `{7F0A}` 为分页。⇒ 一页内“物理行数”= CopyText 输出按 `{7F01}/{7F02}` 切分的行数；
   **物理行 >3 时消息引擎会再翻一页**（银行/日记等的“单行页”就是这么来的）。

因此纯排版修法只有两类杠杆：
- **`{7F02}`（可增/删/移）**：让 CopyText 在需要的位置重置行宽计数，且打印器照常换行；
- **`{7F0A}`（只能移，数量不能变）**：把分页点前移/后移一行，让每页 ≤3 行。

**为什么 9 条单标点用“`{7F01}`→`{7F02}`”而不是删字**：这 9 条整条可见字符正好 17（首行 16），
CopyText 必然在第 17 字前插 `{7F02}` → 标点孤行；要让 CopyText 不插这一行，必须在 17 字之前
“重置计数”，而合法的重置点只有 `{7F02}`；同时打印行数不能增加（否则 047B 商店窗口 4 行会继续上滚），
所以只能把**已经存在的那个换行**从 `{7F01}` 改为 `{7F02}`（行位置不变、行数不变，仅计数语义变化）。
这 5 个固定块本来就大量使用 `{7F02}`（047B 288 个、048B 17 个、048F 157 个），两种换行码在
同一渲染路径并存已被现网文本证实；in-game 已证的两条（047B/048F）在 lineverify 用“删 1 字”版
验证出的目标版式，与本轮 `{7F01}→{7F02}` 版**逐行一致**（047B：3 行；048F：2 行）。
▶ 该 token 替换不影响任何可见文字，但属于“固定块布局 token 变更”，已在 `NEEDS_USER_APPROVAL.md` 列清单备查。

---

## 4. 9 条单标点（HIGH）修法与模拟结果

> `|` = 显示行边界，`[n]` = 该行可见字数（`{7F16}`/`{7F1A}`/`{7F1D}` 等动态槽在运行时展开，不计入
> CopyText 行宽、但会占打印宽度；下表按 CopyText 可见字数记）。

| # | word | block | 改法 | 修前（物理行） | 修后（物理行） |
|---|---|---|---|---|---|
| 1 | `0x47B01D40` | 0x047B | 末个 `{7F01}`→`{7F02}` | `[4]咦？好像 ｜ [7]只能再拿{7F16}个了， ｜ [5]这样也行吗 ｜ [1]？`（4 行→窗口上滚） | `[4]咦？好像 ｜ [7]只能再拿{7F16}个了， ｜ [6]这样也行吗？`（3 行） |
| 2 | `0x48F02A5C` | 0x048F | `{7F01}`→`{7F02}` | `[7]穿上了飞天鞋。 ｜ [9]的身体高高飞上天空 ｜ [1]！` | `[7]穿上了飞天鞋。 ｜ [10]的身体高高飞上天空！`（2 行） |
| 3 | `0x48B01AD6` | 0x048B | 同上 | `[5]有滋有味地 ｜ [11]吃着那肉。的眼神陶醉了 ｜ [1]！` | `[5]有滋有味地 ｜ [12]吃着那肉。的眼神陶醉了！`（2 行） |
| 4 | `0x48B01EDF` | 0x048B | 同上 | `[6]深吸一口气， ｜ [10]发出了令人舒畅的长啸 ｜ [1]！` | `[6]深吸一口气， ｜ [11]发出了令人舒畅的长啸！` |
| 5 | `0x48B04D4C` | 0x048B | 同上 | `[3]的身体 ｜ [13]被光包围，无法接受任何东西 ｜ [1]！` | `[3]的身体 ｜ [14]被光包围，无法接受任何东西！` |
| 6 | `0x48B04E90` | 0x048B | 同上 | `[3]的身体 ｜ [13]变成铁块，无法接受任何东西 ｜ [1]！` | `[3]的身体 ｜ [14]变成铁块，无法接受任何东西！` |
| 7 | `0x48B0D9C2` | 0x048B | 同上 | `[7]「嗯～老夫到底 ｜ [9]　要做什么来着…… ｜ [1]？` | `[7]「嗯～老夫到底 ｜ [10]　要做什么来着……？` |
| 8 | `0x48B0E719` | 0x048B | 同上 | `[7]突然不知从哪里 ｜ [9]传来了可怕的呻吟声 ｜ [1]！` | `[7]突然不知从哪里 ｜ [10]传来了可怕的呻吟声！` |
| 9 | `0x48B0ED63` | 0x048B | 同上 | `[9]耀眼的光包围四周， ｜ [7]出现了纯白的龙 ｜ [1]！` | `[9]耀眼的光包围四周， ｜ [8]出现了纯白的龙！` |

- 全部 9 条：修后 **0 孤标点、每页行数 ≤3、行宽 ≤32 半角**（首行 ≤16 全角）。
- 047B/048F 两条与 lineverify 实机 PASS 的“删 1 字”版**版式一致**（047B 3 行、048F 2 行）；
  7 条战斗消息沿用 lineverify 的结论：无法用教堂伪装记录实机验证（`{7F3F}/{7F3E}` 会让普通消息窗 HALT），
  本轮仍为静态 + 模拟判定，建议战斗窗口抽验一次（见 §8）。

---

## 5. 19 条“4 行/页”（MEDIUM）修法与模拟结果

> 修前/修后为**每条记录每页的物理行数**（CopyText 输出按 `{7F01}/{7F02}` 切分后的行数）。
> 全部 19 条修后每页 ≤3 行、行宽 ≤32 半角、无孤字/行首闭合标点、行数保持 JP−1..JP+1。

| # | word | block | 修法 | 修前 行/页 | 修后 行/页 | 说明 |
|---|---|---|---|---|---|---|
| 1 | `0x1AC03E12` | 0x01AC | 页内重排 `{7F02}` | 3/1 | 3 | 4 行合为 3 行（13/14/15 字），整条 1 页→1 页 |
| 2 | `0x1D60092A` | 0x01D6 | 页内重排 | 3/1 | 3 | 10/16/14 字；`…写着《目标成为 ｜ 万人迷男人！初级篇》…` |
| 3 | `0x1F201BEE` | 0x01F2 | 页内重排 | 3/1 | 3 | 16/16/11 字 |
| 4 | `0x1F5002D6` | 0x01F5 | 页内重排 | 3/1 | 3 | 同 3（同一文本的 else 分支） |
| 5 | `0x21100E76` | 0x0211 | 页内重排 | 3/1 | 3 | 15/16/15 字 |
| 6 | `0x22103152` | 0x0221 | 页内重排 | 3/1 | 3 | 13/14/16 字 |
| 7 | `0x22105CBA` | 0x0221 | **`{7F0A}` 后移 1 行** | 2/3/1 | 3/3 | 第 2 页第 1 行（`玛妮雅「就是说嘛。`）并入第 1 页 |
| 8 | `0x22105ECB` | 0x0221 | **`{7F0A}` 前移 1 行** | 3/1/2 | 3/3 | lineverify 实机 PASS 版（3+3）；`不，已经在这国里了吧。` 并入第 2 页 |
| 9 | `0x23E009E6` | 0x023E | 页内重排 | 3/1 | 3 | 14/12/13 字 |
| 10 | `0x23F00530` | 0x023F | 页内重排 | 3/1 | 3 | 同 9 |
| 11 | `0x24004F50` | 0x0240 | 页内重排 | 3/1 | 3 | 9/10/16 字；末行 `…能打赢吗，有点不安……。` |
| 12 | `0x2400666C` | 0x0240 | 页内重排 | 2/3/1 | 2/3 | 第 2 页 4→3 行（12/16/16） |
| 13 | `0x241051C9` | 0x0241 | 页内重排 | 3/1 | 3 | 同 11 |
| 14 | `0x2410691D` | 0x0241 | 页内重排 | 2/3/1 | 2/3 | 同 12 |
| 15 | `0x27200543` | 0x0272 | 页内重排 | 3/1 | 3 | 10/15/16 字；`…在恩多尔的赌场里 ｜ 出千的是米蕾雅。…` |
| 16 | `0x31A0B8D6` | 0x031A | 页内重排 | 3/1 | 3 | 15/16/14 字 |
| 17 | `0x31D004D4` | 0x031D | **`{7F0A}` 前移 1 行 + 合并末两行** | 3/3/1/3 | 3/3/3 | 第 2 页 `我已经动不了了。` 移到第 3 页；第 3 页 `公主殿下，请务必保重！` 合并 |
| 18 | `0x32200618` | 0x0322 | **`{7F0A}` 前移 1 行** | 3/1/1/3/3/3/3 | 3/2/3/3/3/3 | lineverify 静态建议版；第 0 页 4→3 行，`…地方，` 后分页 |
| 19 | `0x4780148F` | 0x0478 | **两个 `{7F0A}` 各前移 1 行 + 名称槽并入末行** | 3/1/3/1/1 | 3/3/3 | 银行：`不让魔物侵害。` 并入第 2 页、`当然手续费一概` 起第 3 页；`{7F4B}您有什么事？` 同一行（如 JP 的 `{7F4B}さまは`） |

逐条旧串/新串、理由、修前/修后模拟见 `CHANGES.tsv`；完整前后排版见 `out\before_after.txt`。

---

## 6. 验证结果

### 6.1 validator v6（`build\tmp\review\validate_chunk.py`）

```
py -3 build\tmp\review\validate_chunk.py build\tmp\textlayout2\merged_final_v151.tsv
rows 17976
stats {'lines_gt_jp': 142, 'width_31_32': 181, 'excluded_changed': 74}
HARD 0
```

- 与 v150 基线对比：`lines_gt_jp` 157→142（4 行页并入后不少记录回到 JP 行数）；`width_31_32` 164→181
  （新排出的 16 全角行增加，仍在 ≤32 硬限内）；`excluded_changed` 65→74 = 65 + 本轮 9 条固定块
  （这些块 `cn_final` 现在与 `cn_old` 不同，属预期，validator 对固定块本就跳过）。
- `bad=[]`；`{7F0A}` 数量、非换行 token 顺序/数量、行数 JP−1..JP+1、行首/行尾标点、宽度等硬规则全部通过。

### 6.2 与 v150 的 diff 与文字零改动（`verify_v151.py`，独立脚本）

```
[OK] row count v150=17976 v151=17976
[OK] changed rows == the 28 intended records (got 28)
[OK] visible/non-layout text identical on ALL 17,976 rows
[OK] {7F0A} count unchanged on all rows
[OK] non-break {7Fxx} token sequence unchanged on all rows
[OK] {7F01} count -1 only in the 9 fixed-block records (9 rows)
[OK] all 17,948 non-target records are byte-identical
[OK] out-of-scope lone issues unchanged v150->v151 (6 rows)
[OK] out-of-scope pg3 issues unchanged v150->v151 (7 rows)
[OK] out-of-scope extra issues unchanged v150->v151 (1 rows)
RESULT: ALL CHECKS PASSED
```

即：**除 28 条外 17,948 条完全逐字节相同；28 条只动 `{7F01}/{7F02}/{7F0A}` 的位置/种类**，
去掉这三种排版 token 后全文 17,976 条与 v150 完全一致（无删字/改字/换词/改译名）。

### 6.3 排版模拟（`out\before_after.txt`、`out\verify_v151.txt`）

- 28 条目标：全部 `无孤标点 / 每页≤3 行 / 无额外翻页 / 无 >32 半角行 / 行数 JP−1..JP+1`（28/28 OK）。
- 全量（忠实双阶段模拟，含动态槽修正）：

| 指标 | v150 | v151 | 说明 |
|---|---:|---:|---|
| 孤标点行（无动态槽的真孤行） | 15 | **6** | 修掉 9 条目标；剩 6 条为 lineverify 清单之外的既有 authored 孤行（§7） |
| 引擎自动额外翻页记录 | 20 | **1** | 修掉 19 条目标；剩 `0x37D000C0`（§7） |
| 单页物理行 >3 的记录 | 8 | **7** | 修掉 `0x47B01D40`；剩 7 条固定块既有问题（§7） |
| 行宽 >32 半角 | 0 | 0 | 全量无 |

### 6.4 侧车字节级预检（`build_check.py`，未安装、只写本目录）

```
rebuilt candidate sidecar: {'entries': 17981, 'cmap': 2866, 'bytes': 1485455, 'replaced': 28}
entries v150=17981 v151=17981 ; cmap v150=2866 v151=2866
entries with different bytes: 28 -> [28 个目标 word]
[OK] decoded candidate sidecar text == v151 TSV cn_final for all 28 records
{7F01} in 28 records: TSV=1 decoded=1
live sidecar sha256 before=2e1f1e61…c0689 after=2e1f1e61…c0689 unchanged=True
live sidecar (v150) vs merged_final_v150.tsv: 0 records differ (expected 0)
RESULT: ALL SIDECAR CHECKS PASSED
```

候选侧车：`build\tmp\textlayout2\out\cntext_v151_test.bin`（sha256 `780E2457…C184F24E`，
1,485,455 B）。它是以 live v150 侧车为底只替换 28 条生成的，其余条目字节逐一相同。

### 6.5 局限

- 7 条战斗消息不能像 lineverify 那样用“教堂记录伪装”实机渲染（`{7F3F}/{7F3E}` 会让普通消息窗 HALT），
  本轮为静态 + 模拟判定；但战斗块 JP 原文本身就大量使用 `{7F02}`（与 `{7F01}` 并存），
  且当前构建的 CopyText 已经会在这些记录里自动插 `{7F02}`，故 `{7F02}` 换行在该渲染路径上可用。
- 窗口实测（lineverify §7）给出的“非首行 17 槽”物理容量与 validator 的“≤32 半角=16 全角”不同；
  本轮**按 validator 口径**统一 ≤16 全角/行以保证验收 HARD 0（因此个别长句断点略碎，见 §5 说明）。
- 0x21100E76 等个别记录受“3 行上限 + 16 全角/行”双重约束，断点只能落在语义上略硬的位置
  （`…真是硬朗 ｜ 啊。晚上…`），但无删字/改字，且不再多翻页。

---

## 7. 范围外残留（v150 既有，本轮未动；v151 中与 v150 完全一致）

这些是 lineverify 报告清单（9+19）之外、本模拟器额外发现的固定排版块旧译遗留；**均未改动**
（避免静默扩大改动面）。如需修，属同一类纯排版改法（移 `{7F01}`/`{7F02}`），建议另立任务。

- **真孤标点行 6 条**（authored 断点就在标点前）：`0x48B019FF`、`0x48B0736F`、`0x48C07FA4`、
  `0x48C08102`、`0x48C084BF`、`0x48C08E46`（例：`…连看都不看{7F01}！` → 行 2 只剩 `！`）。
- **单页物理行 >3 的固定块 7 条**：`0x47B01E28`、`0x47B0300A`、`0x47B06360`、`0x48B0E93D`、
  `0x48F03ED9`、`0x48F03FC5`、`0x48F071EB`（4~5 行/页，引擎会多翻页）。
- **额外翻页 1 条**：`0x37D000C0`（0x037D，页行数 2/3/3/3/3/3/1，最后 1 行页；非固定块，需重排）。
- 另有 `0x48B` 战斗块若干 authored 短行属于版式选择，未列入。

---

## 8. 给 lead 的构建 / 验收命令

```powershell
cd D:\dq4-kit\dq4-port\pcport

# 0) 备份 live 侧车（v150）
copy build\cntext\cntext_inject.bin build\tmp\textlayout2\cntext_inject_v150_backup.bin

# 1) 用 v151 文本重建侧车（写本任务目录，不覆盖 live）
py -3 build\tmp\review\rebuild_sidecar.py `
  build\tmp\textlayout2\merged_final_v151.tsv `
  build\tmp\textlayout2\out\cntext_inject_v151.bin
#    期望输出: entries 17981 / cmap 2866 / bytes ~1,485,455，且无 MISSING CHARS

# 2) 验收（与本地已验证的候选侧车 sha 对照）
py -3 build\tmp\review\validate_chunk.py build\tmp\textlayout2\merged_final_v151.tsv `
  --json build\tmp\textlayout2\out\v151_validate_final.json     # HARD 0
py -3 build\tmp\textlayout2\verify_v151.py                       # ALL CHECKS PASSED
py -3 build\tmp\textlayout2\build_check.py                       # ALL SIDECAR CHECKS PASSED

# 3) 安装（由 lead 决定）：用重建侧车替换 live 侧车；exe 无需改（纯文本侧车）
#    copy build\tmp\textlayout2\out\cntext_inject_v151.bin build\cntext\cntext_inject.bin
#    （保留 v150 备份；D 盘包发布按 lead 流程另做）

# 4) 建议实机抽验（若 lead 要跑）：
#    047B01D40 行囊满（商店）、0x48F02A5C 飞天鞋、0x4780148F 银行（应为 3 页 3/3/3）、
#    0x47B01D40 → 3 行且 ？在行尾；7 条 048B 战斗消息在战斗窗口抽 1~2 条。
#    方法可沿用 lineverify 的 make_forced_sidecar.py + run_scene.ps1（exe 用副本，勿动 live）。
```

---

## 9. 交付物清单（`build\tmp\textlayout2\`）

| 文件 | 内容 |
|---|---|
| `merged_final_v151.tsv` | **v151 文本**（17,976 条，仅 28 条 `cn_final` 变化；`changed`/`note` 追加 `layout_v151`），sha256 `B457FD87…C499F` |
| `CHANGES.tsv` | 28 条：word/block/record/旧串/新串/理由/修前模拟/修后模拟 |
| `REPORT.md` | 本报告 |
| `NEEDS_USER_APPROVAL.md` | 无“必须改字”阻塞项；列出 9 条固定块 `{7F01}→{7F02}` token 变更清单备查 |
| `out\cntext_v151_test.bin` | 候选侧车（字节级预检用，未安装），sha256 `780E2457…C184F24E` |
| `out\before_after.txt` | 28 条逐条“修前/修后”物理行布局 |
| `out\verify_v151.txt` | 独立验收输出（diff/文字零改动/28 条目标/范围外残留） |
| `out\v151_validate.json` / `v151_validate_stdout.txt` | validator v6 输出 |
| `out\sidecar_check.txt` | 侧车字节级预检输出 |
| `out\outscope_lone.txt` / `out\fullscan_counts.txt` | 范围外残留明细/全量统计 |
| `tlsim.py` / `gen_v151.py` / `verify_v151.py` / `build_check.py` / `audit_current.py` / `fullscan.py` 等 | 双阶段排版模拟器、生成、验收脚本（UTF-8，可直接复跑） |
