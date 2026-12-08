# REPORT · nameflow-title：取名覆盖层「取消/空名 → 同进程回标题」

- 角色：`nameflow-title`（delegated by `lead`；负责 in-process 回标题底层 + 接口，不负责最终按键/子面板语义）
- 工作目录：`D:\dq4-kit\dq4-port\pcport`
- 基线：**FINAL-UI 合并树** `build\tmp\final-ui-merge\src`（exe `709EF3AE427E5E140EA9CCD40B85061DAD9937817EF4ADFCA7803CECF3367686`）
- 日期：2026-12-07 16:4x–17:5x（Asia/Shanghai）
- **唯一写入范围**：`build\tmp\nameflow-title\`。未改 live `pcport\src`、`build\dq4pc.exe`、D 包/镜像、用户存档、其它 agent 目录。
- 判定：**in-process 路径成立且可靠**；候选就绪（exe + 接口 + 快照制品 + 门禁全绿）

---

## 0. 一句话结论

空名/取消时，覆盖层关闭自己、把请求交给宿主游戏线程；游戏线程在**同一进程内** `Savestate.Load()`
一个**无记忆卡的「标题菜单帧」快照**（`save\states\title_game_cn.bin`），随后按 F9/`--load-state`
的同一套语义重建 SPU/引擎/GPU/输入/窗口状态，并把用户记忆卡对象原字节保住再插回。

- **不重启进程、不弹窗、不写记忆卡、不自动存档、不创建冒险书**；
- 落点 = **正常标题菜单**（4 行：开始冒险/创建冒险之书/删除冒险之书/更改设定），
  进入「开始冒险」正常出现记忆卡插槽窗，进入「创建冒险之书」CN 取名覆盖层会再次自动打开；
- **无快照时**：回退加载快速启动快照（`boot_game_{cn,jp}.bin`，会重放开场，日志 `title=0`）；
  再失败则优雅回退原生假名输入（`[nametitle] FAIL ...`，不卡死）。

最终候选 exe：`build\tmp\nameflow-title\bin\sc\dq4pc_nametitle.exe`
**sha256 `3CAB6D5228BBBABA4A34C88D1D37811CEAECD3C2A4C598D0CBF63A55E35A1CE2`**（165,935,227 B，SC/R2R 单文件）。

---

## 1. 方案评估（三种候选的实测取舍）

| 方案 | 结论 | 证据 / 原因 |
|---|---|---|
| **① 同进程 `Savestate.Load` + 运行时重置** | ✅ **采用（主路径）** | F9 已证明同进程读档可靠（`gate_qsave.ps1`：GL/DS `FAILS=0`、双卡 sha 不变）。回标题只是“读一个标题帧快照 + 同一套 resync”，本候选门禁全绿 |
| ② 同进程软重启到游戏入口 | ⚠️ 只作为**降级回退** | 从快速启动快照（frame 1150）恢复 = 重放开场约 40 s 才到标题，体验差但可靠；日志明确 `level=boot title=0` |
| ③ 进程重启 | ❌ 未实现（最后备选、体验差） | 任务明确不优先；且会丢窗口状态/音频句柄 |

关键设计点（为什么不能“只 load 状态”）：

1. **线程**：覆盖层打开时游戏线程被窗口暂停（`NameInputNative.IsPaused`）。必须先关覆盖层（`IsOpen=false`）
   让游戏线程转起来，`NameTitleReturn.GameThreadTick(psx)` 才能在帧边界执行读档；
2. **读档位置**：只在游戏线程帧边界 `Savestate.Load()`（与 F9 完全同一位置），不做跨线程状态替换；
3. **读档后重置**（缺一不可）：`spu.ResyncAfterStateLoad()`（否则永久静音）、`psx.ResyncEngineAfterStateLoad()`
   （否则整局退回解释器改变时序）、`psx.gpu.WsSyncRawFromLayout()`、`SaveGuard.Invalidate`、
   窗口侧 `ApplyAfterStateLoad()`（输入差分缓存作废，否则读档瞬间按住的键变幽灵键）；
4. **标题快照而不是 boot 快照**：`save\states\boot_game_{cn,jp}.bin` 实际是 **frame 1150**（ENIX 标志前），
   直接 load 会重放整段开场（实测到标题还要 ~2400 帧）。因此交付**标题菜单帧快照** `title_game_{cn,jp}.bin`
   （frame 2050，标题菜单已绘制、等待输入），load 后即标题；
5. **窗口呈现**：过渡期（`pending/busy`）UI 画黑底 + 「正在返回标题…」，不会闪过原生假名格/旧 UI；
6. **记忆卡**：快照必须**无卡**（生成时摘卡）；读档前后把 live `MemCard` 对象保引用 + 备份 `img` 字节，
   读档后原字节写回并重新插回 1/2 号槽。全程不 `Flush`、不写盘。

---

## 2. 实现

### 2.1 新增文件 `src\nametitlereturn.cs`（唯一新文件，17 KB）

`public static class NameTitleReturn`（命名空间 `Dq4Pc`）：

| 成员 | 线程 | 作用 |
|---|---|---|
| `Request(Psx psx)` | UI 线程 | 硬校验（非 handover/handoff、非 town mode）+ 置 `pending` + 打 `[nametitle] request` |
| `CanReturn(Psx psx)` | 任意 | 只读可行性判定（**不含空名判定**，空名/子面板策略归 nameflow-keys） |
| `Go(Psx psx)` | **游戏线程** | 真正执行：解析快照→校验无卡→`Savestate.Load`→卡回插→SPU/引擎/GPU/SaveGuard 重置→`NameInputNative.OnTitleReturnLoaded()`；失败 `Fail()` 优雅回退 |
| `GameThreadTick(Psx psx)` | **游戏线程每帧** | 有 `pending` 时执行 `Go`；返回 true 表示刚读过档（窗口据此做 `ApplyAfterStateLoad`） |
| `Pending / IsBusy / IsTransitioning` | 任意 | 状态查询（`IsTransitioning` 供 UI 过渡黑屏） |
| `TitleStateCnPath/BootStateCnPath/...` | 静态 | 默认 `save\states\title_game_cn.bin` / `boot_game_cn.bin`（cwd 相对，与 bootopt 约定一致）；`DQ4_TITLE_STATE` 可覆盖 |
| `DebugState()` | 静态 | `[dev] nametitle requests=.. ok=.. fail=.. level=title frames=2050 title=1`（QA 判定用） |

### 2.2 `src\nameinput.cs`（seam + 最小触发接线）

- `public static void RequestReturnToTitle()`：**唯一 seam（签名与 nameflow-keys 候选一致，void）**。
  清子面板/提交态 → `PrepareTitleReturn()`（关覆盖层、`suppress=true` 防 load 期间/失败后弹回原生格、
  `EscSwallow=true` 防 ESC KeyUp 触退出）→ `NameTitleReturn.Request(pRam)`；
  打 `[nameint] f=... title: RequestReturnToTitle empty=1 -> ...`。
- `OnTitleReturnLoaded()`：游戏线程读档成功后清 overlay UI 状态、`suppress=false`（下次新书取名可再自动打开）、
  `NameSlots/TownMode` 复位；打 `[nameint] ... title: returned to title: overlay UI state cleared...`。
- `OnTitleReturnFailed()`：读档失败后保持原生假名输入（本 session 不再弹覆盖层）。
- `PrepareTitleReturn()`：只关覆盖层、不排队（`Go` 被直接调用/直连游戏线程时用）。
- `NameIsEmptyForTitle` / `LastPsx`：触发层/引擎用的只读辅助。
- 候选内的**最小触发接线**（合并时由 nameflow-keys 的按键分支替换/接管；见 §4.1）：
  - `SyncUi()`：CN 模式 `WantExit`（键盘 ESC / Select）→ `RequestReturnToTitle()`（替代旧“ESC ignored”）；JP 语言/`DQ4_NAMEINT_ESC_NATIVE=1` 仍走旧原生 fallback；
  - `HandlePad(id)`：手柄 cancel（`PadCross`=14）在**空名**且无子面板/无拼音时 → `RequestReturnToTitle()`，否则保持原 UI 行为（子面板关闭/清拼音/删字）。
- 测试钩子（env-gated，正常游玩零影响）：
  `DQ4_NAMEINT_AUTO_TITLE=1|esc|pad`（走**真实** `HandleKey(ESC)` / `HandlePad(14)` 路径）、
  `DQ4_NAMEINT_TITLE_DRIVE=newbook|continue`（回标题后驱动标题菜单验证可再进新书/继续）。
  这两个测试钩子只存在于本候选，**不在** `final_files\nameinput_title_block.cs.txt` 合并块里。

### 2.3 `src\win.cs`（+2 处）

- `RunOneFrame()` 顶部：`if (NameTitleReturn.GameThreadTick(p)) { ApplyAfterStateLoad(); LogLine("[nametitle] window state resynced ..."); }`
  游戏线程帧边界执行 + F9 同款窗口侧重置。
- `OnPaint()`：`fastBooting` 之后、正常画面之前，若 `NameTitleReturn.IsTransitioning` → 画黑底 +
  `DrawTitleReturnSplash()`（「正在返回标题…」）并 return；不弹窗、不残留旧覆盖层。

### 2.4 `src\program.cs`（+2 行）

- headless 帧循环顶部 `NameTitleReturn.GameThreadTick(psx);`（自动化门禁走同一路径）；
- `Finish()` 的 dev dump + `Log.Info("[dev] " + NameTitleReturn.DebugState())`（QA/日志判定）。

### 2.5 时序（窗口模式）

```
UI 线程（覆盖层输入）                       游戏线程
ESC/取消(空名) -> RequestReturnToTitle()
  | 关覆盖层 IsOpen=false, suppress=true
  | NameTitleReturn.Request(psx)  [pending=1]
  +--> OnPaint 画「正在返回标题…」
                                            RunOneFrame 顶部 GameThreadTick
                                              -> Go(psx)
                                                 Savestate.Load(title_game_cn.bin)
                                                 spu/engine/GPU/SaveGuard resync
                                                 记忆卡对象回插（字节不变）
                                                 NameInputNative.OnTitleReturnLoaded()
                                              -> ApplyAfterStateLoad()（输入差分缓存作废）
                                            本帧照常跑 1 帧 -> 标题菜单
```

---

## 3. 快照制品（必须随包/随版本更新，见 §7.1）

| 文件 | 落位 | frames | meta.lang | 卡片 | sha256 |
|---|---|---|---|---|---|
| `states\title_game_cn.bin` | `save\states\title_game_cn.bin` | 2050 | cn | **无卡**（meta memcard/memcard2=null） | `F16A0A64…594D01D7` |
| `states\title_game_jp.bin` | `save\states\title_game_jp.bin` | 2050 | jp | 无卡 | `A61557C7…BEE0B3` |

生成方法（`tools\gen_title_states.ps1`，约 20 s/份，只写本目录）：
用 FINAL-UI exe 加载**官方快速启动快照**（frame 1150）→ 在 logo 处按一次 Start（`--press 600:3:2`）跳到标题菜单
→ 跑到 frame 2050 用 `--save-state` 存标题帧；同时设 `DQ4_ENTRY_PROBE=1` 使标题 4 行菜单（含「更改设定」）
在快照内已生成，与窗口模式一致。**无卡**：生成时命令行不给 `--memcard`，boot 快照本身也无卡。

> 快照与构建绑定（savestate FormatVersion=1；字段增删有向后兼容读取）。发布/换构建后建议用同一构建重生成
> （脚本已参数化，只改 EXE 路径即可）；`Validate()` 失败/缺失时自动走 boot 回退，不会崩。

---

## 4. 接线说明（给 lead / nameflow-keys / nameflow-v2-qa）

### 4.1 nameflow-keys（按键线）合并方式

nameflow-keys 已定稿：唯一 seam = `NameInputNative.RequestReturnToTitle()`（void，调用点在其
`SyncUi()` 的 `ui.WantReturnTitle` 分支），其余文件与我无冲突（它未改 win.cs/program.cs）。

1. **引擎**：`src\nametitlereturn.cs` 整文件加入；`win.cs`/`program.cs` 按 patch hunks 各加 1 行/2 行。
2. **nameinput.cs**：把 `final_files\nameinput_title_block.cs.txt` 整块粘进 `NameInputNative`，
   **用它覆盖/替换** keys 候选里的 `RequestReturnToTitle()` no-op 版本（签名完全一致，均为 void）。
   块内还带 `PrepareTitleReturn/OnTitleReturnLoaded/OnTitleReturnFailed/NameIsEmptyForTitle/LastPsx`
   （引擎回调所需的成员）。
3. **触发顺序以 nameflow-keys 为准**：子面板关闭 > 清拼音/罗马字 > 删字 > 空名/键盘 ESC → `RequestReturnToTitle()`。
   键盘 ESC **不论是否有字/拼音**都直接回标题（用户需求 4）；本实现 `CanReturn` 不判空名，不挡该路径。
4. 本候选 `nameinput.cs` 里的 `SyncUi/HandlePad` 触发 hunk **只是独立自测用**，合并时可整段丢弃/被 keys 覆盖；
   测试钩子（`DQ4_NAMEINT_AUTO_TITLE/TITLE_DRIVE`）也不进合并块。

### 4.2 外观/交互（已经实现，无需额外接）

- 过渡黑屏 + 「正在返回标题…」由 `win.cs` 自动生效（`NameTitleReturn.IsTransitioning`）；
- 返回后覆盖层自动清理并 `suppress=false`：下一次「创建冒险之书」→ 原生假名格 → CN 覆盖层自动再开（已验）。

### 4.3 QA 判定契约（nameflow-v2-qa）

固定日志前缀：

```
[nametitle] request frames=<n> lang=cn empty=1 slots=4 overlay=0
[nametitle] load state="<abs path>" level=title lang=cn frames_before=<n>
[nametitle] loaded frames=2050 pc=0x00001C24 cards=<slot1>/<slot2> level=title
[nametitle] done alive=1 title=1 frames=2050
[nametitle] FAIL reason=<why> -> native kana input kept for this session   （仅失败）
[nameint] f=... title: RequestReturnToTitle empty=1 -> overlay closed, title return queued
[nameint] f=... title: returned to title: overlay UI state cleared, auto-open re-armed ...
[dev] nametitle requests=1 ok=1 fail=0 pending=0 busy=0 level=title frames=2050 title=1
```

判定建议（可直接照 `tools\gate_title.py`）：
- `done alive=1 title=1` ==1 且无 `FAIL`；`[dev] nametitle ... ok=1 fail=0`；
- 最终截图像素级等于「直接 load 同一 title 快照跑同帧数」的标题菜单基线（静态帧，逐字节相同）；
- 记忆卡文件 sha256 前后不变、`[mc] ... saves=0`、无 `[nameint] write name=`/`[nameint] submit:`；
- 英雄记录 `0x80010574` 与基线一致；`[title] draws>0`（设 `DQ4_ENTRY_PROBE=1` 时）；
- 落点：标题 4 行菜单；再进「开始冒险」出现插槽窗，再进「创建冒险之书」覆盖层可再次打开。

测点：`build\tmp\final-ui-merge\states\entry2.bin`（+ `DQ4_NAMEINT_AUTO_TITLE=1`），或窗口模式
`--window` + `DQ4_WINDOW_AUTOCLOSE_MS`；**不需要**先和 nameflow-keys 合并即可独立验收本 exe。
注意旧 `esc_check.py` 的“CN ESC ignored”断言已按新语义失效（需更新；`DQ4_NAMEINT_ESC_NATIVE=1` 保留旧 A/B）。

---

## 5. 测试结果（全部在本目录内执行，exe = `bin\sc\dq4pc_nametitle.exe` = `3CAB6D52…`）

| 门禁 | 结果 | 证据 |
|---|---|---|
| `tools\gate_title.py`（回标题主门禁，含双卡 T1d） | ✅ **PASS 58 / FAIL 0**（T1 键盘 ESC、T1p 手柄 cancel、T1d 双卡回插、T2 回标题后新书覆盖层再开、T3 开始冒险插槽窗、T4 无快照优雅失败、T5 boot 回退） | `logs\final_gate_title.log`、`evidence\` |
| `tools\gate_esc.py`（ESC 语义 A/B） | ✅ **PASS 14 / 0**：CN 默认 ESC=回标题（旧“忽略”被有意替换）；`DQ4_NAMEINT_ESC_NATIVE=1` 仍是原生日文 fallback | `logs\final_gate_esc.log` |
| `tools\regress_nameflow.py` | ✅ **20/20**（typed EN/JP、空名默认男/女、预填记录、mode8 fail-safe） | `logs\final_regress_nameflow.log` |
| `tools\regress_nameflow8.py` | ✅ **25/25**（4 字零回归 + 8 字城镇名 + 7 字拒绝） | `logs\final_regress_nameflow8.log` |
| `tools\gate_win.ps1`（**窗口模式 1x / 4x**） | ✅ 2/2 案例 PASS：真 ESC → 回标题 → 标题菜单 → Down+Circle → 覆盖层再开；exit 0、卡 sha 不变、`[title] draws` 生效 | `logs\gate_win_final.log`、`work\gate_win\win1x|win4x` |
| `tools\gate_qsave.ps1`（F5/F9 + 双卡） | ✅ GL exit 0 / DS exit 0xC0000005（FINAL-UI 基线既有）、两边 `[quickstate-test] FAILS=0`、双卡 sha 不变 | `logs\final_gate_qsave.log` |
| `tools\gate_jp.ps1`（JP 标题逐字节） | ✅ **5/5 same diff=0**（与 final24 官方 exe 一致；双方 frames=4321 cycles=2439118402 gpu 寄存器相同） | `logs\final_gate_jp.log`、`logs\final_gate_jp_cmp.log` |
| `tools\gate_cn_tiers.ps1`（CN 5/5 × 1x/4x） | ✅ **1x 5/5 PASS（37.08 s）、4x 5/5 PASS（41.63 s）** | `logs\final_gate_cn.log` |
| 记忆卡/存档红线（T1..T5 每例） | ✅ 卡 sha 前后一致、`saves=0`、无 write name / submit / book 创建链 | 同上各 log |

补充实测：
- **双卡**：T1d 用 1 号+2 号两张私有卡跑回标题，`[nametitle] loaded ... cards=<slot1>/<slot2>` 两张卡都重新插回、两份 sha 均不变；
- **重复回标题**：T2 已验证“回标题 → 新书 → 覆盖层再开”，且 `suppress` 已复位（`overlay open` 出现 2 次）；
- **标题静态帧**：标题菜单帧在无输入下逐字节稳定（基线帧 sha 与返回后帧 sha 相同）；
- **持久化**：回标题全程无磁盘写（除日志），且程序退出时卡片 Flush 也因无 dirty 不写盘。

### 5.1 合并集成验证（nameflow-keys 按键线 + 本分支回标题引擎）

为了证明“接口可由合并线接线”不是纸面约定，本目录内做了**真实合并模拟**并跑通：

- 合并树 `merge\src` = FINAL-UI src + `nameflow-keys\deliver\nameinput.cs`（按键线，seam 为 no-op）
  + 本分支 `final_files\nameinput_title_block.cs.txt`（替换 seam body，保留其 `TitleRequestCount`/`LastTitleRequest` 日志口径）
  + `nametitlereturn.cs` + `win.cs`/`program.cs` 各 1 行接线；
- 合并 exe：`bin\merge\dq4pc_merged.exe`（`AD640AC3A0BD08F69BDFCEC8562D03A260F1B96139C969FD38CE528012387DC4`，165,972,070 B）；
- 测试：entry2 + `DQ4_NAMEINT_AUTO_ESC_TITLE=1`（keys 的真实 ESC 触发路径）→
  `[nameint] title: ESC / pad cancel -> RequestReturnToTitle` → seam →
  `[nametitle] request` → `loaded frames=2050 level=title` → `done alive=1 title=1`；
  最终帧 sha `385E6EE4…` == 标题基线；私有卡 sha 不变、exit 0、无 name write/submit；
- 证据：`work\merge_test\stdout.txt`、`evidence\04_merged_keys_title_return_cn.png`。
- **nameflow-keys 独立复核（其目录内）**：同一合并 exe（`AD640AC3…` 已核对）用其 env 复跑：键盘 Esc 真实路径 + 手柄 cancel 阶梯到空名都到达 `[nametitle] done alive=1 title=1`，`no_write=True no_submit=True card_unchanged=True exit=0`；另跑 `tools\merge_check.py` **PASS=10 FAIL=0**（默认名面板端到端/typed EN 字节不变/cancel 阶梯回标题）。证据：`build\tmp\nameflow-keys\logs\merge_check.log`、`logs\merge_check_esc_stdout.txt`、`work\merge_check\`。

---

## 6. 证据文件

| 路径 | 内容 |
|---|---|
| `evidence\00_title_reference_cn.png` | 基线：直接 load 标题快照的标题菜单（4 行） |
| `evidence\01_title_after_return_cn.png` | **返回后**标题菜单（与 00 逐字节相同，sha `385e6ee4…`） |
| `evidence\02_create_book_overlay_reopened.png` | 返回后按「创建冒险之书」→ CN 取名覆盖层再次打开 |
| `evidence\03_title_start_adventure_slot_window.png` | 返回后「开始冒险」→ 原生记忆卡插槽窗（可继续） |
| `evidence\04_merged_keys_title_return_cn.png` | **合并树**（keys+title）ESC → 同进程回标题后的标题菜单 |
| `work\gate_title\*\stdout.txt` | 每个 case 的完整 stdout（含 `[nametitle]` 全链路日志） |
| `shots\title_state_cn\boot_state_frame_2050.png` | 标题快照生成时的画面 |
| `logs\` | 全部门禁日志（见 §5） |

---

## 7. 风险 / 限制

1. **标题快照必须随发布包提供/按构建重生成**（与 boot 快照同一约定）。缺失/过期时：
   自动降级 boot 快照（**会重放开场约 40 s**，日志 `level=boot title=0`）；两者都失败 → 原生日文假名输入
   （`[nametitle] FAIL`，不崩、不写卡）。**这是体验降级，不是正确性降级**。
2. **标题快照生成时点**：frame 2050 已含 4 行菜单（`DQ4_ENTRY_PROBE=1`/窗口模式一致）；如后续合并改动标题
   菜单行数/模板，需重生成（脚本一行参数）。旧快照字段缺失 Savestate.Load 会告警并保留默认值（已有先例）。
3. **快照含绝对光盘镜像路径**（既有 F9/boot 同款；换路径只告警，CD 读取用当前打开镜像）。
4. **键盘 ESC 语义变化**：CN 模式下 ESC 不再“忽略”，而是回标题（用户需求）。旧 `esc_check.py` 期望值需 QA 更新；
   `DQ4_NAMEINT_ESC_NATIVE=1` 保留旧行为做 A/B。
5. **JP 模式不启用覆盖层**，回标题接口按 `LangToggle.CnOn` 选快照；`title_game_jp.bin` 已生成但当前 UI 不可达
   （留给 F8 切 JP 后的将来/QA 直接调用）。
6. **城镇 8 字取名（TownMode）拒绝回标题**（`CanReturn` 拒绝），避免把进行中的城镇命名事件回滚到标题；
   如产品上要支持，需要单独评估（事件/存储状态）。
7. **读档耗时**：4.8 MB 快照 + 反射读入，窗口模式实测过渡 <0.3 s（黑屏盖住）；DS 4x 同样通过。
8. **未做进程重启备选**；也未修改译文/字库/镜像/侧车。

---

## 8. 交付清单（本目录）

```
build\tmp\nameflow-title\
├─ bin\sc\dq4pc_nametitle.exe       # 候选 exe（3CAB6D52…，165,935,227 B）
├─ src\                             # 完整可构建源码树（FINAL-UI + 本改动；Dq4Pc.NameTitle.csproj）
├─ final_files\
│  ├─ nametitlereturn.cs            # 新文件 drop-in
│  ├─ nameinput.cs / win.cs / program.cs   # 本候选的完整文件（含候选内最小触发/测试钩子）
│  └─ nameinput_title_block.cs.txt  # ★ 与 nameflow-keys 合并用的 production 块（无测试钩子）
├─ patch\
│  ├─ nametitlereturn.cs            # 新文件 drop-in
│  └─ nameflow_title.patch          # 相对 FINAL-UI src 的 unified diff（3 修改文件）
├─ bin\merge\dq4pc_merged.exe  # keys+title 合并集成验证 exe（AD640AC3…）
├─ merge\src\                    # keys+title 合并集成验证源码树（接线样例）
├─ states\title_game_cn.bin         # 标题帧快照（无卡，meta.lang=cn）  -> save\states\
├─ states\title_game_jp.bin         # 标题帧快照（无卡，meta.lang=jp）  -> save\states\
├─ tools\gen_title_states.ps1       # 快照生成脚本（换构建重跑）
├─ tools\gate_title.py              # 回标题主门禁（58 checks，含双卡）
├─ tools\gate_esc.py                # ESC 语义 A/B（14 checks）
├─ tools\regress_nameflow.py        # 取名主流 20 checks（copy，仅改 exe/输出路径）
├─ tools\regress_nameflow8.py       # name8 25 checks（copy）
├─ tools\gate_win.ps1               # 窗口 1x/4x 真 ESC 回标题烟测
├─ tools\gate_jp.ps1 / gate_cn_tiers.ps1 / gate_qsave.ps1 / run_cn_accept.ps1 / cmp_png.py
├─ logs\                            # 全部门禁日志
├─ evidence\                        # 回标题/再开覆盖层/开始冒险 截图
├─ work\                            # 每个 case 的 cwd/stdout/shots/卡片副本
├─ build_cs.ps1 / Dq4Pc.NameTitle.csproj / perfdiag.cs
├─ candidate.json                   # exe/文件/快照 hash + 门禁摘要（机器可读）
└─ REPORT.md                        # 本文件
```

---

## 9. 复跑命令（全部在本目录内）

```powershell
$M='D:\dq4-kit\dq4-port\pcport\build\tmp\nameflow-title'
$PY='C:\Users\fengg\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe'
# 0) 重生成标题快照（换构建后；用当前 FINAL-UI/最终合并 exe）
powershell -NoProfile -ExecutionPolicy Bypass -File "$M\tools\gen_title_states.ps1"
# 1) 重建候选 exe
powershell -NoProfile -ExecutionPolicy Bypass -File "$M\build_cs.ps1" -SelfContained -R2R
# 2) 回标题主门禁（51 checks；含 T1/T1p/T2/T3/T4/T5）
& $PY "$M\tools\gate_title.py"
# 3) ESC 语义 A/B（14）
& $PY "$M\tools\gate_esc.py"
# 4) 取名回归（20 + 25）
& $PY "$M\tools\regress_nameflow.py"
& $PY "$M\tools\regress_nameflow8.py"
# 5) 窗口 1x/4x 真 ESC 回标题 + 再开覆盖层（每例约 30 s）
powershell -NoProfile -ExecutionPolicy Bypass -File "$M\tools\gate_win.ps1"
# 6) 全量回归（F5/F9+双卡、JP 标题、CN 1x/4x 5 场景）
powershell -NoProfile -ExecutionPolicy Bypass -File "$M\tools\gate_qsave.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File "$M\tools\gate_jp.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File "$M\tools\gate_cn_tiers.ps1"
```

---

## 10. 合并注意事项（给 lead）

1. **落盘清单**：`src\nametitlereturn.cs`（新）+ `win.cs`/`program.cs` 的 patch hunks +
   `nameinput.cs` 的 production block（`final_files\nameinput_title_block.cs.txt`，替换 keys 的 no-op 版本）。
   patch 见 `patch\nameflow_title.patch`。
2. **必须带上**：`save\states\title_game_cn.bin`（+ `title_game_jp.bin`）到发布包 `save\states\`；
   以及 `tools\gen_title_states.ps1`（换构建重生成）。若发布包不带，功能仍可用但会降级 boot 回退（慢）。
3. **与 nameflow-keys 合并**：保留 keys 的触发分支，只把 `RequestReturnToTitle()` body（及本分支内部辅助
   字段/方法）换成 `nameinput_title_block.cs.txt`；候选内 `SyncUi/HandlePad` 触发 hunk 可丢弃。
   两边函数签名已对齐（`public static void RequestReturnToTitle()`）。
4. **与 nameflow-v2-qa**：本 exe（`3CAB6D52…`）可独立验收；合并后再跑一次 `gate_title.py` + `gate_win.ps1`
   作为回归。旧 `esc_check.py` 的“CN ESC ignored”断言需按新语义更新。
5. 未改译文/字库/镜像/侧车；未写 live/D/用户存档。
