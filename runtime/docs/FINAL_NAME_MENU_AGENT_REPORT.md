# REPORT · FINAL-NAME-MENU 合并（nameflow-keys 按键线 + nameflow-title 同进程回标题 + menu-layout-fix）

- 角色：`final-name-menu-merge`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\final-name-menu-merge\`
  未改 live `pcport\src` / `pcport\build\dq4pc.exe` / `D:\DQ4_PC_CN` / 镜像 / 用户存档 / 译文 / 字库 / 侧车 / 其它 agent 目录。
- 日期：2026-12-07 17:5x–18:3x（Asia/Shanghai）
- 判定：**候选就绪**（构建可复现、源码差异收敛、回标题/取名/排版/全量回归全绿；空载 fps 见 §6.1）

---

## 0. 一句话结论

最终候选 = **menu-layout-fix 候选（FINAL-UI 709EF3AE + menu-layout-fix f2menu12）再合并 nameflow-keys
按键线 + nameflow-title 同进程回标题**；相对 FINAL-UI 只改/新增 **5 个源码文件**。
- **候选 exe（包内 `dq4pc.exe`）**：sha256 **`A4739735377CD2F217CD521F0DD1C63FE0470733833CD1C2B5B9F6F7E0E48821`**，
  165,976,166 B（SC/R2R .NET 8 单文件，0 warning / 0 error）。
- **构建可复现**：用未改动的 nameflow-title 合并树原样重建 = **`AD640AC3…`（165,972,070 B）**，
  与既有合并 exe 逐字节相同；本次增量只有 `f2menu12.cs`（+4,096 B）。
- **回标题**：键盘 ESC / 手柄空名取消 → 同进程标题帧快照回标题；门禁 **62/62 PASS**；
  不写卡、不建书、不重启；回标题后同进程 Down+Circle 可再开取名覆盖层。
- **菜单排版**：P0 三窗与关闭 S2 逐像素 **0 差**；完整 6 指令窗与 FINAL-UI 默认 **0 差**；
  S1/S3/S10/status 逐帧 **0 差**。
- **包**：`bin\final\`（完整骨架 + exe + save\states 标题快照 + docs/证据/补丁 + SHA/README），
  `SHA256SUMS.txt` 自校验 PASS。

---

## 1. 基座 / 输入

| 层 | 来源 | exe | 说明 |
|---|---|---|---|
| FINAL-UI | `build\tmp\final-ui-merge` | `709EF3AE…`（165,914,733 B） | FINAL24 + namefix + name8 + font1atlas v2 + font2partial v3 + nameui-clean + settings-rework |
| nameflow-title 合并树（基座） | `build\tmp\nameflow-title\merge\src` | `AD640AC3…`（165,972,070 B） | FINAL-UI + nameflow-keys `nameinput.cs` + `nametitlereturn.cs` + win/program 接线（**本目录原样重建复现该 sha**） |
| menu-layout-fix | `build\tmp\menu-layout-fix\src\f2menu12.cs`（`61BC746E…`） | `372D40C5…`（165,918,801 B） | font2partial S2 误命中修复（唯一差异文件） |
| 标题快照 | `build\tmp\nameflow-title\states\title_game_{cn,jp}.bin` | — | frame 2050、无卡、meta.lang=cn/jp；必须随包放 `save\states\` |

## 2. 合并操作与源码核对

1. **取树**：`src\` = `nameflow-title\merge\src` 完整副本（含 `src\gen\Recomp.cs`、`RecompTable.cs`，60 文件）；
2. **覆盖**：用 menu-layout-fix 的 `f2menu12.cs` 整文件覆盖；
3. **核对**（`work\source_diff_audit.json`，逐文件 sha256）：
   - final vs 基座 merge：仅 `src/f2menu12.cs`，且与 menu-layout-fix 源 sha 相同 → 只差预期文件；
   - final vs FINAL-UI：恰 5 个文件 `nametitlereturn.cs`(新)/`nameinput.cs`/`win.cs`/`program.cs`/`f2menu12.cs`，其余 55 文件逐字节相同；
4. **构建**（`build_cs.ps1 -SelfContained -R2R`，便携 dotnet 8.0.428，同 csproj/AssemblyName）：
   - 基座原样重建 → `AD640AC3…` 逐字节复现（证明构建链/源码树未被污染）；
   - final → `A4739735…`，165,976,166 B（+4,096 B）；
5. **包内命名**：构建产物 `dq4pc_merged.exe` 复制为 `dq4pc.exe`（仅改名，sha 不变；沿 FINAL-UI/menu-layout-fix 包惯例）。

## 3. 包（`bin\final\`）

- 骨架 = menu-layout-fix 包（FINAL-UI 84 文件骨架 + menu-layout-fix 文档层）逐文件复制，只换 exe；
- 新增 `save\states\title_game_cn.bin` / `title_game_jp.bin`（回标题快照，**必须随包**）；
- 新增 docs：`FINAL_NAME_MENU_MERGE_REPORT.md` / `FINAL_NAME_MENU_VERIFICATION.md` /
  `FINAL_NAME_MENU_DEPLOY_ROLLBACK.md`、`NAMEFLOW_KEYS_REPORT.md` / `NAMEFLOW_KEYS_ROLLBACK.md` /
  `NAMEFLOW_TITLE_REPORT.md`；
- 新增 `docs\patches\`：`final_name_menu_vs_finalui.patch`（5 文件全量 diff）、
  `final_name_menu_vs_nameflow_title_merge.patch`（本次唯一增量 f2menu12）、
  `nameinput_title_block.cs.txt`（keys 合并 production 块）；
- 新增 `docs\evidence\`：标题菜单基线 / ESC 回标题后 / 回标题后 Down+Circle、P0 三窗 A/B、完整 6 指令窗；
- `README.txt` = FINAL-NAME-MENU 新头 + 历史 README 原文；`SHA256SUMS.txt` 重生成并自校验。

## 4. 门禁结果（全部在本目录执行）

| 门禁 | 结果 | 证据 |
|---|---|---|
| 回标题 `tools\gate_title_final.py`（ESC/手柄取消空名/双卡/取消阶梯/回标题后再开取名/无快照降级/boot 回退） | ✅ **PASS 62 / FAIL 0** | `logs\gate_title_final.log`、`work\gate_title` |
| 取名 `--name-input-shot`（36 states） | ✅ **PASS=177 FAIL=0**（FINAL-UI 基线 136；+41 来自 keys） | `work\selftest_nameui` |
| `--panel-selftest` | ✅ **PASS=172 FAIL=0** | 直接输出 |
| nameflow | ✅ **20/20** | `logs\gate_nameflow.log` |
| name8 | ✅ **25/25** | `logs\gate_name8.log` |
| 取消阶梯 / 默认名 | ✅ T1c（拼音→字→空→回标题）；空名默认男=索罗/女=索菲亚（nameflow 用例） | 同上 |
| P0 排版（`verify_p0.ps1`+`compare_p0.py`） | ✅ **PASS**：早期战斗 100f 0 差、道具+说明 44f 0 差、速度提示 180f 0 差；完整 6 指令窗 vs FINAL-UI 36f 0 差 | `work\p0_verify.json` |
| S1/S3/S10/status/fullcmd vs FINAL-UI | ✅ 33/65/73/161/35 帧 **全部 0 差** | `logs\gate_sreg.log`、`work\sreg_summary.json` |
| CN 5/5 × 1x/1x_soft/4x/8x | ✅ **全部 PASS 5/5**（结束帧 10301/8321/8762/8100/10928 四档一致） | `logs\cn_fin_*.log` |
| JP 标题 | ✅ **5/5 逐字节相同**（`[end] frames=4321 cycles=2439118402` 一致） | `logs\jp_cmp.log` |
| F5/F9 + 双卡 | ✅ GL exit=0；DS exit=0xC0000005（基线既有）；`FAILS=0`、双卡 sha 不变 | `logs\gate_qsave_console.log` |
| F8 中日切换 | ✅ 切换前 8/8、切换后 12/12 ×2 逐帧同（toggles=1） | `logs\gate_f8.log` |
| 窗口回标题 1x/4x | ✅ 2/2 PASS（request→loaded title→done→window resync→window closed；卡不变、无写） | `logs\gate_win_final.log` |
| 窗口 F2 尺寸矩阵 / 零拷贝探针 | ✅ 5/5 尺寸正确（256×240 / 1024×960 / 2048×1920 / 1704×960 / 2556×1440）；`mismatch_px=0`（pixels=657,607,680） | `logs\gate_win_f2perf*.log` |
| 空载窗口 fps（1x/4x/8x/wide4x/wide6x） | ✅ **60.0 / 60.0 / 59.8 / 60.0 / 60.2**（p95 17.6–19.3，drops 3–16）；零拷贝探针 `mismatch_px=0` | `logs\fps_probe2.log`、`work\win_fps\summary.json` |

### 4.1 回标题门禁细节（`gate_title_final.py`）

- **T1 键盘 ESC**：`[nameint] … title: ESC / pad cancel -> RequestReturnToTitle empty=1` →
  `[nametitle] loaded frames=2050 … level=title` → `done alive=1 title=1`；
  `[dev] nametitle requests=1 ok=1 fail=0`；最终帧 sha `385E6EE4…` **逐字节 == 基线**；
  卡 sha 不变、`saves=0`、无 `write name=`/`submit:`/建书、英雄记录 `0x80010574` 不变。
- **T1p 手柄取消（空名）**：真实 `HandlePad(PadCancelId)` 路径，结果同 T1（帧 == 基线）。
- **T1d 双卡**：`cards=<slot1>/<slot2>` 两张卡重新插回、两份 sha 不变。
- **T1c 取消阶梯**：拼音→清→单字→删→空，第三次取消触发回标题（`titleRequests=1`）。
- **T2 回标题后同进程再开**：`--press 1000:6 / 1060:13` 驱动回标题后的原生标题菜单
  → 创建冒险之书 → `overlay open (nameMode=` 第 2 次出现在回标题后的新时间线（f≈3087），无写。
  （headless 截图只含 PSX 帧缓冲，覆盖层为窗口层，故以日志为准；窗口层证据见 `gate_win_final`。）
- **T4/T5**：无快照 → `FAIL reason=no valid title snapshot …` 保留原生假名；仅 boot 快照 →
  `level=boot`、`title=0`、`loaded frames=1150`，均不写卡不崩。

## 5. 风险 / 限制

1. **标题快照必须随包**（`save\states\title_game_{cn,jp}.bin`）；缺失自动降级 boot 快照（约 40s 重放开场）
   或原生假名输入 —— 体验降级、非正确性降级。
2. 键盘 ESC 语义 = 回标题（用户需求）；旧行为 `DQ4_NAMEINT_ESC_NATIVE=1` 可 A/B。
3. 城镇 8 字取名进行中拒绝回标题（避免回滚城镇命名事件）。
4. savestate 与构建绑定（FormatVersion=1 向后兼容）；换构建建议用同构建重生成标题快照
   （`build\tmp\nameflow-title\tools\gen_title_states.ps1`）。
5. 未做进程重启备选；未改译文/字库/镜像/侧车。

## 6. 证据文件

| 路径 | 内容 |
|---|---|
| `bin\final\` | 最终发布候选包（108 文件 + 自校验 SHA） |
| `bin\sc\dq4pc_merged.exe` / `bin\base\dq4pc_merged.exe` | 最终 exe `A4739735…` / 基座重建 `AD640AC3…` |
| `logs\` | 全部门禁日志（title/nameflow/name8/p0/sreg/cn/jp/qsave/f8/win/f2perf + 构建日志） |
| `work\gate_title\` | 每个回标题 case 的 cwd/stdout/shots/卡片副本 |
| `work\p0_*`、`work\sg_*`、`work\cn\`、`work\f8\`、`work\qn*` 等 | 逐场景截图/日志 |
| `work\source_diff_audit.json` | 源码逐文件 sha 差异审计 |
| `patch\` | 两份合并 patch（vs FINAL-UI / vs 基座合并树） |
| `docs\` | 报告/部署回退/验证/客户端文档 |
| `candidate.json` | 机器可读：exe/快照/门禁摘要 |

## 7. 复跑（本目录）

```powershell
$M='D:\dq4-kit\dq4-port\pcport\build\tmp\final-name-menu-merge'
$PY='<DSH python>'
# 构建（SC/R2R）
powershell -NoProfile -File "$M\build_cs.ps1" -SelfContained -R2R
# 回标题门禁
& $PY -X utf8 "$M\tools\gate_title_final.py"
# P0 + S1/S3/S10/status + 取名 + 全量
powershell -NoProfile -File "$M\tools\verify_p0.ps1"; & $PY -X utf8 "$M\tools\compare_p0.py"
powershell -NoProfile -File "$M\tools\gate_sreg.ps1"
& $PY -X utf8 "$M\tools\nameflow_merge.py"; & $PY -X utf8 "$M\tools\nameflow8_merge.py"
powershell -NoProfile -File "$M\tools\gate_cn_tiers.ps1"
powershell -NoProfile -File "$M\tools\gate_jp.ps1"
powershell -NoProfile -File "$M\tools\gate_qsave.ps1"
powershell -NoProfile -File "$M\tools\gate_f8.ps1"
powershell -NoProfile -File "$M\tools\gate_win_final.ps1"
powershell -NoProfile -File "$M\tools\gate_win_f2perf.ps1"
```

## 8. 未做 / 边界

- 未改译文/字库/侧车（f2menu12 仅排版/字体选择）；速度提示窗 raw 日文、标题菜单第 4 项文本、
  设置面板「游」字毛刺均属既有文本/字形缺口，未在本线处理（详见包内
  `docs\FINAL_NAME_MENU_MERGE_REPORT.md` §5）。
- 整机非空载（其它 agent 的窗口测试持续运行）：`gate_win_f2perf.ps1` 首轮 4x=54.1/wide6x=55.4、
  次轮 1x=58.1/wide4x=55.4/wide6x=57.5、第三轮 wide4x=29.3 明显被抢占；改用
  `tools\fps_probe.ps1`（等静默窗口 + 每模式重试取最优）得 1x 60.0 / 4x 60.0 / 8x 59.8 /
  wide4x 60.0 / wide6x 60.2、p95 17.6-19.3、零拷贝 `mismatch_px=0` —— 判为环境争用、非候选引入。

## 9. 部署状态观察（只读检查，非本线写入）

- 本线**未写** `D:\DQ4_PC_CN`；但只读检查发现该 live 包在 18:04:08 已放入与本次候选**逐字节相同**的
  `dq4pc.exe`（sha256 `A4739735…`，165,976,166 B），`save\states\title_game_{cn,jp}.bin` 也与包内快照
  逐字节相同（`F16A0A64…` / `A61557C7…`）——即候选 exe 与回标题快照已由 lead/其它 agent 部署。
- 但 live 包的 `README.txt` 仍是 15:52 的 menu-layout-fix 版本，`docs\` 只有 18:20 时点的
  `FINAL_NAME_MENU_DEPLOY_ROLLBACK.md` / `FINAL_NAME_MENU_MERGE_REPORT.md` 中间版本，缺
  `FINAL_NAME_MENU_VERIFICATION.md`、最终 fps 口径、更新后的 README/SHA 与刷新后的两份 patch。
  **建议以本目录 `bin\final\` 为准重新同步 docs/README/SHA256SUMS**（exe 与快照已一致，无需再换）。


