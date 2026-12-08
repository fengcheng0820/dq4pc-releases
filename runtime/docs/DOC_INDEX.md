# DQ4 PC · 文档索引（FINAL P0）

更新：2026-12-07 · 适用：FINAL P0 候选（基线 = FINAL M2+M3+M4 + textfix-merge）

包内 `docs\` 积累了多代开发报告。**请优先阅读"当前有效"一栏**；其余为历史证据，
其中部分描述的是旧 exe（A473 / FINAL24 / FINAL23 等），不要再按它们操作。

---

## 1. 当前有效（FINAL P0 文档包）

| 文档 | 内容 | 状态 |
|---|---|---|
| `..\README.txt` | 包总说明：版本、启动器、热键、F10 默认开、宽屏暂停、已知问题、哈希 | **当前** |
| `USAGE.md` | 完整使用说明：启动器/热键/面板 6 页/INI 全字段/CLI/自检/FAQ | **当前** |
| `KNOWN_ISSUES.md` | 已知 bug/限制清单（P0 目标 / 既有 / 设计行为 + 回退开关） | **当前** |
| `DEPLOY_ROLLBACK.md` | 部署/回退：基线哈希、分级回退、运行期开关、验证命令 | **当前** |
| `P0_RELEASE_NOTES.md` | P0 版本说明：版本/哈希、文档修正、继承基线、验证口径 | **当前** |
| `DOC_INDEX.md` | 本文件：文档索引与过期标记 | **当前** |
| `SHA256SUMS.txt` | 包级逐文件校验 | 包内容定稿后重生成（当前为 textfix 包版本） |

---

## 2. 当前版本的技术依据（可查证，不用于日常操作）

| 文档 | 说明 |
|---|---|
| `TEXTFIX_MERGE_REPORT.md` | **当前文本数据来源**：速度窗/战绩/面板「游」四项修复的合并报告（含 exe/侧车/uit/fontdb 哈希、388/388 PNG、回退 7/7） |
| `BUILD_AUDIT.txt` / `DATA_AUDIT.txt` / `VERIFICATION_LOG.txt` / `verification_summary.json` | textfix 候选 exe/数据审计与门禁日志（当前 exe `5E730582…` 的逐字节依据） |
| `FINAL_M2M3M4_MERGE_REPORT.md` | **当前 exe 基线来源**：M2+M3+M4 合并（`6F1330C0…`；gpu_ds `BEF45B16…`、spu `EF7DBC31…`） |
| `FINAL_M2M3M4_VERIFICATION.md` | M2+M3+M4 终验矩阵与已知问题清单（KNOWN_ISSUES 的原始出处） |
| `FINAL_M2M3M4_DEPLOY_ROLLBACK.md` | M2+M3+M4 部署/回退（历史下一级回退，见新 DEPLOY_ROLLBACK §4） |
| `UPSTREAM_M2_AUDIO_REPORT.md` / `UPSTREAM_M2_AUDIO_ROLLBACK.md` | M2 音频上游修复与回退（历史依据） |
| `UPSTREAM_M3_GFX_OPT_REPORT.md` / `UPSTREAM_M3_GFX_DEPLOY_ROLLBACK.md` | M3 画面/DS 首帧/4x/8x 上游报告（历史依据；wide 未测） |
| `UPSTREAM_M4_PERF_REPORT.md` / `UPSTREAM_M4_PERF_ROLLBACK.md` | M4 性能上游报告（历史依据） |
| `evidence\` | 关键对照截图（速度窗/战绩/面板「游」/JP 标题等） |
| `patches\` | 历史源码/数据补丁（审计用） |

---

## 3. 历史/过期文档（不要按其操作）

### 3.1 旧包 README（exe 已非当前版本，含过期 F10/热键/启动器描述）

| 文档 | 过期原因 |
|---|---|
| `README_HEAD.txt` | FINAL-NAME-MENU 包说明（exe `A4739735…`），**F10 文档与热键表已过时**；已知问题清单可作历史参考 |
| `README_FINAL_NAME_MENU.txt` | 同上的长版；含 FINAL24/FINAL23 时代 F8/热键/启动器说明 |
| `FALLBACK_README_HEAD.txt` | 旧 fallback 包（`8160D8F2…`）说明 |
| `FINAL24_*`（MERGE/VERIFICATION/RESULTS/DEPLOY） | FINAL24 时代（exe `085D4B5F…`）报告 |
| `FINAL23_*` / `FINAL22_*` / `FINAL21_*` / `FINAL20_*` … `FINAL5_NOTES.md` | 更早版本说明，仅历史 |

### 3.2 旧功能线报告（对应代码早已并入当前基线，文档描述的是当时候选）

`FINAL_UI_*`（含 `FINAL_UI_DEPLOY_ROLLBACK.md`，其中「F10 文档与代码不一致」条目
已在 P0 文档包修正）、`MENU_LAYOUT_FIX_*`、`NAMEFLOW_*`、`NAMEFONT_*`、
`NAME*`、`FINAL_NAME_MENU_*`、`M2M3_DEPLOY_ROLLBACK.md` / `M2M3_MERGE_REPORT.md` /
`M2M3_VERIFICATION.md`（被 `FINAL_M2M3M4_*` 取代）、`FINAL11–FINAL14*_NOTES/HOTFIX`、
`PERF_FINAL13_*`、`FONT_DSFIX_FINAL11.md`、`GFX_DS_OPTIONS*.md`、`PAGEFIX_V145.md`、
`TEXT_LAYOUT_V151.md`、`TEXT_REVIEW_V143.md`、`TRANSLATION_FIX_V*`、
`AB_HYBRID_*`、`EMULATOR_REUSE_FEASIBILITY.md`、`CHEAT_PLAN.md`、`RENDER_OPTIMIZATION_PLAN.md`、
`SETTINGS_PLAN.md`、`CHINESE_NAME_INPUT_PLAN.md`（规划/历史方案，非当前操作手册）。

> 这些文件建议保留为开发档案，但**不要**把其中的 exe 哈希、热键、F10 默认值、
> 启动器清单、宽屏状态当作当前行为——以 README/USAGE/KNOWN_ISSUES 为准。

---

## 4. 包内非文档文件的状态（容易误用）

| 路径 | 状态 |
|---|---|
| `gpu_ds_lazyvram.dll` | **实验/未使用**：没有启动器引用；当前 `gpu_ds.dll` 才是运行核心。不要改名替换 `gpu_ds.dll`。 |
| `dq4pc_framework.exe` | 可选旧 .NET Framework fallback（FINAL13a，无双卡/4x/新 UI）；仅 `advanced\play_cn_framework.cmd` 使用。 |
| `data\cntext\cntext_inject_v145.bin` / `_v147.bin` / `_v160.bin` | **历史备份**，运行时不加载（只读 `cntext_inject.bin`）。`_v160.bin` = textfix 基线侧车（`94876D87…`），可作回退资产；v145/v147 更旧。 |
| `data\cntext\uitranslate.bin` | 与根目录 `uitranslate.bin` 同哈希（`28D55299…`），运行期按根目录加载；保留两份仅为兼容。 |
| `data\fontdb\font1_8x14.bin` / `fontdb_font2.bin` / `fontdb_extras.bin` | 当前字库（运行必需/可选）；旧版本包的同名字库不要混用。 |
| `save\dq4pc.ini.bak` / `dq4pc_pgxp_off.ini.bak` | 用户设置历史备份，可留可删（不影响运行）。 |
| `save\states\slot*.bin` / `autosave.bin` | 用户即时存档，**不要**在升级时覆盖或清理。 |
| `save\dq4_cn2.mcr` | 2 号记忆卡（测试/用户卡）。 |
| `textures\SLPM-86916\` | 纹理替换包目录（默认空）；启用需 `--tex-replacements` 或 `advanced\play_cn_textures.cmd`。 |
| `game\Scph1001.bin` / `DQ4_JP.img` | 用户提供的 BIOS/镜像，不随包分发。 |
| `screenshots\` | F2 截图输出（可自行清理）。 |
| `battle_freeze.log` / `diag.log` / `save\audio_diag.txt` / `window_crash.log` | 历史诊断日志，非运行必需。 |

---

## 5. 阅读顺序建议

1. 新用户：`README.txt` → `USAGE.md`（§1–§5）→ 遇到问题查 `KNOWN_ISSUES.md` / FAQ。
2. 升级/回退：`DEPLOY_ROLLBACK.md` → `P0_RELEASE_NOTES.md`（哈希/版本块）。
3. 查历史实现依据：`FINAL_M2M3M4_*` → `TEXTFIX_MERGE_REPORT.md` → `UPSTREAM_M2/M3/M4_*`。
4. 旧文档只作档案：见 §3 列表；有任何冲突以本索引 §1 的"当前"文档为准。
