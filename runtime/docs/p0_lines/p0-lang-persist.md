# p0-lang-persist — 语言 INI 持久化修复（CN/JP）

- 执行：agent `p0-lang-persist`（delegated by `lead`），2026-12-07 23:47 起（Asia/Shanghai）
- 工作目录 / **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\p0-lang-persist\`
  （未写 live `D:\DQ4_PC_CN`、未写 `pcport\src` / `pcport\docs` / `pcport\build` 其它目录、
  未动镜像/BIOS/记忆卡、未动 wide；测试全部使用本目录私有包/state/卡/INI，唯一名字前缀 `win_`/`h_`）
- 合并基线：textfix-merge 最终包 `dq4pc.exe` = **5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3**（166,008,934 B）
  源码 = `build\tmp\textfix-merge\merged\src`（61 文件）
- 候选 exe：**68897236811FD59775E8CED4B1F73C3BBBECC3ACAC0D20AC031A0613B8FFADB1**（166,013,030 B）
- **总判定：PASS**（核心场景修复；F8/面板双向 + 重启持久化通过；CN 5×4 388/388 PNG 与文本计数
  全同；JP title/速度/战绩/面板/音色/F5-F9 与当前 D exe 逐字节/逐行为一致；无回归；回退可用）

---

## 0. 结论一览

| # | 项目 | 结果 | 证据（本目录） |
|---|---|---|---|
| 1 | 复现原 bug：INI `language=jp` + 启动器 `--cn` | **复现**（旧 exe 启动 CN，退出把 INI 回写成 `cn`） | `deliver\evidence\win_matrix_summary.json`（`win_base_ini_jp`、`win_base_restart_f8_cn2jp`） |
| 2 | 修复：INI `language=jp` + `--cn` | **PASS**（启动 JP，INI 保持 jp，重启仍 JP） | 同上（`win_cand_ini_jp`）；`deliver\evidence\lang_log_digest.txt` |
| 3 | 修复：INI `language=cn` / 无 INI / 无 language 键 / 非法值 + `--cn` | **PASS**（均启动 CN = 启动器默认中文不变） | `win_cand_ini_cn` / `win_cand_noini` / `win_cand_ini_absent` / `win_cand_ini_invalid` |
| 4 | F8 双向（jp↔cn）+ 退出写回 + 重启 | **PASS**（17/17 窗口用例） | `deliver\evidence\win_matrix_summary.json` |
| 5 | 设置面板「游戏」页「语言」切换 + 写回 + 重启 | **PASS**（3/3） | `deliver\evidence\panel_chain_summary.json`、`panel_language_row_after_toggle.png` |
| 6 | `--lang` 为一次性 CLI 覆盖、不污染 INI | **PASS**（重启回到 INI 偏好） | `win_cand_langcli_cn` / `win_cand_restart_langcli` / `win_cand_langcli_jp_noini` |
| 7 | 启动语言解析矩阵（headless，含渲染/文本级证据） | **PASS**（12/12 解析 + 5/5 PNG 关系） | `deliver\evidence\headless_matrix_summary.json` |
| 8 | 无回归：候选 vs 当前 D exe（5E730582）同参数逐字节/逐行为一致 | **PASS**（16/16） | `deliver\evidence\noregress_summary.json` |
| 9 | CN 验收 5 场景 × 4 档（1x/4x/8x/1x_soft） | **PASS**（27/27 checks，388/388 PNG identical，120 项文本计数 diff=0） | `deliver\evidence\cn_summary.json`（明细在 `work\cn\`） |
| 10 | 真窗口 F5/F9 + 双卡 + 音频 state-load | **PASS**（基线与候选行为一致） | `deliver\evidence\f5f9_summary.json` |
| 11 | 构建可复现 | **PASS**（同一 SDK/flags：未打补丁重建 == 5E730582；打补丁重建两次 == 68897236） | `deliver\evidence\build_*.log` |
| 12 | 回退 | **可用**（换回 exe 即回退；源码级 revert 脚本已给） | `deliver\rollback\`、`deliver\patch\apply.ps1` |

---

## 1. 根因（源码定位 + 旧 exe 实测复现）

### 1.1 旧行为链（5E730582）

1. `program.cs` 启动时 `Settings.Load(...)` 读 INI，`[general] language=` 只写进
   `Settings.Language`（`settings.cs` 里注释为「占位/暂不生效」）。
2. 语言初始化块（原 `program.cs:1251` 附近）：
   ```csharp
   bool wantCn = langArg == null || langArg == "cn" || ...;   // 无 --lang 时为 true
   LangToggle.Init(cnReady, wantCn);                          // --cn => 启动 CN
   ```
   → 只要启动器传 `--cn`（`play_cn*.cmd` 固定传），**INI 里的 jp 偏好被直接覆盖**成 CN；
   `LangToggle.Init` 内又把 `Settings.Language` 改成 `"cn"`。
3. `win.cs` 关窗 `OnFormClosing -> SaveSettingsNow("window close")`，`Settings.SaveTo` →
   `BuildIniText` 无条件写 `language=<Settings.Language>`：
   → 运行期由 `--cn` 推导出的 `cn` 被**回写进 INI**，用户 `language=jp` 永久丢失。
4. 即使旧 exe 里 F8 切到 JP 并退出（INI 变成 jp），**下次启动仍被 `--cn` 覆盖成 CN**——
   「jp 持久」在启动侧也不成立。

### 1.2 实测复现（旧 exe，真实窗口 + 真实 INI 文件）

`win_base_ini_jp`：私有包内 `save\dq4pc.ini` 写 `language=jp`，用与启动器等价的参数启动
（`--window --bios --image --memcard --memcard2 --cn --fontdb ... --cntext ... --gpu-hw`），
窗口自动正常关闭（`[settings] saved (window close)`）：

```
[settings] loaded save\dq4pc.ini
[lang] runtime language=CN available=1 (F8 toggles)     <-- INI 的 jp 被 --cn 覆盖
[settings] saved (window close) -> save\dq4pc.ini
```
退出后 INI：`language=cn`（原为 jp）。证据：`deliver\evidence\ini_after\win_base_ini_jp.ini`。
另：`win_base_f8_cn2jp`（旧 exe 启动 CN，F8→JP，退出 INI=jp）后重启 `win_base_restart_f8_cn2jp`
依旧是 `runtime language=CN`，INI 又被写回 `cn` —— 证明设置即使写回也不被启动侧尊重。

---

## 2. 修复语义（优先级 + 写回规则）

### 2.1 启动语言优先级（`program.cs`）

| 优先级 | 来源 | 生效范围 | 说明 |
|---|---|---|---|
| 1 | `--lang cn\|jp` | **仅本次运行** | 显式 CLI 覆盖；退出不写回 INI（除非本次又 F8/面板切换） |
| 2 | INI `[general] language=` | 持久偏好 | **即使启动器传 `--cn` 也优先**（jp 就启动日文） |
| 3 | `--cn` 默认 | 本次运行 | 无偏好（无 INI / 无 language 键 / 非法值）时沿用旧语义：`--cn` = 中文 |
| 4 | 默认 | 本次运行 | 无 `--cn` = 日文（与旧版一致） |

无 CN 资源（没给 `--cn`/侧车/字库）时 `available=0`，即使偏好 CN 也以 JP 运行并告警，
但 INI 偏好不会被改写（下次带 `--cn` 启动仍是 CN）。

### 2.2 写回规则（`settings.cs`）

`BuildIniText()` 写 `language=` 时取 `Settings.PersistLanguage()`：

| INI 已有偏好 | 本次 F8/面板显式切换 | 本次 `--lang` | 写回值 |
|---|---|---|---|
| 有 | 否 | 任意 | **INI 原偏好**（`--cn`/存档语言/脚本切换都不覆盖） |
| 有 | 是 | 任意 | 当前运行语言（用户最新选择） |
| 无 | 是 | 任意 | 当前运行语言 |
| 无 | 否 | 是 | **不写 language= 行**（CLI 一次性覆盖不污染下次启动） |
| 无 | 否 | 否 | 当前运行语言（首次运行把启动默认固化，旧行为） |

显式用户动作 = 窗口 F8（`LangToggle.RequestToggle`）/ 设置面板「语言」行
（`LangToggle.RequestMode`）；两者置 `Settings.LanguageUserChanged=true`（退出时写回）。
读档（F9 / `--load-state`）按存档 meta 语言临时切换运行模式，**不改写 INI 偏好**；
`--lang-toggle-frames` 自动化脚本切换同理不置用户标志。

### 2.3 其它行为保持

- F8 仅在 CN 资源已加载时可用；`--lang-lock` 仍锁定；提示/toast/日志文本不变。
- 读档语言 meta、存档写 meta（`Savestate`）未改。
- 设置面板「恢复默认」不再把运行中的语言强制改回 jp（`ResetDefaultsPreservingRuntime` 保留语言）。
- 面板语言行在不可用/锁定时给提示且不再改运行期状态（旧代码会改 `Settings.Language` 但请求被忽略）。

---

## 3. 改动清单（相对基座源码 `build\tmp\textfix-merge\merged\src`）

仅 3 个源文件；**其余 58 个源文件逐字节不变**（含 `win.cs`、`ws.cs`、`gpu*.cs`、`displayfx.cs`、
`interp.cs`、`titlecn.cs` 等 wide/M2/M3/M4/文本修复相关文件——本补丁不碰）。

| 文件 | 基座 sha256 | 新 sha256 | 改动摘要 |
|---|---|---|---|
| `src/langtoggle.cs` | `9ca74df30c7ad2ffc5cde123ca8659bd7bbb91938a938ee9f53a8df194ae4ac7` | `23584afb5d253586d8ccbf5380deccb1ac6b53c1fc9a154231bd02a91467889f` | +2 行置用户显式选择标志；`DebugState` 附持久化状态 |
| `src/program.cs` | `e0383308ffbf29605a3905545cb32b0c9b29bbc443af5f425c2df0592e8a26a9` | `8d04b3cec4f93653c6b038d0a27f9ab585dc062cf7d9f1eeb199614b2c0cbf8c` | 启动语言优先级解析（CLI>INI>--cn 默认）+ `[lang] startup language=... source=...` 日志 |
| `src/settings.cs` | `97df9f5c929711bf14defb5bc2c3ae4e5950a7a589a7e418ebcb69c3489ab2cb` | `9d8922e1ccb9336871f97188615e4ca2234f769706852931207c7a25c5e60900` | language 解析/规范化/偏好标记、`PersistLanguage()` 写回规则、面板语言行安全化、恢复默认保留语言 |

统一 diff：`deliver\patch\p0-lang-persist.patch`（sha256 `0b18f1948a2bb1d843dbd6d0f9d629b6cfa342da35a25bcd7702f70b7885afb1`）。
应用/回退脚本：`deliver\patch\apply.ps1`（逐文件校验基座/新 sha 后替换，`-Revert` 反向）。

---

## 4. 构建与可复现性

- 工具链：便携 .NET SDK **8.0.428**（`build\tmp\textfix-records\dotnet`，只读使用）。
- 命令（与 textfix-merge 完全同 flags）：
  ```
  dotnet publish <proj> -c Release -r win-x64 --self-contained true
    -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true
    -p:EnableCompressionInSingleFile=false -p:PublishReadyToRun=true -o <out>   # R2R 必需！
  ```
  本任务封装：`tools\build_exe.ps1 -ProjectDir <src树> -OutDir <out>`。
- ⚠ 复现哈希必须带 **`-p:PublishReadyToRun=true`**（`textfix-merge\build_exe.ps1` 里是 `-R2R` 开关，默认不加）：
  缺 R2R 会得到 147,056,880 B 的非 R2R 构建（行为等价但 exe 大小/sha256 不同，无法与 5E730582/68897236 对上）。
- 确定性复核（同一环境）：
  - 未打补丁重建 → **5E730582…**（166,008,934 B）== 当前 D exe，`build_base_r2r.log`；
  - 打补丁重建 **两次** → 均为 **68897236…**（166,013,030 B），`build_cand.log` + `build_cand_rebuild.log`。
- 候选包与基座包除 `dq4pc.exe` 外全部运行时文件逐字节相同（`uitranslate.bin`、侧车、
  fontdb、`gpu_ds.dll`、`spu_ds.dll`、`System.Text.Encoding.CodePages.dll` 均为 `SAME`）。

---

## 5. 自测结果（全部在本目录私有包内执行）

### 5.1 真实窗口矩阵：17/17 PASS（`tools\run_win_matrix.ps1`）

真实 `--window` + 私有 `save\dq4pc.ini` + 快速启动快照（无 lang meta 的 `boot_game_cn.bin`）+
真实 F8 按键（SendInput）+ `DQ4_WINDOW_AUTOCLOSE_MS` 正常关窗（走 `Settings.SaveTo`）。
（`CAND`=候选 68897236；`BASE`=当前 D 5E730582；`start` 取 `[lang] startup language=`，旧 exe 无该行时取 `[lang] runtime language=`）

| 用例 | exe | INI 前 | 期望启动 | 实测启动 | 退出后 INI | 判定 |
|---|---|---|---|---|---|---|
| win_cand_ini_jp | CAND | jp | JP | **JP** | **jp** | PASS |
| win_base_ini_jp（复现） | BASE | jp | CN | CN | **cn**（被回写） | PASS |
| win_cand_ini_cn | CAND | cn | CN | CN | cn | PASS |
| win_cand_noini（启动器默认） | CAND | 无文件 | CN | CN | cn | PASS |
| win_cand_ini_absent（无 language 键） | CAND | version only | CN | CN | cn | PASS |
| win_cand_ini_invalid | CAND | `klingon` | CN | CN | cn（修复） | PASS |
| win_cand_f8_jp2cn | CAND | jp | JP | JP | cn（F8 写回） | PASS |
| win_cand_restart_f8_jp2cn | CAND | 复用上例 | CN | CN | cn | PASS |
| win_cand_f8_cn2jp | CAND | cn | CN | CN | jp（F8 写回） | PASS |
| win_cand_restart_f8_cn2jp | CAND | 复用上例 | JP | JP | jp | PASS |
| win_cand_langcli_cn | CAND | jp | CN（`--lang cn`） | CN | **jp（不写回）** | PASS |
| win_cand_restart_langcli | CAND | 复用上例 | JP | JP | jp | PASS |
| win_cand_langcli_jp_noini | CAND | 无文件 | JP（`--lang jp`） | JP | **无 language 行** | PASS |
| win_cand_restart_langcli_jp | CAND | 复用上例 | CN（默认） | CN | cn | PASS |
| win_base_ini_cn（对照） | BASE | cn | CN | CN | cn | PASS |
| win_base_f8_cn2jp（对照） | BASE | cn | CN | CN | jp | PASS |
| win_base_restart_f8_cn2jp（对照：旧版启动不认 jp） | BASE | 复用上例 jp | CN | **CN** | cn（又被覆盖） | PASS |

F8 日志样例（候选）：`[lang] hotkey: request -> 中文` →
`[lang] mode JP -> CN (hotkey) toggles=1 ... user=1 persist=cn`；退出 `[settings] saved (window close) -> save\dq4pc.ini`。

### 5.2 设置面板「语言」行：3/3 PASS（`tools\run_panel_chain.ps1`，确定性 `--panel-script` 驱动）

面板脚本：`open → Down×4（游戏页）→ Enter → Down×6（语言行）→ Enter → close → Enter（保存=是）→ quit`。

- `win_cand_panel_jp2cn`：启动 JP → 面板切中文 → 面板关闭即写盘 → INI **cn**；`[lang] mode JP -> CN (script) ... user=1 persist=cn`。
- `win_cand_restart_panel_jp2cn`：重启 → **CN**（INI cn）。
- `win_cand_panel_cn2jp`：启动 CN → 面板切日文 → INI **jp** → 重启 → **JP**。
- 截图 `panel_language_row_after_toggle.png`：游戏页「语言」行高亮，值为「中文」。

### 5.3 启动语言解析矩阵（headless，确定性）：12/12 + 5/5 PASS（`tools\run_headless_matrix.ps1`）

`state_s01b`（无 lang meta）+ 私有最小 INI 经 `--config` 读取，480 帧、按圈推进教会对话；
`[lang] startup language=` 判定启动语言，`[textbuf]` 头按侧车 cmap 解码区分 CN/日文。

| 用例 | exe | INI | 期望 | 实测 | 文本/渲染证据 |
|---|---|---|---|---|---|
| h_base_ini_jp | BASE | jp | CN | CN | textbuf 60 allocs / 127 字直接命中侧车 cmap（bug：jp 被 --cn 覆盖） |
| h_base_ini_jp_langjp | BASE | jp | JP | JP | 无 CN 文本窗（--lang jp 生效） |
| h_base_nocn | BASE | 无 | JP | JP | 纯日文参考 |
| h_cand_ini_jp | CAND | jp | JP | **JP** | 与 base `--lang jp`、与候选纯日文 PNG **13/13 全同** |
| h_cand_ini_cn | CAND | cn | CN | CN | textbuf 60 allocs / 127 字命中侧车 cmap；与 base CN 渲染 PNG 全同 |
| h_cand_noini / ini_absent / ini_invalid | CAND | 无/无键/非法 | CN | CN | textbuf 60 allocs / 127 字命中侧车 cmap、PNG 与 INI cn 全同 |
| h_cand_ini_jp_langcn | CAND | jp + `--lang cn` | CN | CN | textbuf 60 allocs / 127 字命中侧车 cmap；PNG 与 CN 渲染全同 |
| h_cand_ini_cn_langjp | CAND | cn + `--lang jp` | JP | JP | 无 CN 文本窗；PNG 与 JP 渲染全同 |
| h_cand_ini_jp_nocn | CAND | jp，无 --cn | JP | JP | 无 CN 文本窗 |
| h_cand_pure_jp | CAND | 无，无 --cn | JP | JP | JP 渲染参考 |

PNG 关系校验：候选 INI jp 渲染 ≠ INI cn 渲染（文本不同，预期差异）；候选 INI jp == base `--lang jp` == 候选纯日文（13/13 sha 相同）；候选 INI cn == base CN == 无 INI 启动器默认（13/13 sha 相同）。
直观对照：`deliver\evidence\startup_language_render_compare.png`（同一教会对白帧，3× 放大）——
左：旧 exe + INI jp + `--cn` 仍显示**中文**（bug）；中：候选 + INI jp + `--cn` 显示**日文**（修复）；
右：候选 + INI cn + `--cn` 显示**中文**（CN 路径不变）。

### 5.4 无回归：候选 vs 当前 D exe，16/16 PASS（`tools\run_noregress.ps1`）

全部 `--no-config` / 默认路径，要求候选与 5E730582 **逐字节一致**：

| 门禁 | 结果 |
|---|---|
| JP title（title_game_jp, 60 帧，7 PNG） | PNG 7/7 sha 相同；`[end] frames=2110 ...` 完全相同 |
| 速度窗 1x（state_battle1 + 按键，880 帧，89 PNG） | PNG 89/89 相同；`[end] frames=10067 ...` 相同 |
| 战绩 1x（pre_senreki + Select，120 帧，3 PNG） | PNG 3/3 相同；`[end] frames=5316 ...` 相同 |
| 设置面板「游戏」页 1x/4x × 默认/12x13 字模（4 张离屏） | 4/4 sha 相同 |
| `--panel-selftest` | 双方均 `PASS=172 FAIL=0` |
| SPU 音色（town1 300 帧 WAV） | sha 相同 `a95ffed6…29d7` |
| headless quickstate 双卡回环 | 双方 `FAILS=0`，两张卡前后 hash 不变 |

### 5.5 CN 验收 5 场景 × 4 档：27/27 PASS（`tools\qa_cn_merge.ps1`，独立重跑基座对比）

- 档位 1x / 4x(1024×960) / 8x(2048×1920) / 1x_soft；场景 prologue/church/menu/churchsave/battle；
- 候选 4 档各 97/97 PNG 与**现场重跑的 5E730582 基座** sha256 完全一致：**388/388 diff=0**；
- 与冻结 M2+M3 基线 manifest 亦 diff=0（1x 档复核）；
- 文本/字库计数 120 项 **diff=0**（uitranslate 18 条、cntext/cnfont/font1atlas 全同）；
- 每档 `RESULT: PASS (5/5 scenes passed)`，结束帧 10301/8321/8762/8100/10928 与基线相同，`cn_glyphs_used=1860`。

### 5.6 真窗口 F5/F9 + 双卡：2/2 PASS（`tools\run_f5f9_pair.ps1`）

基座与候选各：`exit=0`、`[state] saved=1`、`[state] loaded=2`、`[audio] state load -> output ring flushed=1`；
两张私有记忆卡运行前后 hash 不变；行为计数一致（1/2）。

---

## 6. 验收判据（可独立照做）

1) **复现（旧 exe）**：私有包 `save\dq4pc.ini` 写 `[general]\nversion=1\nlanguage=jp`，
   用启动器等价参数（`--window ... --cn ...`）启动一次并正常关窗：
   日志出现 `[lang] runtime language=CN`，退出后 INI `language=cn` → bug 复现。
2) **修复（候选）**：同上，日志应出现
   `[lang] startup language=JP source=ini (cli=- ini=jp assets=1) | runtime=jp ini=jp cli=0 user=0 persist=jp`，
   退出后 INI 仍 `language=jp`；再启动一次仍 `startup language=JP source=ini`。
3) **F8 双向**：候选 + INI jp + `--cn` → F8 → 日志 `[lang] mode JP -> CN (hotkey)`，
   关窗后 INI `language=cn`，重启 `startup language=CN source=ini`；反向（INI cn → F8 → JP）对称。
4) **启动器默认中文**：删除/不带 INI（或 INI 无 language=）+ `--cn` → `startup language=CN source=default`，
   退出写 `language=cn`；此后仍 CN。
5) **CLI 一次性**：INI jp + `--lang cn` → 本次 CN；关窗后 INI 仍 jp；重启不带 `--lang` → JP。
6) **无回归**：候选与 5E730582 同参数跑 CN 5×4（388 PNG）与 `--no-config` 门禁全部逐字节相同。

可执行脚本（本目录内）：
```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_win_matrix.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_headless_matrix.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_panel_chain.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_noregress.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_f5f9_pair.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\qa_cn_merge.ps1
```

---

## 7. 回退方法

**运行时回退（推荐，最小）**：把 `deliver\rollback\dq4pc_5E730582.exe` 改名为 `dq4pc.exe`
覆盖回去即可（sha256 `5E730582…2BE3`，166,008,934 B）；运行时数据文件本补丁完全未改，
无需回退其它文件。回退包 = 当前 D 盘部署 exe（已实测 CN PNG/JP/速度/战绩等与基线一致）。

**源码回退/重现**：
```
# 应用（要求基座 3 文件 sha 匹配，逐文件校验）
powershell -File deliver\patch\apply.ps1 -BaseRoot D:\dq4-kit\dq4-port\pcport\build\tmp\textfix-merge\merged
# 反向回退
powershell -File deliver\patch\apply.ps1 -BaseRoot ...\textfix-merge\merged -Revert
```
基座源码文件副本在 `deliver\rollback\src_base\`（与 textfix-merge 基座逐字节相同）。

---

## 8. 已知风险 / 行为变化 / 边界

1. **行为变化（即用户诉求）**：INI `language=` 现在真正生效且优先于启动器 `--cn`。
   旧版本正常使用启动器写出的 INI 是 `language=cn`（bug 回写），所以现有部署默认仍是中文；
   只有在用户曾把语言设为 jp（F8 后退出）或手改 INI 为 jp 时，启动器才启动日文。
   若想让某份 jp INI 回到中文：删掉 `language=` 行 / 改成 `cn`，或启动后 F8 一次再退出。
2. `--lang` 只覆盖本次运行、不持久化（按需求定为「显式 CLI 本次覆盖 vs 设置持久化」）；
   若本次又用 F8/面板切换，则以最后一次显式切换写回。
3. F9/`--load-state` 的存档语言只切换运行模式，不改写 INI 偏好（避免读旧档静默改设置）。
4. INI 在「无既有偏好 + 显式 --lang + 本次未切换」这一角落**不写 `language=` 行**（不污染下次启动）；
   其余情况均写。
5. 设置面板「语言」行若在 `--lang-lock`/CN 资源未加载时操作，只提示、不改运行期状态（旧版会改
   `Settings.Language` 但不生效）；面板「否=丢弃」的既有语义未改动。
6. 仅 exe 变化；`uitranslate.bin`/侧车/fontdb/DLL/记忆卡/镜像/存档格式均未改，wide 未动。
7. 本 agent 未改 `pcport\docs`；建议的 `docs\USAGE.md` 更新文本在
   `deliver\docs\USAGE_language_update.md`（落地后由文档线决定是否合入）。
8. 验收范围：本目录自测 + 独立重跑；最终合并门禁仍以 `p0-qa-merge` 的统一构建/门禁为准。

---

## 9. 写入纪律 & 交付清单

- 本任务全部写操作仅在本目录（`build\tmp\p0-lang-persist\`）。测试包/state/卡/INI/日志/截图均为
  本目录私有副本；live `D:\DQ4_PC_CN`、`pcport\src`、`pcport\docs`、`pcport\build`（除本目录）、
  镜像/BIOS/记忆卡均未写入；未启动 wide 实测（源码级证明未动）。
- 构建复用 `build\tmp\textfix-merge\nuget` 作为**只读** NuGet 缓存（未新增/改动包）。

交付（`build\tmp\p0-lang-persist\deliver\`）：

| 文件 | 说明 | sha256 |
|---|---|---|
| `dq4pc.exe` | 候选 exe（68897236…） | `68897236811fd59775e8ced4b1f73c3bbbecc3acac0d20ac031a0613b8ffadb1` |
| `src\{langtoggle,program,settings}.cs` | 3 个完整新源文件 | 见 §3 |
| `patch\p0-lang-persist.patch` | 统一 diff（3 文件） | `0b18f1948a2bb1d843dbd6d0f9d629b6cfa342da35a25bcd7702f70b7885afb1` |
| `patch\apply.ps1` | 应用/回退脚本（sha 校验） | `28e9680673af29bc045f5523f30d96791ec9301e740bc2541cdc307055c5c28a` |
| `rollback\dq4pc_5E730582.exe` | 运行时回退 exe | `5e7305820ac7dcadac13cf20268a9321236c6e34eaffc54fdfc9bbc4245c2be3` |
| `rollback\src_base\*.cs` | 基座 3 源文件（源码回退） | 见 §3 |
| `MANIFEST.json` | 机器可读清单 | 见文件 |
| `docs\USAGE_language_update.md` | 建议文档更新文本 | `7b04c859a96f3f235d324b6b5a7b3d9cae3e0e6e40968fa3fa40f4017e21ebcf` |
| `evidence\` | 汇总 JSON、退出后 INI、关键日志、面板截图、构建日志 | 见目录 |
| `SHA256SUMS.txt` | `deliver\` 下除自身外全部文件校验 | 见文件 |

---

## 10. 证据索引

| 路径 | 内容 |
|---|---|
| `deliver\evidence\win_matrix_summary.json` | 窗口 17 用例机器可读汇总（启动语言/INI/exit/log 行） |
| `deliver\evidence\headless_matrix_summary.json` | headless 12 解析用例 + 5 项 PNG 关系 |
| `deliver\evidence\panel_chain_summary.json` | 面板双向 + 重启 3 用例 |
| `deliver\evidence\noregress_summary.json` | 候选 vs 5E730582 无回归 16 项 |
| `deliver\evidence\f5f9_summary.json` | 真窗口 F5/F9 双卡 parity |
| `deliver\evidence\cn_summary.json` | CN 5×4：27 checks / 388 PNG / 文本计数 |
| `deliver\evidence\lang_log_digest.txt` | 各关键用例 `[lang]`/`[settings]`/`[end]` 日志摘录 |
| `deliver\evidence\ini_after\*.ini` | 退出后 INI 原文件（jp/cn/无 language 行实证） |
| `deliver\evidence\panel_language_row_after_toggle.png` | 面板「游戏」页「语言」行 = 中文 截图 |\n| `deliver\evidence\startup_language_render_compare.png` | 启动语言渲染对照：旧 exe(INI jp→中文/bug) \\| 候选(INI jp→日文/修复) \\| 候选(INI cn→中文) |
| `deliver\evidence\build_*.log` | 基座重建=5E730582、候选两次重建=68897236 |
| `work\win_*\`、`work\headless\*\`、`work\cn\` | 各用例完整 run.log / console.txt / 截图（原始证据） |
