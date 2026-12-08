# p0-keybind 组合键/修饰键改键 交付报告

- 执行：subagent `p0-keybind`（delegated by `lead`），2026-12-07 23:47 起（Asia/Shanghai）
- 工作目录 / **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\p0-keybind\`
  （未写 live `D:\DQ4_PC_CN`、未写 `pcport\src`/`pcport\build`（作业区外加）、未写其它 agent 目录；
  未改镜像/BIOS/记忆卡/存档；测试用 exe/state/card/INI/截图均为本目录私有副本）
- 基座：`build\tmp\textfix-merge\merged\src`（D exe `5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3`，166,008,934 B）
- 候选 exe：`deliver\dq4pc.exe` sha256 `2454826F9F31879F179E5C7263C8E125A683B37912D553B0055F799DAD9A4469`（166,049,894 B）
- 总判定：**PASS**（组合键/修饰键保存/重启/触发/冲突拒绝全部通过；panel172 仍 172/172；nameflow20/name8/回标题/CN 5×4 档门禁见 §5）

---

## 0. 结论一览

| # | 验收项 | 结果 | 证据 |
|---|---|---|---|
| 1 | 复现单键限制 / 组合键无法保存 / 冲突检测不完整 | **PASS**（基线复现） | §2、`docs\01_headless.out`、`docs\headless_summary.json` |
| 2 | 新格式保存/读取/旧配置兼容；面板提示/显示/冲突检查 | **PASS** | §3、`docs\01_headless.out`、`docs\03_panel_window.out` |
| 3 | 真实窗口：面板捕获 Ctrl+F5 + Shift+A → 保存 → 重启读回 | **PASS** | `docs\03_panel_window.out`、`docs\evidence\panel_*.png` |
| 4 | 真实窗口：组合键触发 pad + 不误触 F5/F9 热键；F10/F2/F5/F9/F8 不破坏 | **PASS** | `docs\04_trigger_window.out`、`docs\trigger_summary.json` |
| 5 | 回归门禁：panel172 / nameflow20 / name8 25 / 回标题 62 / CN5×4 档 | **PASS**（panel 172/172；nameflow 20/0；name8 25/0；title 62/0；CN 27/27 检查 + 388/388 PNG diff=0，见 §5.5） | `docs\panel_selftest.out`、`docs\nameflow20.out`、`docs\name8_25.out`、`docs\gate_title62.out`、`docs\cn_gate_console.out`、`docs\05_gates_summary.json` |
| 6 | 回退可用、写入纪律 | **PASS** | §7、`rollback\dq4pc.exe` = 基座 exe |

统计：`--keybind-selftest` **72/72 PASS**；`--panel-selftest` **PASS=172 FAIL=0**（数量与基线一致）；
headless 格式/持久化/冲突 **11/11 PASS**；真实窗口面板测试 **24/24 PASS**；
真实窗口组合键/热键测试 **17/17 PASS**；nameflow20 **20/0**、name8 **25/0**、回标题 **62/0**、
CN 5 场景×4 档 **27/27 PASS（388/388 PNG diff=0）**。

---

## 1. 改动文件清单（相对基座源码）

| 文件 | 基线 sha256 | 候选 sha256 | 行数 | unified diff |
|---|---|---|---|---|
| `src\settings.cs` | `97df9f5c929711bf14defb5bc2c3ae4e5950a7a589a7e418ebcb69c3489ab2cb` | `edd4277372fd44434695039ab2a0f98118c5d037c65eb979479c31560790ab04` | 4380 → 4816 | +534 / -72 |
| `src\win.cs` | `c6d457dffbfd264dbb7593927904fd062c32bf81943a7a85300c32d97c73df64` | `5551ac95e472c6753809cc6e8f68cbc5f27317b8e1c3a9a5b6954e1d9d7a3070` | 5010 → 5103 | +116 / -8 |
| `src\program.cs` | `e0383308ffbf29605a3905545cb32b0c9b29bbc443af5f425c2df0592e8a26a9` | `2b81e84378ddc2e6b27bb2e23cfd3e81ba96ac479ace355637d2c479e074f3e6` | 2220 → 2227 | +7 / -0 |

- 完整新文件：`deliver\src\{settings.cs,win.cs,program.cs}`
- 可复现补丁：`deliver\patch\{settings.cs,win.cs,program.cs}.patch` + `apply.ps1` / `apply.py`
- 未改动：`pad.cs`（手柄/XInput）、`nameinput*.cs`（取名键盘）、`gpu*.cs`、`ws.cs`、`interp.cs`、
  `cntext.cs`、`font*`、`displayfx.cs` 等（见 `deliver\SHA256SUMS.txt` 与基线逐字节对比可复核）。
- 运行时数据/DLL **零改动**：`deliver\MANIFEST.json` 的 `data_files`/`dll_files` 为空；
  部署只需替换 `dq4pc.exe`。

---

## 2. 基线问题复现（D exe 5E730582）

证据：`work\headless\base_legacy_chord.txt`（基线 exe 实跑输出）、源码检查。

1. **组合键/修饰键无法保存**：`[control] l1=Ctrl+F5` 在基线 exe 里读入后被丢弃
   （输出 `l1=` 为空）；解析器只接受 `Keys` 枚举裸键名。
2. **面板改键只写单键**：`SettingsPanel.HandleCaptureKey` 收到第一个按键就调用
   `SetBinding` 把该 pad 的绑定列表整体替换成单个 `Keys`；捕获时先按 Ctrl 会把
   Ctrl 键本身当成绑定键并结束捕获（`IsReservedKey` 不区分修饰键），因此 Ctrl+F5 / Shift+A
   这类组合永远无法录入。
3. **冲突检测不完整**：`FindKeyOwner(Keys)` 只比较裸键；没有"修饰键集合"概念，
   无法检测 Ctrl+F5 与 Ctrl+F5 的跨动作冲突，也不会识别内置组合热键
   （Ctrl+F8 显示循环、Alt+Enter 全屏等）；`IsReservedKey` 对带修饰的 F1..F12 无规则。

基线对照（本次实测）：
- `--config` 读 `cross=Z,Ctrl+F5` → 基线输出 `cross=Z`、`l1=`（组合 token 丢失）；
- 候选读同一文件 → 输出 `cross=Z,Ctrl+F5`、`l1=Shift+A,Alt+Z`，且 `up=Up,W` 旧多键原样保留。

---

## 3. 设计与实现

### 3.1 数据模型（settings.cs）

```csharp
public struct KeyChord { public Keys Key; public Keys Mods; }   // Mods = None | Control|Shift|Alt
public static List<KeyChord>[] Bindings = new List<KeyChord>[16];   // 每个手柄键位可绑定多个 chord
```

- 裸键 = `Mods == None` 的 chord。默认绑定仍是基线的全部裸键（Up/W、Z/J、LShiftKey/D1/NumPad1…），
  默认 INI `[control]` 段与基线**逐字节相同**（实测 1016 chars，见 `headless_summary.json`
  `default_ini_identical_to_baseline=PASS`）——不改变任何现有默认行为。
- 保留旧 API：`SetBinding(int,Keys,out int)`、`KeyToPad(Keys)`、`FindKeyOwner(Keys)` 继续存在
  （裸键语义），面板 172 项自测的检查逻辑与数量不变。
- 新增 API：`SetBindingChord`、`FindChordOwner`、`ChordToPad(key,mods)`、`IsReservedChord`、
  `TryParseChordToken`、`KeyChord.Format()/FormatCompact()`、`NormalizeMods` 等。

### 3.2 INI 兼容格式

```ini
[control]
up=Up,W                 ; 旧格式：裸键多键，照旧可读（保持原样）
cross=Z,Ctrl+F5         ; 新格式：裸键 + 组合键混合
l2=LShiftKey,D1,NumPad1 ; 旧默认格式，写出时保持 Keys 枚举原名（旧 exe/工具可回读）
square=Shift+A,Alt+Z
```

- token 语法：`[Ctrl+][Shift+][Alt+]<Keys枚举名>`，大小写不敏感，`Ctrl + F5` 这种 `+` 两侧空格也接受；
  多个绑定用 `,` / `;` / 空格分隔（沿用旧分隔符）。
- **写盘用 Keys 枚举原名**（`LShiftKey`/`NumPad1`），保证 round-trip 与旧工具兼容；
  **面板显示用紧凑名**（`LShift`/`Num1`），避免 8×14 点阵列宽溢出。
- 旧配置兼容：所有裸键 token 解析为 `Mods=None`；旧 INI 无 `[control]` 时行为=默认值；
  未知/非法 token 记录 `[settings]` 警告后忽略，不影响其它绑定。
- 手工把新 INI 交给旧 exe：该 pad 的组合 token 会被旧 exe 忽略（退化为该动作未绑定），
  这是旧版本固有限制；回退时同时用 `rollback\` 的旧 exe + 备份 INI 即可完全恢复。

### 3.3 触发（win.cs）

- `OnKeyDown`：先判断（仅当按住 Ctrl/Shift/Alt 时）`Settings.ChordToPad(e.KeyCode, mods)`；
  命中则消费该键并下发对应 pad，**先于 F1..F12 等 UI 热键判断**，因此 `Ctrl+F5` 不会同时触发
  快速存档；未命中组合键时完全走原路径（裸键/热键/手柄逻辑零变化）。
- `OnKeyUp`：按"主键→捕获时命中的 pad"记录（`chordPadHeld[256]`）精确释放；
  即使修饰键先松开也能正确抬键，并吞掉同一次按键避免漏成 F5/F9/F3 热键。
- 组合键匹配要求修饰键集合**精确相等**（`Ctrl+F5` 不会被 `Ctrl+Shift+F5` 命中，反之亦然），
  行为可预测；裸 F5 仍是热键、裸 Z 仍是 Cross。
- 边界保护：同一物理键先以裸键按住、途中按下修饰键使 OS 自动重复变成组合键时
  （例：按住 A=左，再按 Shift 且绑定 Shift+A），先释放裸键引用再交给组合键，
  避免按键引用计数残留导致角色持续移动/按键卡死。
- 面板/退出确认/取名覆盖层/窗口失焦等截获键盘的路径：进入时释放仍按住的组合键
  （`ReleaseHeldChords`），避免 pad 卡住；取名覆盖层分支在组合键逻辑之前，取名键盘完全不受影响。
- 手柄（XInput/P3）代码路径未改一行；`pad.cs` 与基线逐字节相同。

### 3.4 设置面板（settings.cs SettingsPanel）

- 捕获提示更新为：`请按下新按键 (Ctrl/Shift/Alt+键, ESC 取消)`（只使用内嵌 8×14 面板字库
  已有的汉字，逐字校验过，无缺字）。
- 捕获时**修饰键单独按下不结束捕获**，显示 `已按 Ctrl, 请按主键`；再按主键即录入
  `Ctrl+F5`；Shift+A 同理。
- 值列显示组合键（紧凑名，最多 2 个绑定 + `..`），如 `Ctrl+F5`、`Z/Ctrl+F5`。
- 冲突检查：同 `(修饰键集合, 主键)` 在其它 pad 已占用 → 提示
  `冲突 Ctrl+F5 已用于 ○` 并保持捕获模式（可换键或 ESC 取消）；
  保留键/内置组合热键 → `功能键保留`。
- 保留键规则：裸键沿用基线（ESC、F1..F12、Win、PrintScreen/Pause/Scroll）；
  带修饰键时允许 F1..F12（如 Ctrl+F5），但 ESC/Win/Apps/系统键仍拒绝，
  且避开内置组合 `Ctrl+F8`（显示循环）、`Alt+Enter`（全屏）、`Alt+F4`、`Alt+Space`。
- 面板改键仍是"该动作整体替换为捕获到的单个绑定"（与基线一致，`--panel-selftest` 172 项不变）；
  多绑定仍可由 INI 手工配置（如 `cross=Z,Ctrl+F5`，实测两者都能触发）。

### 3.5 测试入口（program.cs / win.cs）

- 新增 `--keybind-selftest`：72 项组合键/INI/冲突/面板捕获自测，独立计数，
  **不改变 `--panel-selftest` 的 172 项**（requirement：panel172 保持）。
- `--panel-script` 测试驱动扩展：`key` 行支持 `Ctrl+F5`，并在日志中输出
  `val=<当前行值>`、`msg=<提示>`，用于真窗口自动化验收（正常游玩零影响）。

---

## 4. 构建

```powershell
# 便携 .NET 8.0.428（与 textfix-merge 完全一致的 publish flags）
build\tmp\textfix-records\dotnet\dotnet.exe publish work\Dq4Pc.Keybind.csproj `
  -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true `
  -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=false `
  -p:PublishReadyToRun=true -o work\out
# 产物 work\out\dq4pc_merged.exe -> deliver\dq4pc.exe
```

- 工程文件：`Dq4Pc.Keybind.csproj`（与 `textfix-merge\merged\Dq4Pc.TextfixMerge.csproj` 相同，
  仅 AssemblyName 保持 `dq4pc_merged`；源码=基座 merged/src + 本补丁 3 文件）。
- 构建脚本：`tools\build.ps1`（全部中间文件写在本目录）。
- **补丁完整性/确定性复现**：把基座 `merged\src` 复制到 `work\rebuild\src`，用
  `deliver\patch\apply.py --verify-base` 应用交付的 3 个文件（先按基座 sha 校验），
  再用同一 publish flags 独立重编译 → 产出 exe sha256 与 `deliver\dq4pc.exe`
  **完全相同**（`2454826F…A4469`，166,049,894 B）。因此 patch+基座可无损重建候选。

---

## 5. 验证（全部在本目录私有包/私有 state/card 上执行）

测试包：`pkg\cand`（候选 exe + 候选数据/运行库）、`pkg\base`（同树、exe=基座 5E730582），
运行库/DLL/nameinput/card 从 live 只读复制；状态与记忆卡为本目录私有副本。
5 个运行时文件哈希见 `docs\00_setup_hashes.txt`（全部 OK）。

### 5.1 自测

| 命令 | 结果 |
|---|---|
| `pkg\cand\dq4pc.exe --no-config --keybind-selftest` | **PASS=72 FAIL=0**（`docs\keybind_selftest.out`） |
| `pkg\cand\dq4pc.exe --no-config --panel-selftest` | **PASS=172 FAIL=0**（`docs\panel_selftest.out`，数量与基线一致） |

`--keybind-selftest` 覆盖：默认绑定零漂移；裸键/组合键 token 解析（Ctrl+F5/Shift+A/Ctrl+Shift+A/
`Ctrl + F5`/大小写）；非法 token 拒绝；保留键与内置组合热键规则；跨 pad 冲突（组合键精确判重、
裸键与组合键互不误判）；`ChordToPad` 精确修饰匹配；旧 INI 多裸键读取；新 INI 保存→回读（重启）；
跨 pad 冲突先到先得；面板修饰键捕获/冲突提示/保存弹窗写盘；面板显示与混合绑定。

### 5.2 headless 格式/持久化/冲突（`docs\01_headless.out`，11/11 PASS）

- 默认 INI 与基线**逐字节相同**（1016 chars）；
- 基线 exe 复现：`cross=Z,Ctrl+F5` → 只留 `cross=Z`、`l1=`（组合丢失）；
- 候选：`cross=Z,Ctrl+F5`、`l1=Shift+A,Alt+Z`、`up=Up,W` 全部正确回读/写出；
- 保留键 drop（裸 F5）、内置组合 drop（Ctrl+F8/Alt+Enter）、跨 pad 冲突先到先得、
  Ctrl+Esc drop、无 `[control]` 旧配置默认值 —— 全部符合预期。

### 5.3 真窗口面板测试（`docs\03_panel_window.out`，24/24 PASS；私有包 + `--panel-script`）

| 运行 | 验证 | 结果 |
|---|---|---|
| A | 捕获 Cross=Ctrl+F5（先按 Ctrl 只提示）→ Triangle=Shift+A → 「保存更改？是」→ INI 写出 | PASS；`cross=Ctrl+F5`、`triangle=Shift+A`，其它默认保留；截图 `docs\evidence\panel_capture_ctrlf5_shifta.png` |
| B | 用 A 的 INI 重启：操作页显示 `Ctrl+F5` / `Shift+A` | PASS；截图 `docs\evidence\panel_restart_loaded_chords.png` |
| C | Circle 已绑 Ctrl+F5 时捕获 Cross=Ctrl+F5：冲突提示、保持捕获、INI 不变 | PASS；截图 `docs\evidence\panel_conflict_rejected.png` |
| D | 捕获中按裸 F5：`功能键保留`；ESC 取消后 INI 不变 | PASS |

### 5.4 真窗口组合键触发 + 热键回归（`docs\04_trigger_window.out`，17/17 PASS）

两个隔离 run（同一 `cross=Ctrl+F5` INI，state_town1 起）：

- **Run1（只按 Ctrl+F5，不按任何其它键）**：日志出现
  `[input] chord Ctrl+F5 -> pad 14 DOWN`、`[input] pad 14 DOWN/up`；
  **slot 快速存档=0、快速读档=0** → 组合键命中且没有泄漏到 F5/F9 PC 热键。
- **Run2（F5 / F9 / F8 / Ctrl+F8 / F2 / F10+ESC）**：快速存档/读档、
  F8 日中切换、Ctrl+F8 显示循环、F2 截图（PNG 落盘）、F10 打开面板、ESC 关闭面板
  全部生效；关窗后 INI 仍写回 `cross=Ctrl+F5`。
- 取名键盘：组合键逻辑在取名覆盖层分支之后，且 `nameflow20` 全绿（§5.5）。
- 手柄：`pad.cs`/XInput 路径零改动；面板手柄导航由 panel172 自测与 CN 场景回归覆盖。

### 5.5 回归门禁（`docs\05_gates_summary.json` + 各日志）

| 门禁 | 结果 |
|---|---|
| nameflow20（取名流程 7 例矩阵） | **20/20 PASS**（`docs\nameflow20.out`） |
| name8_25（主角 4 字 + mode-8 8 槽/16B/7 字拒绝） | **25/25 PASS**（`docs\name8_25.out`） |
| return-to-title / ESC 回标题 / 双卡 62 项 | **62/62 PASS**（`docs\gate_title62.out`） |
| CN 5 场景 × 4 档（1x/4x/8x/1x_soft，候选 vs 现场基线逐 PNG） | **27/27 检查 PASS，388/388 PNG diff=0**；`cn_glyphs_used=1860`×4；文本计数 120 项 diff=0；1x 与冻结基线 manifest 也 diff=0（`docs\cn_gate_console.out`） |
| panel 自检 172 | **PASS=172 FAIL=0**（§5.1） |

---

## 6. 验收标准（可直接执行）

> 在 `p0-keybind\pkg\cand` 下执行以下命令（`deliver\` 里也有候选 exe；数据/DLL 需自备同版本运行库）：

```powershell
# 1) 组合键/修饰键自测（72 项）
.\dq4pc.exe --no-config --keybind-selftest          # 期望末行: [keybind-selftest] PASS=72 FAIL=0，exit 0
# 2) 面板 172 项回归（数量必须仍是 172）
.\dq4pc.exe --no-config --panel-selftest            # 期望末行: [panel-selftest] PASS=172 FAIL=0，exit 0
# 3) INI 持久化：写一个组合键 INI 后 --settings-info 回显
.\dq4pc.exe --config <含 cross=Ctrl+F5 的ini> --settings-info   # 输出 [control] 段应有 cross=Ctrl+F5
# 4) 真窗口验收：组合键触发 + 热键隔离（脚本在 tools\04_trigger_window_test.ps1）
powershell -NoProfile -ExecutionPolicy Bypass -File tools\04_trigger_window_test.ps1   # 期望 TRIGGER_DONE fails=0
# 5) 真窗口面板捕获/保存/重启/冲突（脚本在 tools\03_panel_window_tests.ps1）
powershell -NoProfile -ExecutionPolicy Bypass -File tools\03_panel_window_tests.ps1    # 期望 PANEL_WINDOW_DONE fails=0
```

截图判据：`docs\evidence\panel_capture_ctrlf5_shifta.png` 操作页可见 `Ctrl+F5`（×）与
`Shift+A`（△）且底部提示 `已设置 Shift+A`；`panel_restart_loaded_chords.png` 为重启后同一配置
从 INI 读回；`panel_conflict_rejected.png` 底部消息含 `冲突 Ctrl+F5 已用于 ×`。

---

## 7. 回退

- 回退资产：`deliver\rollback\dq4pc.exe` = 基座 exe 5E730582（**实测 sha256 相同**；零数据/DLL 差异，
  运行时数据文件与本次候选完全相同，可直接覆盖回退）。
- 回退步骤：用 `deliver\rollback\dq4pc.exe` 覆盖目标安装目录的 `dq4pc.exe` 即可
  （若曾把 `save\dq4pc.ini` 备份，一并恢复；旧 exe 会自动忽略新格式组合 token，不会崩溃）。
- 本次交付**不含**任何 live/D 目录写入；部署动作由 lead/部署线执行。

---

## 8. 已知限制与风险

1. **修饰键同时被绑为游戏键**：默认 `L2=LShiftKey`/`R2=RShiftKey`。用 Shift 作为组合键修饰
   时（如 Shift+A），按下 Shift 本身仍会触发 L2（手柄动作），这是键盘语义固有叠加；
   组合键动作与 L2 都会触发。文档已注明；若需完全避免，可在面板把 L2/R2 改绑为其它键。
2. 组合键修饰集合要求**精确匹配**：绑定 `Ctrl+F5` 时 `Ctrl+Shift+F5` 不会触发（可预期，避免歧义）；
   如需两套，可同时绑定（INI 手工加 token）。
3. 面板改键仍是一次替换该动作的全部绑定（与基线一致）；INI 手工多绑定不受影响。
4. 新 INI 交给旧 exe 时，该 pad 的组合 token 被忽略（旧版本限制）；回退请同时恢复旧 exe 与 INI 备份。
5. 内置组合 `Ctrl+F8`/`Alt+Enter`/`Alt+F4`/`Alt+Space` 保留，不能绑定为游戏组合键。
6. 由键盘触发的组合键不会影响手柄；组合键目前不支持鼠标键。
7. 共享测试环境下真窗口热键注入可能受其它 agent 窗口抢占前台影响；本次验收脚本已做
   `SetForegroundWindow` 重试与隔离 run，结果见 §5.4（重跑脚本可能偶发焦点竞争，以 log 中
   `[input] chord`/`[panel]`/`[state]` 行为准）。
