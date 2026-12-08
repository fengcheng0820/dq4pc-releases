# P0 文档补丁 · REPORT（p0-docs）

- 角色：`p0-docs`（delegated by `lead`；合并/终验线 `p0-qa-merge`）
- 日期：2026-12-07（Asia/Shanghai）
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\p0-docs\`
  （未改 live `D:\DQ4_PC_CN`、未改 `pcport\src` / `pcport\build\dq4pc.exe` /
  其它 agent 目录；所有运行/校验均在私有副本上）
- 合并基线：**textfix-merge 最终包**
  - `dq4pc.exe` = `5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3`
    （166,008,934 B）
  - 源码 `build\tmp\textfix-merge\merged\src`
  - 数据 = `468AEAFB…` 侧车 / `28D55299…` uit / `239519C2…`+`51224711…` fontdb

---

## 0. 一句话结论

交付 **6 个包内文档**（`README.txt` + `docs\USAGE.md` / `KNOWN_ISSUES.md` /
`DEPLOY_ROLLBACK.md` / `P0_RELEASE_NOTES.md` / `DOC_INDEX.md`）+ **1 份开发仓文档补丁**
（`devdocs\pcport-docs.patch`，修 `pcport\README.md` / `docs\USAGE.md` 的 F10「默认关」
旧说法），并给出 **可执行校验脚本**（24 项自动检查全 PASS）与 **哈希刷新/回退工具**。
文档核心事实均来自当前 exe 实测：F10 默认开（`--settings-info --no-config` 输出
`panel_key_f10=1`）、面板 6 页、F1 缩放已移除、F7/F8/F12 热键、ESC 不再退出、
`--panel-selftest PASS=172`、`--name-input-shot PASS=177`。

---

## 1. 任务与范围

| 项 | 说明 |
|---|---|
| 任务 | 整理 P0 文档：核对 F10、F2/F5/F9/F8、启动器、宽屏暂停、已知限制；生成 P0 文档补丁（F10 默认开、当前版本/哈希、回退、已知 bug 列表、宽屏暂停说明）；只写文档，交付 patch + 校验。 |
| 写入范围 | `build\tmp\p0-docs\`（deliver / devdocs / tools / work） |
| 不改 | live `D:\DQ4_PC_CN`、源码、配置、数据、记忆卡、其它 agent 目录 |
| 运行时改动 | **无**。本线只改文档；运行时 P0 修复由 p0-* 其它线提供，合并后按文档 §2.3 的状态更新。 |

---

## 2. 核对结论（文档现状 vs 当前 exe 事实）

| # | 项 | 旧文档说法 | 当前 exe/包事实 | 本次动作 |
|---|---|---|---|---|
| 1 | **F10 默认值** | `docs/USAGE.md`：「默认关，需 `panel_key_f10=1`」；README 同 | `settings.PanelKeyF10=true`；`--settings-info --no-config` 生成 `[ui] panel_key_f10=1`；`win.cs` F10 直接开面板 | **全部改为「默认开」**（README/USAGE/KNOWN_ISSUES/P0_RELEASE_NOTES）；旧 INI 显式 0 时仍关的语义保留 |
| 2 | F2 截图 | 有 | 有；命名 `dq4_<yyyyMMdd_HHmmss_fff>.png`；取名覆盖层打开时存合成帧 | 文档补全路径/边界 |
| 3 | F5/F9 | 有 | 有；F5 保护（转场拒绝）、`.prev` 轮换、F9 坏档回退 | 文档补全保护语义 |
| 4 | F8 | 旧 README 无 F8 | `win.cs`：F8 = CN↔JP 运行期切换；Ctrl+F8 = 旧 displayfx 循环 | 文档新增 F8/Ctrl+F8 |
| 5 | F7 / F12 | 旧文档无 | F7 循环即时存档槽（写回 INI）；F12 重载纹理+后处理 | 文档新增 |
| 6 | F1 | 旧文档：窗口缩放 1x→4x 循环 | **已移除**（用户要求；HUD 不再显示 F1） | 文档改「无功能/已移除」 |
| 7 | ESC | 旧文档：游戏中退出 | **游戏内不退出**（用户要求；退出点窗口 X）；仅面板/取名返回 | 文档改正 |
| 8 | 设置面板 | 旧文档 5 页（含「关于」） | **6 页**：显示/画面/声音/操作/游戏/作弊（关于删除、金手指改名并最后） | 文档改 6 页表 |
| 9 | 自检数字 | 旧文档 panel 64/84/140、nameui 90/26 状态 | 实测 panel **172/0**、nameui **177/0 / 36 状态** | 文档/补丁全部更新 |
| 10 | 启动器 | 旧文档只列 play/play_cn | 当前包 4 根启动器（GL 1x / DS 1x / 4x / 8x）+ advanced 24 个 | 文档按当前包重写启动器表，wide 单独标暂停 |
| 11 | 宽屏暂停 | 旧文档分散/过时 | 用户指令：wide/16:9 自 M2+M3 起不测不改；wide 启动器保留原样 | README §6、USAGE §8.4、KNOWN_ISSUES K-6 统一说明 |
| 12 | 当前版本/哈希 | 旧文档 `0.9.0` / 旧 exe | textfix-merge 基线（见 §0）+ 7 个运行时文件实测哈希 | P0_RELEASE_NOTES §1 / README §9 / DEPLOY §0 全表 |
| 13 | 回退 | 旧文档分散 | P0→textfix→M2+M3+M4→M2+M3 分级 + DLL 级 + 运行期开关 | 新 DEPLOY_ROLLBACK 汇总 |
| 14 | 已知限制 | 旧文档旧条目（名字仍假名、单卡等） | CN 取名覆盖层默认开、双卡、面板 6 页、宽屏暂停等 | KNOWN_ISSUES 重建（P0/既有/设计三类） |
| 15 | 历史文档混杂 | 包内 README_HEAD/README_FINAL_NAME_MENU 等为旧 exe 说明 | 易误导用户按旧 F10/热键操作 | 新增 DOC_INDEX.md 标注「当前有效 / 历史/过期」 |

---

## 3. 交付文件清单（`deliver\` = 运行包相对路径）

| # | 包内相对路径 | 操作 | 基线（部署前）sha256 / 大小 | 交付 sha256 / 大小 | 说明 |
|---|---|---|---|---|---|
| 1 | `README.txt` | 替换 | `790c6825d74780229d63c8e2137c88a719d30209bdb7a0858717ea34082bb075` / 2,059 B | `a1df2afcfd1075159d43d50e31a7842b31cb642ca82063715f5221dc5ced7e20` / 16,395 B | 包总说明 |
| 2 | `docs\USAGE.md` | 新增 | —（原包无） | `dc05eecf052786a2b9661f0ee81ee13758bfce964c503f6801022dc18e4a3611` / 28,282 B | 完整使用说明 |
| 3 | `docs\KNOWN_ISSUES.md` | 新增 | — | `032d42b803f7b500cf1724b0781fbdfd82ab6671836fb1733f88bf0254070fa5` / 9,630 B | 已知问题清单 |
| 4 | `docs\DEPLOY_ROLLBACK.md` | 替换 | `792cbd19e808adcd451dbe1defecd8de389b2c5fd228146095530c8f4a4366ed` / 4,508 B | `f45179ca287f224f0d5138349a6f7fbff20a0410edd5654e9fc0c6d8deda7494` / 11,238 B | 部署/回退 |
| 5 | `docs\P0_RELEASE_NOTES.md` | 新增 | — | `edfc824e25345b563962ea8aa5e992dbed51b5ac329d3af7a62e82d648b1bad4` / 11,252 B | 版本说明 |
| 6 | `docs\DOC_INDEX.md` | 新增 | — | `93622237ca737658666efb8fe29046db237f25d218e42e15f04179a3723f9a9a` / 6,450 B | 文档索引/过期标记 |
| 7 | `MANIFEST.json` | 新增 | — | 机器可读清单（含 gate 结果，见本目录） | |
| 8 | `REPORT.md` | 新增 | — | 本文件 | |

> 不替换 `docs\SHA256SUMS.txt`：它覆盖整包文件，应在 P0 合并打包定稿后统一重生成。

### 3.1 非包内交付（不合并进运行包）

| 文件 | 用途 | 验证 |
|---|---|---|
| `devdocs\pcport\README.md` | 开发仓 `README.md` 修正版全文 | 见 §7 |
| `devdocs\pcport\docs\USAGE.md` | 开发仓 `docs\USAGE.md` 修正版全文 | 见 §7 |
| `devdocs\pcport-docs.patch` | 上述两文件的统一 diff（相对 pcport 根） | `tools\apply_docs_patch.py --check` PASS |
| `tools\apply_docs_patch.py` | BOM-aware diff 应用器（--check / --out） | 应用结果与 devdocs 全文逐字节相同 |
| `tools\refresh_version_hashes.ps1` | 按包根实际文件刷新 `VERSION_HASH` 块（-Check 语义比对） | 对 live D `-Check` PASS |
| `tools\verify_p0_docs.ps1` | 24 项自动校验（F10/热键/面板/宽屏/启动器/已知问题/哈希/live 未改/补丁/MANIFEST/索引/REPORT） | 全 PASS（§5） |

---

## 4. 功能说明（文档包内容）

1. **README.txt**：包定位/运行条件、4 个根启动器 + advanced 分类、完整热键表
   （F2–F12 + ESC/F1 语义）、F10 默认开与原生入口、6 页设置面板、双卡/F5/F9/F7/
   自动存档/标题快照、中文与取名、画面/渲染、**宽屏暂停**、音频、已知问题摘要、
   自检命令、`VERSION_HASH` 块、回退入口、文档索引。
2. **docs/USAGE.md**：从「三个概念」到 FAQ 的完整手册；含启动器全表（含 advanced）、
   热键、面板 6 页逐页说明、改动确认流程、INI 全字段默认值（与
   `--settings-info --no-config` 实测一致）、双卡/即时存档、中文/字形/取名覆盖层、
   渲染与 **§8.4 宽屏暂停**、音频、常用 CLI、自检、11 条 FAQ、文件/回退指针。
3. **docs/KNOWN_ISSUES.md**：按「P0 本轮目标（P0-1..P0-7）/ 既有（K/A/T/S 类）/
   设计行为」组织，逐条给影响与回退开关；明确 F10 文档不一致已修（P0-6）。
4. **docs/DEPLOY_ROLLBACK.md**：基线哈希（含 title/boot 快照）、文档合并步骤、
   部署后验证、运行期开关表、P0→textfix→M2+M3+M4→M2+M3 分级回退、DLL 级回退、
   注意事项（不覆盖 save、dither 一致性、宽屏暂停）。
5. **docs/P0_RELEASE_NOTES.md**：版本/哈希、文档修正清单、继承的运行时基线
   （M2/M3/M4/textfix）、P0 修复项与文档落点、验证口径、升级/回退、风险。
6. **docs/DOC_INDEX.md**：当前有效文档 / 历史依据 / 过期文档（README_HEAD、
   README_FINAL_NAME_MENU、FINAL24 等）三类，并标注 `gpu_ds_lazyvram.dll`、
   旧侧车等非运行文件。

---

## 5. 触发、复现与验收标准

> 本包是文档补丁，没有游戏内触发点；"触发/复现"= 在包根执行下列核对命令。

### 5.1 验收命令（可执行）

```powershell
# A. 交付包自检（24 项，含 F10/热键/面板/宽屏/启动器/已知问题/哈希/补丁/MANIFEST）
powershell -NoProfile -ExecutionPolicy Bypass -File <p0-docs>\tools\verify_p0_docs.ps1 `
    -Root <p0-docs>\deliver -Target D:\DQ4_PC_CN -PcportRoot D:\dq4-kit\dq4-port\pcport
# 判据：最后一行 RESULT: PASS (24/24 checks PASS)，报告写到 work\verify\VERIFY_REPORT.txt

# B. F10 默认开（运行时事实）
.\dq4pc.exe --settings-info --no-config    # 判据：输出含 [ui] 且 panel_key_f10=1

# C. 面板/取名自检
.\dq4pc.exe --panel-selftest               # 判据：PASS=172 FAIL=0
.\dq4pc.exe --name-input-shot <dir> --name-input-data data\nameinput
                                           # 判据：checks: PASS=177 FAIL=0（36 状态）

# D. VERSION_HASH 块与包内文件一致（打包后刷新前）
powershell -File <p0-docs>\tools\refresh_version_hashes.ps1 -Root <包根> -DocsDir <p0-docs>\deliver -Check
                                           # 判据：RESULT: PASS

# E. 开发仓文档补丁可应用且与交付全文逐字节一致
py -3 <p0-docs>\tools\apply_docs_patch.py <pcport> <p0-docs>\devdocs\pcport-docs.patch --check
```

### 5.2 自测结果（2026-12-07）

| 检查 | 结果 |
|---|---|
| `verify_p0_docs.ps1` | **PASS**（24/24；见 `work\verify\VERIFY_REPORT.txt`） |
| `refresh_version_hashes.ps1 -Check`（对 live D） | PASS（README/DEPLOY 两个块均 MATCH） |
| `apply_docs_patch.py --check`（对 pcport） | PASS（README 7 hunks / USAGE 12 hunks） |
| 补丁应用结果 vs `devdocs\pcport` 全文 | 逐字节相同（SHA256 一致） |
| live 运行文件未改（纪律） | PASS（7 个运行时文件 sha 与基线一致） |
| 证据：`--settings-info --no-config` | `panel_key_f10=1`、`hud=1`、`renderer=auto`…（`work\settings_info_default.txt`） |
| 证据：`--panel-selftest` | `PASS=172 FAIL=0`（`work\panel_selftest.txt`） |
| 证据：`--name-input-shot` | `PASS=177 FAIL=0`（`work\nameui_check.log`） |

---

## 6. 应用/合并方法（给 p0-qa-merge / lead）

1. **文档合并**（按包根相对路径）：
   - `deliver\README.txt` → `<包根>\README.txt`（替换）
   - `deliver\docs\USAGE.md`、`KNOWN_ISSUES.md`、`P0_RELEASE_NOTES.md`、`DOC_INDEX.md`
     → `<包根>\docs\`（新增）
   - `deliver\docs\DEPLOY_ROLLBACK.md` → `<包根>\docs\DEPLOY_ROLLBACK.md`（替换）
   - `MANIFEST.json` / `REPORT.md` **不部署**（交付审计用）。
2. **部署前备份**：`README.txt`、`docs\DEPLOY_ROLLBACK.md`（命令见 DEPLOY_ROLLBACK §1.2）。
3. **打包后刷新哈希**：合并线若产生了新 exe/DLL，先
   `tools\refresh_version_hashes.ps1 -Root <包根>`（脚本默认用 `deliver\` 下的文档；
   部署到包根后请把 `-DocsDir` 指向包根），再统一重生成 `docs\SHA256SUMS.txt`。
   若 P0 只改 exe，`VERSION_HASH` 块仅 exe 行变化，数据/DLL 行保持不变。
4. **开发仓补丁**（可选、不随包）：在 `pcport` 根应用
   `devdocs\pcport-docs.patch`（`tools\apply_docs_patch.py <pcport> <patch> --out <tmp>`
   验证后再覆盖），或用 `devdocs\pcport\` 全文覆盖。它修的是开发仓
   README/USAGE 的 F10 默认值、F8/F1/ESC/面板页数/自检数字。
5. **不合并**：`docs\SHA256SUMS.txt` 由打包线重生成；历史文档（README_HEAD 等）
   保留但由 DOC_INDEX 标注过期。

---

## 7. 开发仓文档补丁（devdocs）

| 文件 | base sha256 | new sha256 | hunks |
|---|---|---|---|
| `pcport\README.md` | （见 MANIFEST dev_only_files） | `3886c2905159f30eb81730461f882fc28e97a6445ebc6123218f0ef42837d192` | 7 |
| `pcport\docs\USAGE.md` | 同上 | `2d3237f019c52f1e6a6abe4469858af00b819d5c5eee03db6a2930a31af6b0d6` | 12 |

补丁内容：F10 默认开（README 2 处、USAGE 3 处 + INI 示例/字段表）、F7/F8/Ctrl+F8/F12
热键、F1 移除/ESC 不退出、6 页面板表、自检数字 172/177、INI 全字段扩展
（audio output/buffers/spu、game fast_boot、cheats/graphics）、已知限制更新
（取名覆盖层、双卡、宽屏暂停）、语言/F10 说明。头部加「文档状态」注记，指向运行包
当前文档。

---

## 8. 回退方法

1. **文档回退**：恢复部署前备份（`README.txt`、`docs\DEPLOY_ROLLBACK.md`），删除新增
   `docs\USAGE.md` / `KNOWN_ISSUES.md` / `P0_RELEASE_NOTES.md` / `DOC_INDEX.md` 即可。
   （本包不改任何运行文件，回退文档不涉及 exe/数据/存档。）
2. **开发仓回退**：`pcport\README.md` / `docs\USAGE.md` 用应用前备份覆盖；
   或对补丁反向应用（两文件 base 已记录在 `MANIFEST.json.dev_only_files`）。
3. **运行时回退**（若 P0 运行时包已部署）：见 `deliver\docs\DEPLOY_ROLLBACK.md` §2–§4，
   含 P0→textfix-merge（5 文件，期望哈希）→M2+M3+M4→M2+M3、DLL 级和运行期开关。
   回退不覆盖 `save\`。

---

## 9. 已知风险 / 限制

1. **哈希时效**：`VERSION_HASH` 块与 §0 基线表是"部署前实测"（textfix-merge）。
   P0 合并后 exe（可能还有 gpu_ds.dll）会变化；**必须在打包后运行
   `refresh_version_hashes.ps1`**，否则 README/DEPLOY 的 exe 行会与包内文件不一致。
   `P0_RELEASE_NOTES.md §1` 的完整表同样需手工/脚本同步（它是基线溯源表）。
2. **P0 修复状态**：KNOWN_ISSUES 中 P0-1..P0-7 的终态取决于各修复线与
   `p0-qa-merge` 终验；文档已按任务目标列出，合并后应把已修复项改为"已修复"。
   文档不预判修复结果。
3. **事实依赖**：热键/面板/默认值等以当前 textfix-merge exe 源码与离线自检为准
   （`final-m2m3m4-merge\src` + textfix 2 文件补丁 = `textfix-merge\merged\src`）；
   若 P0 修复改变 F 键行为，需同步 README/USAGE。
4. **不覆盖 `docs\SHA256SUMS.txt`**：若合并线直接整目录拷贝本 deliver，会缺
   `docs\SHA256SUMS.txt` 的更新——必须在打包定稿后重生成。
5. **文档不改变运行时**：本包不修任何已知 bug；KNOWN_ISSUES 是披露而非修复。
6. **开发仓补丁未应用**：按本任务纪律只写 `p0-docs\`，补丁需 lead 决定是否落到
   开发仓；未应用时 `pcport\` 的 F10 旧说法仍存在（运行包文档已正确）。
7. **宽屏暂停的边界**：文档声明 wide 不测不改；若未来恢复 wide 线，README §6、
   USAGE §8.4、KNOWN_ISSUES K-6 需同步解除暂停说明。

---

## 10. 纪律自查

- 写入范围：仅 `build\tmp\p0-docs\`（deliver/devdocs/tools/work）；任务开始后
  `pcport` 内本目录外 0 文件被修改。
- live `D:\DQ4_PC_CN`：0 文件被写；7 个运行时文件 sha 与基线一致（verify D2 PASS）。
- 未改 `pcport\src` / `pcport\build\dq4pc.exe` / 其它 agent 目录。
- 为核对事实复制的 `dq4pc.exe` 在 `work\bin\`（只读运行 `--settings-info` /
  `--panel-selftest` / `--name-input-shot`，不写 live）。

---

## 11. 证据索引（相对 `build\tmp\p0-docs\`）

| 路径 | 内容 |
|---|---|
| `work\settings_info_default.txt` | `dq4pc.exe --settings-info --no-config` 输出（含 `panel_key_f10=1`） |
| `work\panel_selftest.txt` | `--panel-selftest` 输出（PASS=172 FAIL=0） |
| `work\nameui_check.log` | `--name-input-shot` 输出（PASS=177 FAIL=0 / 36 状态） |
| `work\verify\VERIFY_REPORT.txt` | 24 项校验报告 |
| `work\verify\patch_check.txt` | 补丁 dry-run + 应用输出 |
| `work\make_devdocs_patch.py` / `make_manifest.py` | 补丁/MANIFEST 生成脚本（可重放） |
| `devdocs\pcport-docs.patch` | 开发仓文档统一 diff |
| `deliver\MANIFEST.json` | 机器可读交付清单（base/new sha、gates） |
| `SHA256SUMS.txt`（p0-docs 根） | 本交付物（deliver/devdocs/tools）自身校验 |
