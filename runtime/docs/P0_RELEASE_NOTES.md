# DQ4 PC · FINAL P0 版本说明（文档补丁）

- 版本：**FINAL P0 候选**
- 日期：2026-12-07
- 基线：FINAL M2+M3+M4（`6F1330C0…`）+ textfix-merge 文本修复（`5E730582…`）
- 本文件覆盖：版本/哈希、相对 textfix-merge 的文档修正、P0 修复项、验证口径、
  升级/回退指引。部署与回退细节见 `docs/DEPLOY_ROLLBACK.md`；已知问题见
  `docs/KNOWN_ISSUES.md`。

---

## 1. 版本与哈希（当前基线 = 部署前 live 实测）

基线来源：`build\tmp\textfix-merge\bin\final\` = live `D:\DQ4_PC_CN`（2026-12-07）。

| 文件 | 大小 | sha256 |
|---|---|---|
| `dq4pc.exe` | 166,008,934 | `5e7305820ac7dcadac13cf20268a9321236c6e34eaffc54fdfc9bbc4245c2be3` |
| `gpu_ds.dll` | 2,268,672 | `bef45b16ec0e5309a345be1a9586a64206db26ea5e3a8420dc885f35cdbd8d80` |
| `spu_ds.dll` | 1,217,536 | `ef7dbc310f2982a64cc94c5e47694d5e24ea6e69baed55b74a59b624329f1767` |
| `System.Text.Encoding.CodePages.dll` | 861,992 | `3b02d69231c817db6eda008bcc42d53aed022dfbf4bf2f399fee42933f704cb7` |
| `uitranslate.bin` | 446 | `28d552999c4b6e2234f27d90b576563a4aabac48a583dd3665610b7cf338838c` |
| `data\cntext\cntext_inject.bin` | 1,485,766 | `468aeafb4ec0049cbeed37810b05d131c4e796e90c97f74cd187425424bfc089` |
| `data\cntext\uitranslate.bin` | 446 | `28d552999c4b6e2234f27d90b576563a4aabac48a583dd3665610b7cf338838c` |
| `data\fontdb\fontdb_font2.bin` | 1,197,177 | `239519c2543bcc790a09b43faa6b4d722aa76bb9b5f1d70e9be5a65af41fea32` |
| `data\fontdb\font1_8x14.bin` | 51,666 | `512247115359b248c7db2df195ad8d1f79df360a4cec8e5f21aae692e85ac1ee` |
| `data\fontdb\fontdb_extras.bin` | 113 | `9ac6a0a134c5861fcc21101715d2d95b3b4bcddd8b8c6e7dd7652e5abf35961d` |
| `dq4pc_framework.exe`（可选 fallback） | 1,597,952 | `f7b0e20a8c00bdd628a070e87f9c6844e71e7832c5f6981eb745274be14c465c` |
| `save\states\title_game_cn.bin` | 4,840,045 | `f16a0a64740b0869a2b5f52b5f2955696e066fa5d8386ef8bcf34766594d01d7` |
| `save\states\title_game_jp.bin` | 4,840,081 | `a61557c708939504ece5952c4b3b0db7d95aaa105eb32be5f06083f200bee0b3` |
| `save\states\boot_game_cn.bin` | 4,275,248 | `722232c12782dbc71c593436ea700729ed178dc1284c7fd8a853c0a0c585758f` |
| `save\states\boot_game_jp.bin` | 4,275,284 | `8e464d9ca730d62a9877fd3d822826371b6e6d1bdbbd924d9410a35c7437b7de` |

`game\Scph1001.bin`（524,288 B，`71af94d1…`）与 `game\DQ4_JP.img`
（368,057,424 B，`100d87db…`）为用户提供的游戏资源，不属于发布包哈希范围。

> **P0 合并后**：exe（以及若 P0 修复涉及 DLL 时的 gpu_ds.dll）哈希会变化。
> 打包完成后运行 `tools\refresh_version_hashes.ps1 -Root <包根>`，或用
> `docs/DEPLOY_ROLLBACK.md` §1.3 的方式手工刷新本表与 README 的 `VERSION_HASH` 块；
> 最终以包内 `docs/SHA256SUMS.txt` 为准。

---

## 2. 本版（P0 文档包）改了什么

### 2.1 交付的文档文件

| 文件 | 相对包根路径 | 操作 | 说明 |
|---|---|---|---|
| `README.txt` | `README.txt` | 替换 | 新包说明：版本/F10 默认开/热键/启动器/宽屏暂停/已知问题/哈希 |
| `docs\USAGE.md` | `docs\USAGE.md` | 新增 | 完整使用说明（启动器/热键/面板 6 页/INI 全字段/CLI/自检/FAQ） |
| `docs\KNOWN_ISSUES.md` | `docs\KNOWN_ISSUES.md` | 新增 | 已知 bug/限制清单（P0 目标 + 既有 + 设计行为） |
| `docs\DEPLOY_ROLLBACK.md` | `docs\DEPLOY_ROLLBACK.md` | 替换 | 部署/回退（基线哈希、分级回退、运行期开关、验证命令） |
| `docs\P0_RELEASE_NOTES.md` | `docs\P0_RELEASE_NOTES.md` | 新增 | 本文件 |
| `docs\DOC_INDEX.md` | `docs\DOC_INDEX.md` | 新增 | 文档索引：当前有效 vs 历史/过期（旧 README_HEAD 等不再参考） |

不替换：`docs\SHA256SUMS.txt`（打包后统一重生成）、`docs\TEXTFIX_MERGE_REPORT.md`、
`docs\FINAL_M2M3M4_*.md`、`docs\UPSTREAM_*`（历史依据，由 DOC_INDEX 标注）。

### 2.2 文档事实修正（相对上一版文档）

1. **F10 默认值（本轮任务核心）**：旧 `docs/USAGE.md`（开发树）写「默认关，
   需 `panel_key_f10=1`」。代码实际 `settings.PanelKeyF10 = true`，默认生成 INI
   `[ui] panel_key_f10=1`。本包全部文档改为「**F10 默认开**；旧 INI 显式 0 时仍关」，
   并在 USAGE §4.4/§5、README §3、KNOWN_ISSUES P0-6 中交叉一致。
   实测证据：`dq4pc.exe --settings-info --no-config` 输出 `panel_key_f10=1`
   （`work\settings_info_default.txt`）。
2. **热键表按当前 exe 修正**：F2/F3/F4/F5/F6/F7/F8(F9)/F10/F11/F12；
   新增 **F7 切即时存档槽**、**F8 中日切换 / Ctrl+F8 displayfx**、
   **F12 重载纹理+后处理**。
3. **F1 窗口缩放已移除**（用户要求；以设置面板「显示→窗口缩放」替代），
   旧文档 F1 循环 1x–4x 的说法删除。
4. **ESC 在游戏内不再退出**（用户要求；退出点窗口 X）；ESC 仅用于面板/取名
   覆盖层逐层返回。旧文档「ESC 退出」的说法删除。
5. **设置面板 5 页 → 6 页**：显示/画面/声音/操作/游戏/作弊（「关于」页已删、
   「金手指」改名「作弊」并移到最后）；补「画面」页（渲染器/GPU 过滤/抖动/
   宽屏 16:9/PGXP）与「游戏」页「恢复默认」动作。
6. **自检数字更新**：面板自检 `PASS=172`（旧文档 64/84/140）；
   取名自检 36 状态 `PASS=177`（旧文档 26 状态/90）；`--name-input-shot` 参数
   需配 `--name-input-data data\nameinput`。
7. **启动器清单**：按当前包写 4 个根启动器（play_cn / play_cn_ds / play_cn_quality /
   play_cn_8x）+ advanced 分类；wide 启动器标注暂停。
8. **宽屏暂停说明**：新增 README §6、USAGE §8.4、KNOWN_ISSUES K-6：按用户指令
   wide/16:9 全部暂停（不新增/不修/不测/不设门禁），现有 wide 启动器保留原样，
   室内/战斗/教会/标题/FMV 自动 4:3，真宽屏需页重映射（未做）。
9. **当前版本/哈希/回退**：新增本文件 + DEPLOY_ROLLBACK 的分级回退（P0 →
   textfix-merge → M2+M3+M4 → M2+M3；DLL 级回退；运行期开关）。
10. **已知 bug 列表**：KNOWN_ISSUES 按「P0 目标 / 既有 / 设计」三类整理，
    对应本轮 p0-* 修复线，合并后按终验更新状态。

### 2.3 开发树文档补丁（不随包）

旧开发树 `pcport\README.md`、`pcport\docs\USAGE.md` 中的 F10「默认关」也在
`devdocs\pcport-docs.patch` 中一并修正（连同 F8/F1/ESC/面板页数等当前事实）；
该补丁仅用于开发仓，不合并进运行包（见 REPORT §3）。

---

## 3. 继承的运行时基线（未在本包改动）

本包不包含任何 exe/DLL/数据改动；运行时基线 = **FINAL M2+M3+M4 + textfix-merge**：

- **M2 音频**：独立输出线程/设备预填/重采样反馈/WASAPI 切换/无设备 watchdog。
- **M3 画面**：DS 4x/8x 读档首帧 Nx、dither 默认 psx、GL/soft 默认路径逐字节不变。
- **M4 性能**：uitranslate fast path（扫描 6.3–6.5 ms → 0.6–0.9 ms）、
  UI 合成单次拷贝；15 帧周期尖峰消失；4x 零拷贝未默认开。
- **textfix 文本修复**（相对 M2+M3+M4 的 5 个文件）：速度窗「更改/消息/速度」
  「消息速度」「快/慢」、战绩「评价未定」「小时/次」、设置面板「游」字。
  侧车 = `468AEAFB…`（17,981 条，v160+22 B）、uit = `28D55299…`（18 条）、
  fontdb 两文件各改 1 字形；exe = `5E730582…`（= `6F1330C0…` + 2 源码补丁）。

### 3.1 P0 本轮运行时修复目标（由 p0-qa-merge 合并后生效）

| 线 | 目标 | 文档落点 |
|---|---|---|
| p0-ds-frames | DS 读档后 f1–f2 帧完整 | KNOWN_ISSUES P0-1 |
| p0-gl4x-av | GL 4x 窗口 AV 修复 | KNOWN_ISSUES P0-2 |
| p0-lang-persist | 语言 INI 持久化 | KNOWN_ISSUES P0-3 |
| p0-autosave | 退出自动存档转场静默跳过 | KNOWN_ISSUES P0-4 |
| p0-keybind | 面板改键组合键 | KNOWN_ISSUES P0-5 |
| p0-audio-exclusive | exclusive 音频自愈 | KNOWN_ISSUES P0-7 |
| p0-docs | 本文档包 | 本文件 |

合并后请按终验结果把 KNOWN_ISSUES 中对应行改为「已修复/未修复」，
并在 README/USAGE 的相应说明处同步（若行为变化）。

---

## 4. 验证口径与证据（本包自测）

| # | 检查 | 结果 | 证据 |
|---|---|---|---|
| 1 | F10 默认值（运行时） | ✅ `--settings-info --no-config` 输出 `panel_key_f10=1`；`hud=1`、`renderer=auto` 等与文档一致 | `work\settings_info_default.txt` |
| 2 | 面板自检 | ✅ `[panel-selftest] PASS=172 FAIL=0` | `work\panel_selftest.txt` |
| 3 | 取名自检 | ✅ `[nameui] checks: PASS=177 FAIL=0`（36 状态） | `work\nameui_check.log` |
| 4 | 文档一致性（F10/热键/面板页/宽屏暂停/启动器/已知问题关键条目） | ✅ 由 `tools\verify_p0_docs.ps1` 自动校验，见 `work\verify\` | `work\verify\VERIFY_REPORT.txt` |
| 5 | 哈希表 vs live 基线 | ✅ 7 个运行时文件逐一匹配 | `work\verify\hash_check.txt` |
| 6 | 开发树文档补丁可应用 | ✅ 在副本上 dry-run 应用后与交付文件逐字节一致 | `work\verify\patch_apply.txt` |
| 7 | 纪律（只写 `build\tmp\p0-docs\`） | ✅ 未改 live `D:\DQ4_PC_CN`、未改 `pcport\src` / `build\dq4pc.exe`、未改其它 agent 目录 | REPORT §6 |

> 本包没有改运行时文件，因此不重复 M2/M3/M4/textfix 的像素/音频门禁；
> 这些门禁结论见 `docs/FINAL_M2M3M4_VERIFICATION.md` 与
> `docs/TEXTFIX_MERGE_REPORT.md`。P0 合并线需要跑的运行时门禁以 `p0-qa-merge` 为准。

---

## 5. 升级/回退

- **文档升级**：按 `docs/DEPLOY_ROLLBACK.md` §1 合并 6 个文档文件（先备份
  `README.txt`、`docs\DEPLOY_ROLLBACK.md`），再用 `tools\refresh_version_hashes.ps1`
  刷新哈希块；`docs\SHA256SUMS.txt` 在整包打包完成后重生成。
- **运行时升级**：由 p0-qa-merge 合并产生新 exe（可能含 gpu_ds.dll），最小替换
  = 新 `dq4pc.exe`（+ 若有变化的数据文件）；**不要覆盖 `save\`**。
- **回退**：见 DEPLOY_ROLLBACK §2–§4。文档回退 = 恢复备份；运行时回退 =
  换回 `5E730582…` 五个文件（或 6F1330C0 / 1F8B1A1F 历史基线）+ 运行期开关。
- **宽屏**：P0 不含任何 wide 改动；升级/回退都不涉及 wide 启动器。

---

## 6. 已知问题摘要

详见 `docs/KNOWN_ISSUES.md`。合并前基线的主要既有问题：
DS 读档 f1–f2 瞬态、GL 4x 窗口 AV、F9 后音频瞬态 click、语言 INI 持久化、
退出自动存档转场跳过、面板单键重映射、DS quickstate 测试退出码、4x 零拷贝未默认开、
标题第 4 行 CN 重绘范围、12×13 仅一级指令菜单、战斗文本 12 miss、wide 暂停等。

---

## 7. 文件清单（本交付物）

见 `MANIFEST.json`（机器可读）与 `REPORT.md` §3（逐个文件 base→new sha256）。
文档最终哈希：

| 文件 | sha256 |
|---|---|
| `README.txt` | 见 `SHA256SUMS.txt` |
| `docs\USAGE.md` | 见 `SHA256SUMS.txt` |
| `docs\KNOWN_ISSUES.md` | 见 `SHA256SUMS.txt` |
| `docs\DEPLOY_ROLLBACK.md` | 见 `SHA256SUMS.txt` |
| `docs\P0_RELEASE_NOTES.md` | 见 `SHA256SUMS.txt` |
| `docs\DOC_INDEX.md` | 见 `SHA256SUMS.txt` |

---

## 终验结论（p0-qa-merge，2026-12-08 01:22）

独立合并 + 独立重编译 + 全门禁终验通过后交付：

| 项 | 值 |
|---|---|
| 统一候选 `dq4pc.exe` | `ae61ea4b5c4f2b7921047d0bd771cb5d3da8ab5c0416ab7b2f9e506f498da5b7`（166094950 B） |
| DS 读档帧完整 | PASS |
| GL 4x 窗口 0xC0000005 修复 | PASS |
| 语言 INI 持久化 | PASS |
| 退出自动存档（转场等待/原子落盘/提示） | PASS |
| 组合键改键 | PASS |
| WASAPI exclusive 停转自愈 | PASS |
| 文档修正（F10 默认开/哈希/回退/已知问题） | PASS |
| 合并方式 | base 源码 + 6 条 P0 源补丁逐 hunk 精确 3-way 合并（0 冲突），.NET 8.0.428 重编译；各线交付 exe 经独立重编译复现逐字节一致 |
| 终验报告 | `docs\P0_FINAL_QA_REPORT.md` |

> 交付包内 `docs\SHA256SUMS.txt` 为最终整包校验清单；回退见 `docs\DEPLOY_ROLLBACK.md`。
