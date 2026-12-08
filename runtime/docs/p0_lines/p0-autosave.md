# P0 退出自动存档：转场/读盘窗口不再静默丢档（p0-autosave）

- 基座：`build\tmp\textfix-merge\merged\src`，基线 exe `5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3`
  （166,008,934 B，= 当前 D exe）。
- 本次交付：`deliver\dq4pc.exe` = **D005AE7755A94D14CDFECABBBABDF7BE36EEBF3FE7EA43A294E7B4B2D5788371**
  （166,025,318 B，+16,384 B，纯 C# 改动，数据/DLL 不变）。
- 只写 `build\tmp\p0-autosave\`；未改 live/D、未改 `textfix-merge`、未碰 wide/译文。

---

## 1. 症状与复现（基线 5E730582，均为真窗口实测）

`save\dq4pc.ini` 打开 `[game] autosave_exit=1` 后，**在转场/读盘/画面切换窗口关窗**：

1. 自动存档**不写**（`save\states\autosave.bin` 不存在/不更新）；
2. 玩家侧**没有任何提示**（窗口直接关闭）；
3. 日志只有一行 `[state] autosave on exit skipped: …`。

复现命令（可直接跑；输出见 `deliver\evidence\`）：

```
# A) 地图转场期退出（教堂→城镇：CD SEEK/READ + display off 窗口，相对帧 271..423）
tests\run_autosave_qa.ps1 -Phase base -Only base_transition
#   -> [state] autosave on exit skipped: cd_busy(cmd=-- drv=7(READING) …) (transition/loading window)
#   -> autosave.bin 不存在，无提示

# B) 战斗转场（漩涡，多段 CD 装载，相对帧 60..655 拒绝）期退出
tests\run_autosave_qa.ps1 -Phase base -Only base_vortex
#   -> [state] autosave on exit skipped: cd_cooldown(2<90) (transition/loading window)
#   -> autosave.bin 不存在，无提示
```

场景夹具：`fixtures\states\qa_churchsave.bin`（教堂内，按键时间线 `Circle,Circle,Cross,Down×800` 走出教堂触发城镇地图装载）、
`fixtures\states\state_bat_start.bin`（世界地图，`Down×700` 触发遇敌漩涡）。两处都会触发同一套 `SaveGuard`
拒绝信号（CD 忙 / display off / CD 冷却 / 多段装载 transition_quiet）。

## 2. 根因（两层）

1. **静默丢档**：`win.cs OnFormClosing` 在 UI 线程直接 `SaveGuard.Check`；判定拒绝时只 `LogLine` 一行，
   不等待、不排队、不提示，直接关窗退出（用户无法知道本次没有自动存档）。
2. **旧实现落盘时机不安全（顺带修复）**：
   - `Savestate.Save` 在 **UI 线程**执行，而游戏线程此时仍在跑帧（`FormClosing` 末尾才 `stopRequested`），
     快照存在跨线程撕裂风险；
   - 经 `RequestClose()` 的关闭路径（自动关闭 / ESC 确认退出 / 游戏内退出信号）会**先置 `p.wantQuit=true` 再关窗**，
     旧路径把 `wantQuit=true` 一起存进 `autosave.bin`，**读档后游戏立即退出**。
     实测基线稳定退出的 autosave：`--state-info` 显示 `Psx.wantQuit = true`，读档后跑 0 帧（`[end] frames=N` 不再前进）。
     仅“标题栏 X 直接关闭”这一条路径侥幸有效（因为它在置 `wantQuit` 之前落盘）。

## 3. 修复设计（不改 SaveGuard 判定本身，F5 guard 完整保留）

| 环节 | 旧行为 | 新行为 |
|---|---|---|
| 判定 | `SaveGuard.Check`（F5 统计共用） | `SaveGuard.CheckExit`：**同一 `Evaluate` 代码/阈值**，计数独立（`[f5guard] exit-autosave …`），F5 统计行语义不变 |
| 执行线程/时机 | UI 线程、`FormClosing` 内、游戏线程仍在跑 | **游戏线程帧边界**（`RunOneFrame` 内 `Run()` 之后；暂停/面板/BIOS 快进分支也处理） |
| 可保存时 | 直接写 `autosave.bin`（覆盖） | 写 `autosave.bin.tmp` → `Savestate.Validate` → 旧档校验通过才轮换 `autosave.bin.prev` → `File.Replace`/`Move` 原子替换 |
| 转场/读盘窗口 | 放弃（静默） | **排队等待**：取消本次关窗、游戏继续跑帧，逐帧 `CheckExit`；一旦允许立即落盘关窗。等待上限 `DQ4_EXITAUTOSAVE_WAIT_MS`（默认 12000ms），期间 toast「正在等待存档…」 |
| 等待超时 | —（旧行为即丢） | **明确提示**：日志 `… skipped: <why> (waited …, refused=…; explicit notice shown)` + toast「未能自动存档」；**旧 autosave.bin 原样保留**；延 `DQ4_EXITAUTOSAVE_NOTICE_MS`（默认 1800ms）后关窗 |
| 写盘失败 | 覆盖失败可能留下半截文件 | 临时文件+校验+原子替换，失败保留旧档；toast「退出存档失败」 |
| 暂停/面板打开时关窗 | UI 线程落盘（有竞态） | 游戏线程暂停分支落盘（机器状态静止） |
| 游戏线程停住/异常 | 关窗可能无响应 | UI 线程 watchdog 兜底：超时明确提示后关窗 |
| 系统关机/任务管理器结束 | UI 线程尽力判定 | UI 线程尽力保存一次（窗口无法保活） |
| 默认 | `autosave_exit` 默认关 | 默认关，**未开启时行为与基线完全一致** |

新增环境变量（全部 opt-in，普通玩家零感知）：
- `DQ4_EXITAUTOSAVE=0`：回退旧行为（UI 线程即时判定/落盘，转场窗口仍静默跳过）。
- `DQ4_EXITAUTOSAVE_WAIT_MS=<ms>`：等待安全帧上限（默认 12000）。
- `DQ4_EXITAUTOSAVE_NOTICE_MS=<ms>`：未存档/失败提示停留时间（默认 1800）。
- `DQ4_TEST_EXIT_AT_FRAME=<n>`：**仅测试**，第 n 个窗口帧确定性关窗（与真实点 X 同路径；默认不启用）。

## 4. 改动文件（相对基座源码；完整新文件在 `deliver\src\`）

| 文件 | base sha256 | new sha256 | 改动 |
|---|---|---|---|
| `src/win.cs` | `C6D457DFFBFD264DBB7593927904FD062C32BF81943A7A85300C32D97C73DF64` | `B95CCEB7B5469DF21AC2BDC904980463D5966FAA93E94BE9692265F1A1CBF68E` | 退出自动存档排队/等待/超时提示/watchdog；`RequestClose` 拆分（`RequestCloseNow`）；游戏线程帧边界 tick；暂停/快进分支；`OnFormClosing` 重写；`[state] autosave on exit` 日志 |
| `src/settings.cs` | `97DF9F5C929711BF14DEFB5BC2C3AE4E5950A7A589A7E418EBCB69C3489AB2CB` | `A15B4103A42DCF6470E811D94D92AC5B78A4A0CD57C776F60191EEA84A0B97CE` | `QuickState.ExitPath/ExitBackupPath/ExitTempPath` + `SaveExit()`（tmp→校验→轮换→原子替换） |
| `src/saveguard.cs` | `B5DD76A68BA7DE2F80236487A290860E976DFDE4E71DC7EF6DABD6B533C74E3B` | `B80A61FC684FE2DF2887929A76EC8C7F0FEE5646277F0989140BE1E8A05624EF` | `Check`→`Evaluate(exit)` 重构 + `CheckExit` + `ExitStatsLine`（判定逻辑/阈值不变，退出判定独立计数） |

补丁：`deliver\patch\p0_autosave_vs_5E730582.patch`（unified diff，仅 3 文件）。
应用/还原：`deliver\patch\apply_patch.ps1` / `revert_patch.ps1`（带 sha256 校验；本机无需 git）。
构建：`deliver\patch\apply_patch.ps1 -BaseSrc <base>\src` 后按 textfix-merge 原命令重建：
`.NET SDK 8.0.428`，`dotnet publish -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true
-p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=false -p:PublishReadyToRun=true`。
**构建可复现性**：未改源码的对照构建与基线 exe 逐字节相同（`5E730582…`），因此补丁后的重建 exe 应与
`deliver\dq4pc.exe` 一致（sha256 见上）。

## 5. 验收标准（每条都已在真窗口跑过；证据在 `deliver\evidence\`）

统一入口（两档 A/B + 全部场景，约 8–10 分钟）：

```
powershell -NoProfile -ExecutionPolicy Bypass -File tests\run_autosave_qa.ps1 -Phase all
# 实测最后一行：AUTOSAVE_QA_DONE phase=all checks=62 fails=0（基线 9 + 候选 49 + F5 等价 4）
```

| # | 场景（真窗口，--gpu-soft，60fps，双记忆卡） | 基线 5E730582 | 候选（本修复） | 验收判据 |
|---|---|---|---|---|
| 1 | 正常退出（教堂静止） | 写 autosave（但 `wantQuit=true`，读档 0 帧） | 写 autosave，读档 120 帧正常 | `[state] autosave on exit ->`，autosave 可继续跑 |
| 2 | 游戏内菜单（商店菜单）退出 | 写（同上不可继续） | 写，可继续 | 同上 |
| 3 | 设置面板打开（暂停）退出 | 写（UI 线程） | 写（暂停分支游戏线程），可继续 | 同上 |
| 4 | 战斗画面（静态战斗）退出 | 写（不可继续） | 写，可继续 | 同上 |
| 5 | **地图转场**（教堂→城镇 CD 读盘）退出 | **静默跳过，无文件无提示** | 等待 ~1.2s 后落盘（帧=7024，城镇 map 0xEF），可继续 | 日志 `waiting:` + `autosave on exit ->`；无 `skipped`；liveness 120 帧 |
| 6 | **战斗转场漩涡**（多段 CD）退出 | **静默跳过，无文件无提示** | 等待 ~8–9s（transition_quiet 静默后）落盘（帧=10644），可继续；读档 120 帧内 0 个 CD 忙帧 | 同上 + `[f5guard] exit-autosave … transition_quiet=360` |
| 7 | 第 300 帧确定性关窗（转场窗口正中） | —（基线无钩子） | 等待后落盘（帧=7024） | `DQ4_TEST_EXIT_AT_FRAME` 用例 PASS |
| 8 | 第 150 帧确定性关窗（漩涡窗口） | — | 等待后落盘（帧=10644） | 同上 |
| 9 | 静默超时（人为让 guard 永不放开） | 旧行为=直接丢 | **明确提示未存档**，旧 autosave sha 不变，日志 `explicit notice shown` | `cand_timeout_*` 检查 |
| 10 | 旧档轮换 | — | 新档写入、旧档进 `.prev` 且 sha 一致 | `cand_rotate_*` |
| 11 | `DQ4_EXITAUTOSAVE=0` 回退开关 | 旧行为 | 与基线相同（跳过、无文件） | `cand_legacy_*` |
| 12 | `autosave_exit=0`（默认关） | 无自动存档 | 无自动存档、正常关窗 | `cand_no_autosave_*` |
| 13 | F5/F9（真实按键注入） | F5/F9 正常 | F5/F9 正常 + 退出存档可继续；双卡 sha 不变 | `cand_f5f9_*` |
| 14 | F5 guard（转场期每 13 帧注入 F5） | 拒绝 5×cd_busy/1×disp_off/4×cd_cool，允许 21 | **逐帧 F5 决策与基线完全一致**（共同帧 0 mismatch）；`[f5guard] f5guard checks=` 不含退出存档判定 | `f5guard_f5_decisions_identical` |
| 15 | 双卡 / quickstate 回归 | `--quickstate-test 3` FAILS=0、双卡 sha 不变 | 同左 | `*_quickstate_*` |

候选侧共 **49 项检查全 PASS**，基线侧 9 项检查全 PASS（含 2 项“静默跳过”复现），F5 guard 等价 4 项全 PASS —— `-Phase all` 合计 **62 checks / 0 fails**。
`deliver\evidence\summary_all.json` 为完整机读结果（含每次运行的 exit/wall/autosave sha/frames/map/card sha/log 摘要）。

**单条手动验收（不看脚本）**：

```
# 候选：转场期关窗（auto-close 5.2s 正好命中 CD 读盘）——应等待后写档
set DQ4_WINDOW_AUTOCLOSE_MS=5200
dq4pc.exe --window --no-boot-state --bios <bios> --image <img> --load-state qa_churchsave.bin \
  --memcard card1.mcr --memcard2 card2.mcr --gpu-soft --log run.log \
  --press 1:13:8 --press 60:13:8 --press 150:14:8 --press 200:6:800
# 期望日志：
#   [state] autosave on exit: queued (request-close, wait<=12000ms)
#   [state] autosave on exit waiting: cd_busy(...) (...)          （转场期）
#   [state] saved save\states\autosave.bin.tmp bytes=... frames=7024 ...
#   [state] autosave on exit -> save\states\autosave.bin ...
# 期望文件：save\states\autosave.bin（约 5.1 MB，结构校验通过）
# 读档验证：
#   dq4pc.exe --state-info save\states\autosave.bin        # Psx.wantQuit = false
#   dq4pc.exe --load-state save\states\autosave.bin --frames 120 --gpu-soft --log lv.log
#   -> [state] loaded ... frames=7024 ...；[end] frames=7144（+120）
```

## 6. 自测结果摘要（`-Phase all`，真窗口）

> 最终机读结果：`deliver\evidence\summary_all.json`；覆盖 2 场景状态 × 8 基线用例 + 16 候选用例 + 2 个 headless 回归。

- 基线复现：`base_transition`、`base_vortex` 均 `autosave=False`、`[state] autosave on exit skipped: cd_busy/…`
  —— 与任务描述一致（转场期静默跳过）。
- 候选修复：
  - `cand_transition`：`waiting=1`、无 `skipped`、`autosave frames=7024 → liveness 7144`、map=`0xEF`（城镇）、exit 0；
  - `cand_vortex`：`waiting=3`、`exit-autosave checks=505 allow=1 refuse=504 (cd_busy=40 cd_cool=104 transition_quiet=360)`、
    落盘 `frames=10644 → liveness 10764`、读档后 120 帧 0 CD 忙帧、exit 0；
  - `cand_timeout_notice`：`skipped: cd_cooldown(38<1000000) (waited 1203ms, refused=72; explicit notice shown)`，
    旧 autosave sha `143ACEEB…` 原样保留，exit 0；
  - 双卡 sha 全程不变（F5/F9、退出存档、quickstate 三组用例）；
  - F5 guard：与基线**共同 30 个 F5 帧的允许/拒绝决策逐条一致（mismatches=0）**（基线 31 条中 10 次拒绝：cd_busy 5 / disp_off 1 / cd_cool 4）；退出判定走独立计数，不污染 F5 统计。
- 旧实现顺带修复证据：基线 autosave `--state-info` → `Psx.wantQuit = true`，读档 0 帧；候选 → `Psx.wantQuit = false`，读档 +120 帧。

'### 6.1 追加真机环境 smoke（`tests\\extra_smoke.ps1`，均 exit 0、自动存档可继续）

| 场景 | 结果 |
|---|---|
| CN 资源（`--cn --fontdb --cntext`）稳定退出 | autosave 写出，liveness frames 6752→6872 |
| CN 资源 · 地图转场期退出（auto-close 5.2s） | `waiting=1`、无 skip、落盘 frames=7024、liveness 7024→7144 |
| `--gpu-ds` 渲染（1x，native GPU）· 地图转场期退出 | `renderer=gpu-ds`、`waiting=1`、无 skip、落盘 frames=7024、liveness 7024→7144（autosave 6,163,351 B，含 native DS 状态 blob） |

## 7. 回退方法'

1. **运行期（最快）**：`set DQ4_EXITAUTOSAVE=0` → 完全回到 FINAL24 旧行为（UI 线程即时判定/落盘）。
2. **功能关闭（默认即此）**：`save\dq4pc.ini` 的 `[game] autosave_exit=0`。
3. **源码回退**：`powershell -File deliver\patch\revert_patch.ps1 -BaseSrc build\tmp\textfix-merge\merged\src`
   （3 个文件还原并校验回基线 sha；重建即得基线 exe）。
4. **exe 回退**：直接用原 `5E730582…` exe，data/DLL 无需变化。

## 8. 已知风险 / 限制（如实披露）

- 等待上限默认 **12s**：若转场/读盘超过 12s（如长 FMV / CDDA 长播期间关窗），**不会**写档，会明确提示「未能自动存档」；
  需要更长可设 `DQ4_EXITAUTOSAVE_WAIT_MS`。不做“强制在转场中落盘”，因为 SaveGuard 的多段装载静默（7.5s）正是
  为了避免转场中间态落盘/游戏线程停住（FINAL24 既有结论）。
- 等待期间游戏继续运行（窗口不立即关闭，toast 提示）；用户若在等待中再点 X，只重复排队不打断。
- 退出自动存档**不写记忆卡**（与旧行为一致）；记忆卡 flush 仍在 `program.cs` 关窗后执行，双卡 sha 实测不变。
- 测试集中在 `--gpu-soft` 真实窗口渲染；保存路径与 F5 相同、且同样只在 SaveGuard 允许帧执行，未改变 GPU 状态保存代码。
  未上真机手感/长播；未覆盖 8x 零拷贝与 wide（本修复不涉及渲染路径）。
- 修复只在 `autosave_exit=1` 时生效；默认关闭路径行为与基线等价（已做 `cand_no_autosave` 回归）。
- 旧版 `save\states\autosave.bin` 若由旧实现写出（`wantQuit=true`），本次修复**不会**自动修旧档；用户删掉一次即可
  （新版本下一次退出会写可用档）。
- UI 提示为游戏窗口内 toast（GDI+），在 256×240 挡位字号较大；截图证据受 DPI/PrintWindow 裁切影响只显示左半部分
  （日志行 `explicit notice shown` 为权威判据）。

## 9. 交付清单

| 路径 | 说明 |
|---|---|
| `deliver\dq4pc.exe` | 候选 exe（`D005AE77…`，166,025,318 B） |
| `deliver\src\win.cs` / `settings.cs` / `saveguard.cs` | 完整新文件（3 个改动文件） |
| `deliver\patch\p0_autosave_vs_5E730582.patch` | 相对基座的 unified diff |
| `deliver\patch\apply_patch.ps1` / `revert_patch.ps1` | 应用/回退（sha256 校验；无需 git） |
| `deliver\rollback\src\*.cs` | 基线 3 文件原件（回退用） |
| `deliver\MANIFEST.json` / `sha256sums.txt` | 机读清单/全量校验 |
| `deliver\evidence\` | summary_all + summary_base、autosave state-info、关键日志摘录、toast/读档截图 |
| `tests\run_autosave_qa.ps1` | 一键复现/验收脚本（本目录下运行） |
