# nameflow-keys · 取名界面按键 / 默认名面板 / 输入设备提示 / 手柄渐进取消

- 角色：`nameflow-keys`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`build\tmp\nameflow-keys\`。未改 live `pcport\src`、`pcport\build\dq4pc.exe`、
  `D:\DQ4_PC_CN`、镜像/用户存档、其它 agent 目录（nameflow-title / nameflow-v2-qa 目录均未触碰）。
- 基线：DQ4 PC 最新源码 `build\tmp\final-ui-merge\src`（exe `709EF3AE…`），本候选 =
  基线 59 文件树中**只有 `nameinput.cs` 一个文件改动**（recursive sha 审计：differ = nameinput.cs，其余 58 文件逐字节相同）。
- 数据/译文/字库/侧车：**0 改动**（`data/`、fontdb、cntext、uitranslate 均未动）。
- 日期：2026-12-07 16:4x–17:2x（Asia/Shanghai）

## 0. 一句话结论（先看这里）

在 FINAL-UI（709EF3AE）基座上完成取名交互 v2，候选 exe：

```
deliver\dq4pc_namekeys.exe
sha256 25CD00682DC1785FC85381174E0148365F23C31A11B91EAAC5F1A6E14A7DD74C
165,947,508 B  (SC / R2R .NET8)
```

7 项用户需求全部实现；门禁全绿：离屏自检 **177/0**、nameflow **20/20**、name8 **25/25**、
新交互 v2 门禁 **67/67**、CN 5/5 × 1x/1x_soft/4x/8x、F5/F9+双卡 `FAILS=0`/双卡 sha 不变。
回标题底层按分工留给 nameflow-title（本候选只保留**同名参数方法 seam** `NameInputNative.RequestReturnToTitle()`，
被调用时 log 请求、不写卡/不存档/不建书、overlay 保持打开）。

## 1. 需求 → 实现（逐条）

| # | 用户要求 | 实现（`src\nameinput.cs`） | 证据 |
|---|---|---|---|
| 1 | 键盘 **Tab = 切换语言**（CN/EN/JP），不再选官方名 | `HandleKey`: `Keys.Tab -> SwitchLanguage(1)`；删除 `KZoneOfficial` 官方名行焦点/`DrawList`/`FillOfficial`/左上官方名快捷行；F7 保留为同义备用 | 自检 13（Tab 三语循环 9 次回 CN、不打开官方/默认列表）；Tab 在城镇模式也切语言（自检 37） |
| 2 | **Enter / 手柄 Start：空输入 → 默认名面板；有输入 → 正常提交，不覆盖手动名** | 统一 `Accept()`（键盘 Enter / 手柄 Start / 手柄屏幕 OK 键共用）：CN 有拼音先选字（两步不变）；JP 先冲罗马字；空名(主角) → `OpenDefaultPanel()`；有字 → `ValidateName()` 原提交链。默认名面板不写名字缓冲；手动名路径 `defaultFollow=false`，性别窗后不重写 | 自检 09/10/17/32；v2 门禁 DF_*（4 例：键盘/手柄 × 男/女）；nameflow 20/20 typed 名零回归 |
| 3 | 默认名面板：列出索罗/索菲亚/官方候选；选择后写名字槽 → 原生性别窗 → 最终按性别校正 | 新面板 `DefaultOpen/DefaultSel/DefaultSubmit/DefaultChoice` + `DrawDefaultPanel()`（ModalWindow 皮肤、8x14 像素字、居中、选择带；无装饰图标）；选择 → `RequestSubmitDefault()` 写所选官方名作占位（`defaultFollow=true`）→ 原生性别窗 → `EnforceDefaultName()` 按最终性别写回英雄记录（男索罗/女索菲亚） | v2 门禁：picked/placeholder write/提交标记/最终 hero 字节+性别字节（4 例含“选索罗但选女→最终索菲亚”“手柄选索菲亚但选男→最终索罗”）；截图 evidence\ui\09/10/17 + game\DF_* |
| 4 | 键盘 **Esc 直接回标题**（回调 `NameInputNative.RequestReturnToTitle`；title 线接线；本线可留 callback null） | `HandleKey`：子面板（默认名/帮助/错误框）先关；否则 `WantReturnTitle=true`（直接、不逐字删/不清拼音）→ `SyncUi` → `RequestTitle()` → **参数方法 seam** `public static void RequestReturnToTitle()`（本候选 log-only no-op）。**注意**：与 title 线约定为“只替换此方法 body” | v2 门禁 ESC_kb_*（请求日志、titleReq=1、overlay 保持、writes=0、hero 记录等于无覆盖层对照、卡 sha 不变）；旧 `DQ4_NAMEINT_ESC_NATIVE=1` A/B 仍回原生假名（AB_* 3 项） |
| 5 | 手柄取消：逐级状态机（子面板→清拼音→删最后一字→空名再按回标题），与原版逐字后退一致 | `DoCancel()`：DefaultOpen/Help/Error → 关闭；`PinyinBuf/罗马字` → 清缓冲；`NameChars` → 删最后 1 字；空 → `WantReturnTitle`（→ title seam）。手柄 ×/B 走此路径；键盘 Esc 不走渐进（按需求 4 直接回标题） | 自检 18（阶梯 3 步断言 + 子面板优先）；v2 门禁 CANCEL_pad_ladder（游戏内真实 pad 路径：suo→清、张→删、空→titleRequests≥1、writes=0）；截图 evidence\ui\18_pad_cancel_empty |
| 6 | 输入设备自动提示：最后一次有效键盘/手柄输入切换提示与手柄样式，200–300ms 防抖，不打断输入 | `NoteDevice()` + `TickDeviceSwitch()`（250ms，`InputSwitchDebounceMs`）：最后一次有效输入决定 键盘/手柄布局+提示行；切换时**保留**名字/拼音/罗马字/候选选中/页码（`ApplyMode` 保状态），切到手柄时重检 HID 手柄样式；防抖窗口内反向输入不翻转但输入照常生效。`DeviceClock/AdvanceClock(ms)` 为确定性测试时钟 | 自检 20（键盘→手柄立即切、250ms 内键盘输入不翻转且 pinyin “ab” 不丢、AdvanceClock(260) 后切回；提示行/PadStyle 断言）；自检 14/18 设备切换不丢输入；截图 evidence\ui\20_device_hint_switch |
| 7 | 不改译文/字库；保留 4/8 字、CN/EN/JP、性别、ESC 安全 | 只改 `nameinput.cs`；4 字英雄/8 字城镇长度、`MaxNameChars`、拼音/候选、官方名数据、CN/EN/JP 输入法、性别窗/记忆卡链、提交握手全部沿用；ESC/取消只置请求，不写缓冲 | name8 25/25；nameflow 20/20；CN 5/5×4 档；F5/F9 双卡；本候选 ESC 无 write/save/book |

## 2. 实现要点（代码层）

1. **默认名面板**（`NameInputUi`）
   - 状态：`DefaultOpen/DefaultSel/DefaultSubmit/DefaultChoice`；`OpenDefaultPanel/CloseDefaultPanel/MoveDefaultSel/ChooseDefault/DefaultCount`。
   - 绘制：`Render()` 在帮助/错误框之后叠加 `DrawDefaultPanel()`；`ModalWindow`（现有原生窗口皮肤 + 去鬼影内衬）+ `DlgBegin/DlgTitle/DlgSeparator/DlgHint` 现有弹窗度量；居中 200px 宽；键盘提示 `↑↓ 选择  Enter 确定  Esc 返回`，手柄用现有 PAD 图标（DPad/Confirm/Cancel）——**没有新增装饰性图标**。
   - 打开条件：`Accept()` 里 `CurrentName.Length==0 && !TownName`；城镇模式不打开（继续报“需要正好 8 字”）。
   - 选择路径：`ChooseDefault()` → `Confirmed + DefaultSubmit + DefaultChoice` → `NameInputNative.SyncUi()` → `RequestSubmitDefault(name)` → `SubmitCore(name, followGender:true, panelChoice:name)`；`SubmitTick` 写所选名作占位；`GenderTick` 照旧 `EnforceDefaultName()` 以最终性别官方名写回名字槽+英雄记录（`defaultPrefilled` 防误判逻辑不变）。
   - 官方候选列表来自 `data\nameinput\official_names.json`（索罗 官方·男 / 索菲亚 官方·女），未改数据。
2. **Tab / 官方名入口清理**
   - 删除 `KZoneOfficial`、`DrawList()`、`OfficialNameNow()`、`FillOfficial()`、手柄 Square 官方名填充、空输入官方名候选（`Rebuild`：空输入 Cands 为空）。
   - Tab 与 F7 都切语言；`SwitchLanguage` 原有清拼音/重置行为保留。
   - 空输入候选区改为功能性提示：键盘 `Enter 打开默认名 / 输入拼音`，手柄 `空名：按 Start 选默认名 / 输入拼音`（不是新图标，仅文字）。
3. **设备提示防抖**
   - `LastInputDevice`、`LastDeviceChangeMs`、`PendingDevice`、`NowMs`（`DeviceClock>0` 时用测试时钟，否则 `Environment.TickCount`）。
   - 规则：本设备为最后有效输入且当前布局不一致 → 若距上次切换 ≥250ms 立即切；否则挂起，由 `UiTick/GameFrame` 的 `TickDeviceSwitch()` 在窗口到期后切；切换只改呈现（`ApplyMode` 保留输入状态），切到手柄时 `DetectPadStyle()` 刷新样式/徽标。
   - `AutoTick` 与 `UiTick` 都调用 tick（窗口模式游戏线程暂停时由 UI Timer 驱动；headless 由 GameFrame 驱动）。
4. **回标题 seam（与 nameflow-title 的接口）**
   ```csharp
   // NameInputNative
   public static void RequestReturnToTitle()   // ← title 线只替换这个方法 body
   {
       TitleRequestCount++;
       LogPhase("title", "RequestReturnToTitle seam called (...); title flow not wired in this candidate -> no-op, overlay stays open; writes=" + WriteCount);
   }
   ```
   调用点：`SyncUi()` 中 `ui.WantReturnTitle`（键盘 Esc / 手柄空名取消）；判定顺序（子面板关→清拼音→删字→空名回标题）在 `HandleKey/HandlePad/DoCancel`。
5. **测试/调试钩子**（全部 test-only，正常玩家零影响；env 未设置时无行为）
   - `DQ4_NAMEINT_AUTO_DEFAULT=1|pad` + `DQ4_NAMEINT_AUTO_DEFAULT_SEL=<0|1>`：UI 路径开默认名面板并选择后交回正常性别/存档链。
   - `DQ4_NAMEINT_AUTO_ESC_TITLE=1|pad`：按一次 Esc/空名取消后停止（断言回标题请求、无写卡/存档）。
   - `DQ4_NAMEINT_AUTO_CANCEL=pad`：手柄 cancel 阶梯（拼音→字→空→标题）。
   - `DQ4_NAMEINT_PAD_SEQ="<ms>:<padId>;..."`：**无物理手柄**时按覆盖层打开后绝对毫秒回放 pad 按下沿（走 `NameInputNative.HandlePad` 同一路径），窗口/headless 均可用；padId 13=确认、14=取消、3=Start、0=Select、4/6=上/下……
   - 日志前缀：`[nameint] title:`、`[nameint] autotest: default-name panel ...`、`[nameint] autotest: title-request ...`、`[nameint] autotest: cancel-ladder ...`、`[nameint] padseq: ...`、`[nameint] submit: ...(default-name panel choice...)`。
   - `NameInputUi.DeviceClock/AdvanceClock`：确定性防抖时钟（离屏自检用）。

## 3. 验证（全部在本目录内完成，exe = deliver\dq4pc_namekeys.exe `25CD0068…`）

| 门禁 | 结果 | 证据 |
|---|---|---|
| 离屏自检 `--name-input-shot`（36 状态 ×1x/4x） | **PASS=177 FAIL=0**（基线 136 → 177） | `logs\selftest_final.log`、`work\selftest_final\`、`evidence\ui\` |
| 新交互 v2 门禁 `tools\nameflow_v2.py` | **PASS=67 FAIL=0**：默认名面板 4 例端到端（键盘/手柄 × 男/女，含跨性别校正）、键盘 Esc 回标题请求（无写/无卡/英雄记录=无覆盖层对照）、手柄 cancel 阶梯、ESC_NATIVE A/B、PAD_SEQ 注入流程 | `logs\nameflow_v2_final.log`、`work\nameflow_v2\` |
| 原 nameflow 回归 `tools\nameflow_base.py` | **PASS=20 FAIL=0**（typed EN/JP、空名男/女、预填男/女、mode8 fail-safe 全与 FINAL-UI 基线期望一致） | `logs\nameflow_base_final.log`、`work\nameflow\` |
| name8 回归 `tools\nameflow8.py` | **PASS=25 FAIL=0**（FINAL24 base vs 候选：typed/empty/prefill hero 字节+性别+fallback/write 计数一致；城镇 8 槽 16B、7 字拒绝） | `logs\nameflow8_final.log`、`work\nameflow8\` |
| CN 5/5 × 4 档（1x / 1x_soft / 4x / 8x） | 全 PASS（每档 5/5 scenes；CN glyph lookups 1860） | `logs\gate_cn_tiers_final.log`、`work\cn\` |
| F5/F9 快速存档 + 双卡 | GL exit=0、DS exit=0xC0000005（FINAL21–24 基线既有）、`FAILS=0`、双卡 sha256 不变 | `logs\gate_qsave.log`、`work\qs_gl`、`work\qs_ds` |
| --panel-selftest（设置面板零回归） | **PASS=172 FAIL=0** | `logs\panel_selftest.log` |
| **合并模拟集成验证（与 nameflow-title 合并树）** | **PASS=10 FAIL=0**：合并 exe `AD640AC3…` 上 键盘/手柄默认名面板端到端（英雄记录按性别校正）、typed 名提交不变、手柄 cancel 阶梯→真实回标题（`[nametitle] done alive=1 title=1`）、无 write/submit、私有卡不变；键盘 Esc→回标题同链路（`work\merge_check\stdout.txt`） | `logs\merge_check.log`、`logs\merge_check_esc_stdout.txt` |
| 1x/4x 像素证据 | 默认名面板/键盘/手柄/取消阶梯/设备提示/帮助/语言标签 1x+4x PNG（离屏 SavePng 最近邻），另含游戏内 autotest 合成截图 | `evidence\ui\`、`evidence\game\` |

回归说明：
- `nameinput.cs` 之外 58 个源文件与 FINAL-UI 逐字节相同（递归 sha 审计）；exe 只差此文件。
- `esc_check.py`（旧 bug3 语义：CN ESC 忽略）**口径已被需求 4 取代**：本候选默认 Esc=回标题请求；
  旧行为仍可用 `DQ4_NAMEINT_ESC_NATIVE=1` A/B 复现（v2 门禁 AB_* 3 项）。
- DS 渲染器 quickstate 退出码 `0xC0000005` 为 FINAL21–24 基线既有（见 FINAL-UI REPORT §5），本候选未改。

## 4. 交付物（本目录）

| 路径 | 说明 |
|---|---|
| `deliver\dq4pc_namekeys.exe` | **候选 exe**（SC/R2R single-file），`25CD0068…`，165,947,508 B |
| `deliver\nameinput.cs` | 完整改动后源码（`ABA18D08…`，CRLF，与 `src\nameinput.cs` 相同） |
| `deliver\nameinput_vs_finalui.patch` | LF 统一 diff（a/nameinput.cs → b/nameinput.cs，51 hunk，+840/−210 行）；已用 `tools\apply_patch.py` 在 LF 归一化基座上回放 **51/51 OK**、内容一致 |
| `deliver\nameinput_vs_finalui_crlf.patch` | 保留 CRLF 的同一 patch（供 `git apply`/GNU patch 直接打在 CRLF 树上；本机无 git/patch 未实测，仅备选） |
| `bin\pkg\` | 可直接运行的完整包（FINAL-UI 包骨架 + 本候选 exe；data/fontdb/cntext/save/启动器齐全） |
| `bin\sc\dq4pc_namekeys.exe` | 构建产物（=deliver exe，同 hash） |
| `bin\pkg\dq4pc_baseline_finalui.exe` | 回退用 FINAL-UI 基线 exe（`709EF3AE…`） |
| `src\` / `baseline\nameinput.cs` | 改动树（59 文件）/ 改动前 nameinput.cs（`8954BF7A…`） |
| `tools\` | 构建/门禁脚本（build_cs.ps1、nameflow_base.py、nameflow8.py、nameflow_v2.py、mkpatch.py、gate_cn_tiers.ps1、gate_qsave.ps1 等，路径均已适配本目录） |
| `logs\` / `work\` / `evidence\` | 全部门禁日志、工作数据、1x/4x 截图与关键 stdout |
| `candidate.json` / `REPORT.md` / `ROLLBACK.md` | 机器可读候选信息 / 本报告 / 回退说明 |

## 5. 合并 / 回退

**与 nameflow-title 合并（推荐顺序）**
1. 用 `deliver\nameinput.cs` 覆盖 FINAL-UI 树的 `src\nameinput.cs`（本候选只改这一个文件）。
2. nameflow-title 只把 `NameInputNative.RequestReturnToTitle()` 的 **body** 替换为其回标题实现（并加它的
   `nametitlereturn.cs` + win/program 的 `GameThreadTick` 一行）；`nameinput.cs` 其它行不要再动。
3. 重建 exe（沿用 lead 的构建脚本）。本候选的按键/默认名/设备提示逻辑无需再改。

**整包回退**：`copy /Y bin\pkg\dq4pc_baseline_finalui.exe bin\pkg\dq4pc.exe`（显式覆盖回 FINAL-UI 基线；data 不变）。

**源码回退**：`copy /Y baseline\nameinput.cs src\nameinput.cs` 后重建；或用 patch 反向：
`python ..\final-ui-merge\tools\apply_patch.py --patch deliver\nameinput_vs_finalui.patch --base <LF 归一化树> --out <out>`
（反向需 `patch -R`/git；推荐直接覆盖 baseline 文件）。

**合并模拟已独立验证**：nameflow-title 的合并树 exe（AD640AC3A0BD08F69BDFCEC8562D03A260F1B96139C969FD38CE528012387DC4，= FINAL-UI + 本 deliver\nameinput.cs + 其 seam body/
ametitlereturn.cs/win+program 各一行）在**我的目录内**复跑：键盘 Esc / 手柄空名 cancel → 本线 	itle: 请求 → 其 seam called ... overlay closed, title return queued → [nametitle] done alive=1 title=1（标题状态 frames=2050），且默认名面板 4 例、typed 名提交、cancel 阶梯全部照常，无 write/submit、卡 sha 不变（logs\merge_check.log + logs\merge_check_esc_stdout.txt、work\merge_check\）。**未部署**：未改 live `pcport\src`、`pcport\build\dq4pc.exe`、`D:\DQ4_PC_CN`、镜像、用户存档；
本目录内所有测试卡均为 `work\...\cards\`、`states\card_name8.mcr` 的私有副本。

## 6. 已知边界 / 未决

1. **回标题底层未包含**：本候选 `RequestReturnToTitle()` 只记请求（log + titleReq 计数）并保持 overlay 打开；
   实机“回到标题菜单”要等 nameflow-title 接入后验收（接口约定见 §2.4 / §5）。本候选已证明请求触发时
   **不写卡/不存档/不建书**、hero 记录与无覆盖层对照一致。
2. 默认名“最终按性别校正”：选索罗后选“女”最终=索菲亚，反之亦然（v2 门禁用英雄记录字节证明）；
   若用户期望“所选名不随性别改”，需产品决策（当前按需求 3/验证项“默认名随性别”实现）。
3. 设备提示防抖在真实窗口/headless 用 `Environment.TickCount`（非确定性），确定性断言在离屏自检
   （`DeviceClock`）；窗口模式无物理手柄时用 `DQ4_NAMEINT_PAD_SEQ` 注入（QA 已对齐）。
4. 键盘 Esc 即使有拼音/有字也直接请求回标题（需求 4“直接”）；与 nameflow-title 的 `CanReturn(空名)` 口径
   差异已向其声明：空名判定归本线（键盘不卡、手柄到空名才触发），title 线只做 overlay/handover 硬校验。
5. 旧 `esc_check.py` 的 bug3 断言（CN ESC 忽略）不再适用（需求已变更），已用 v2 门禁替代并保留 A/B env。
