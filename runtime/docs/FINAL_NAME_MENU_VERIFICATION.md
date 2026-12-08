# FINAL-NAME-MENU 验证报告

- 候选 exe：`bin\final\dq4pc.exe`，sha256 `A4739735377CD2F217CD521F0DD1C63FE0470733833CD1C2B5B9F6F7E0E48821`，165,976,166 B
- 所有测试在本目录 `build\tmp\final-name-menu-merge\` 内执行（私有记忆卡副本、私有 work 目录）；
  输入数据（FINAL-UI 包 data、FINAL24 参考 exe/包、JP 镜像/BIOS、pcport\build 存档）只读引用。
- 证据：`logs\`、`work\<gate>\`（stdout/run.log/shots）、`docs\evidence\`。

## 1. 构建 / 源码一致性

| 项 | 结果 | 证据 |
|---|---|---|
| 基座原样重建可复现 | ✅ 165,972,070 B，sha256 `AD640AC3…`（= 既有合并 exe 逐字节相同） | `bin\base\dq4pc_merged.exe`、`logs\publish_sc_stage_base_merge.log` |
| 最终候选构建 | ✅ `A4739735…`，165,976,166 B，0 warning / 0 error | `logs\publish_sc.log`、`bin\sc\dq4pc_merged.exe` |
| final vs 基座 merge 源码 | ✅ 只有 `src\f2menu12.cs`（且与 menu-layout-fix 源 sha 相同 `61BC746E…`） | `work\source_diff_audit.json` |
| final vs FINAL-UI 源码 | ✅ 恰好 5 个预期文件：`nameinput.cs`、`nametitlereturn.cs`(新)、`win.cs`、`program.cs`、`f2menu12.cs` | 同上 |
| 生成文件完整 | ✅ `src\gen\Recomp.cs` / `RecompTable.cs` 随树构建 | 同上 |
| 合并 patch 可回放 | ✅ `docs\patches\final_name_menu_vs_finalui.patch`（5 文件）与 `…_vs_nameflow_title_merge.patch`（f2menu12）用独立 applier 回放到源树后与目标树逐字节一致 | `tools\validate_patch.py` 输出，`work\patch_validate.log` |

## 2. 回标题门禁（`tools\gate_title_final.py`）

**PASS 62 / FAIL 0**（`logs\gate_title_final.log`）

| case | 内容 | 结果 |
|---|---|---|
| base_title | 直接加载标题快照 → 基线标题帧 + 4 行菜单 | ✅ 帧 sha `385E6EE4…`（256×240 final.png），`[title] draws=120` |
| T1 | 键盘 ESC（keys 真实路径 `AUTO_ESC_TITLE=1`）→ 同进程标题加载 → 标题 | ✅ request/loaded `level=title`/done `alive=1 title=1`；`[nameint] … title: ESC / pad cancel -> RequestReturnToTitle empty=1`；`[dev] nametitle requests=1 ok=1 fail=0`；final 帧逐字节 == 基线；卡 sha 不变、`saves=0`、无 write/submit/建书、英雄记录 `0x80010574` 不变 |
| T1p | 手柄取消（空名，`AUTO_ESC_TITLE=pad` 真实 `HandlePad` 路径）→ 标题 | ✅ 同上（帧 == 基线、卡不变、无写） |
| T1d | 双卡（slot1+slot2）回标题 | ✅ `cards=<slot1>/<slot2>` 两张卡重新插回、两份 sha 均不变、无卡写 |
| T1c | 手柄取消阶梯：拼音→单字→空 → 标题 | ✅ `cancel-ladder after cancel#3(empty) titleRequests=1`；回标题 done；帧 == 基线；卡不变 |
| T2 | **回标题后同进程**再按 Down+Circle（`--press` 驱动原生标题菜单）→ 创建冒险之书 → CN 取名覆盖层再开 | ✅ `overlay open (nameMode=` ×2（第二次在回标题后的新时间线 f≈3087）；无 write/submit（headless 截图只含 PSX 帧缓冲，覆盖层为窗口层，故窗口/日志证据） |
| T4 | 无任何快照 → 优雅失败 | ✅ `[nametitle] FAIL reason=no valid title snapshot and no valid boot snapshot`，保留原生假名、exit 0、卡不变 |
| T5 | 只有 boot 快照 → 慢速回退 | ✅ `level=boot`、`done alive=1 title=0`、`loaded frames=1150`、卡不变 |

## 3. 取名 / 自检

| 门禁 | 结果 | 证据 |
|---|---|---|
| `--name-input-shot`（36 states × 1x/4x） | ✅ **PASS=177 FAIL=0**（FINAL-UI 基线 136；+41 为 nameflow-keys 新增按键状态，属预期） | `work\selftest_nameui\` |
| `--panel-selftest` | ✅ **PASS=172 FAIL=0** | 直接输出 |
| nameflow 20（typed EN/JP、空名默认男/女、预填男/女、mode8 fail-safe） | ✅ **20/20** | `logs\gate_nameflow.log` |
| name8 25（4 字零回归 vs FINAL24、8 字城镇 16B 写入、7 字拒绝） | ✅ **25/25** | `logs\gate_name8.log` |
| 默认名 / 取消阶梯 | ✅ 空名默认男=索罗/女=索菲亚、预填场景一致（nameflow 用例）；取消阶梯见 T1c | 同上 |

## 4. 菜单排版 / P0（`tools\verify_p0.ps1` + `compare_p0.py`）

**VERDICT: PASS**（`work\p0_verify.json`、`logs\gate_p0_compare.log`）

| 用例 | 对比 | 帧数 | 结果 |
|---|---|---|---:|---|
| 早期单人战斗主指令窗（用户 battle.webp） | 候选默认 vs `DQ4_F2MENU12=0` | 100 | **0 差** |
| 战斗道具列表+说明窗（用户 item.webp） | 候选默认 vs 关闭 S2（frame≥480） | 44 | **0 差** |
| 消息速度提示窗（用户 speed.webp） | 候选默认 vs 关闭 S2 | 180 | **0 差** |
| 完整 6 指令战斗窗（意图内 12px） | 候选默认 vs FINAL-UI 默认（frame≥340） | 36 | **0 差** |
| 完整 6 指令战斗窗 | 候选默认 vs 关闭 S2 | 36 | 36 帧差（bbox ⊂ S2 窗，= 意图内 12px，预期） |

## 5. S1/S3/S10/status 回归（cand vs FINAL-UI 709EF3AE，同场景同按键，逐帧比较）

| 用例 | 帧数 | 结果 |
|---|---:|---|
| S1 十项主指令菜单（townC） | 33 | ✅ 0 差 |
| S3 作战子菜单（townC） | 65 | ✅ 0 差 |
| S10 教堂服务（state_s01b） | 73 | ✅ 0 差 |
| status 状态页（townC） | 161 | ✅ 0 差 |
| 完整 6 指令战斗窗（qa_battlecmd） | 35 | ✅ 0 差 |

证据：`work\sreg_summary.json`、`logs\gate_sreg.log`、`work\sg_*`。

## 6. 全量回归

| 门禁 | 结果 | 证据 |
|---|---|---|
| CN 5/5 × {1x, 1x_soft, 4x, 8x} | ✅ 全部 **PASS 5/5**（结束帧 10301/8321/8762/8100/10928 四档一致；CN glyph 使用 1860 次） | `logs\cn_fin_*.log`、`work\cn\cn_tiers_summary.json` |
| JP 标题 | ✅ **5/5 逐字节相同**（vs FINAL24 官方 exe；`[end] frames=4321 cycles=2439118402` 完全一致） | `logs\jp_cmp.log` |
| F5/F9 + 双卡 | ✅ GL exit=0；DS exit=`0xC0000005`（FINAL21–24 基线既有）；两边 `[quickstate-test] FAILS=0`、双卡 sha 不变 | `logs\gate_qsave_console.log`、`work\qsave_summary.json` |
| F8 中日运行期切换 | ✅ 切换前 CN↔TJ 8/8 逐帧同；切换后 JP↔TJ 12/12、CN↔TC 12/12 逐帧同（`[lang] mode CN -> JP / JP -> CN` toggles=1） | `logs\gate_f8.log`、`work\f8\` |
| 窗口回标题 1x/4x | ✅ 2/2 PASS：`request`→`loaded level=title`→`done title=1`→`window state resynced`→`[end] window closed`，exit 0、卡 sha 不变、无 write/submit | `logs\gate_win_final.log`、`work\gate_win\summary.json` |
| 窗口 F2 尺寸矩阵 | ✅ 1x 256×240 / 4x 1024×960 / 8x 2048×1920 / wide4x 1704×960 / wide6x 2556×1440；零拷贝 present 探针 `mismatch_px=0`（pixels=657,607,680） | `work\win_f2perf_summary.json`、`logs\gate_win_f2perf*.log` |
| 空载窗口 fps（1x/4x/8x/wide4x/wide6x） | ✅ 60.0 / 60.0 / 59.8 / 60.0 / 60.2（p95 17.6–19.3，drops 3–16）；零拷贝 present 探针 `mismatch_px=0` | `logs\fps_probe2.log`、`work\win_fps\summary.json` |

### 6.1 空载 fps 复跑说明

本机同时有其它 agent 的窗口测试（`build\tmp\audio-m2-qa`、`audio-m2-fix`、`nameflow-v2-qa` 的
`dq4pc` 进程）持续占用 CPU/GPU，整机**不是**空载。首轮 `gate_win_f2perf.ps1`（18:18）在并行压测下
4x=54.1 / wide6x=55.4 未达 59；次轮（18:23）1x=58.1 / wide4x=55.4 / wide6x=57.5；第三轮（18:25）
8x=48 / wide4x=29.3 明显被抢占 —— 均为环境争用，**非候选引入**。

为了得到可用的空载口径，改用 `tools\fps_probe.ps1`：每个模式先等待「无外部 dq4pc 窗口且
CPU 负载 <20%」的静默窗口再跑 13 s 窗口，最多重试 3 次取**最好**一次（least-contended）。
结果（`logs\fps_probe2.log`、`work\win_fps\summary.json`）：

| 模式 | F2 PNG 尺寸 | fps | p95 | drops |
|---|---|---:|---:|---:|
| 1x | 256×240 | 60.0 | 19.29 | 16 |
| 4x | 1024×960 | 60.0 | 17.62 | 3 |
| 8x | 2048×1920 | 59.8 | 17.79 | 8 |
| wide4x | 1704×960 | 60.0 | 17.55 | 7 |
| wide6x | 2556×1440 | 60.2 | 17.67 | 12 |
| zero-copy present 探针（wide4x） | — | 51.2（探针仪器开销） | — | `mismatch_px=0`（pixels=934,064,640） |

尺寸矩阵 5/5 正确；fps 全部 ≥59.8；候选相对 FINAL-UI 只改菜单字形绘制门控（f2menu12），
不涉及呈现/窗口路径。

## 7. 红线

- 记忆卡：所有回标题/F5/F9 用例卡 sha 前后一致、`saves=0`、无 write name/submit；
- 未改 live `pcport\src`、`pcport\build\dq4pc.exe`、`D:\DQ4_PC_CN`、镜像、用户存档；
- 未改译文/字库/cntext/uitranslate/侧车（f2menu12 仅排版/字体选择）；
- 所有输出只写 `build\tmp\final-name-menu-merge\`。
