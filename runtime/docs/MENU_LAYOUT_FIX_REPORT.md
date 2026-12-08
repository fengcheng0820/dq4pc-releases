# MENU-LAYOUT-FIX 报告（font2 S2 误命中修复）· 候选交付

- 角色：`menu-layout-fix`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\menu-layout-fix\`
  未改 live `pcport\src` / `pcport\build\dq4pc.exe` / `D:\DQ4_PC_CN` / 镜像 / 存档 / 字库 / 侧车 / 其它 agent 目录。
- 基线：`build\tmp\final-ui-merge`（D exe `709EF3AE…`，165,914,733 B）
- 日期：2026-12-07 17:00–18:0x（Asia/Shanghai）

## 0. 结论

| 项 | 结果 |
|---|---|
| **候选 exe** | `bin\final\dq4pc.exe` **sha256 `372D40C5FCE84506507AA6EBC065A70AD70369BAD87EC02485FD14C88CF4C9EE`**，165,918,801 B（SC/R2R .NET8） |
| 源码差异 | 相对 final-ui-merge 只改 **`src\f2menu12.cs`** 1 个文件（patch：`docs\patches\menu_layout_fix_vs_finalui.patch`，9 hunk） |
| P0 修复 | 战斗道具/装备列表+说明窗、早期单人战斗主指令窗、消息速度提示窗 **全部与关闭 S2 / FINAL24 8px 逐像素一致**；意图内 6 指令战斗窗 12px **逐像素保持不变** |
| 回退 | `DQ4_F2MENU12=0`=全关；`DQ4_F2MENU12_WINS=S1,S3,S10`=S2 回 8px（battle/item/speed 三窗实测与全关 0 差） |
| 门禁 | CN 5/5×4 档、font2 参考 1288/1288、menu townC 321/321、panel 172/0、nameui 136/0、nameflow 20/20、name8 25/25、ESC 9/9、F5/F9+双卡 FAILS=0、JP title 5/5、1x/4x/8x/宽屏尺寸矩阵 5/5 全 PASS（窗口 fps 见 §5 环境说明） |

## 1. 根因（menu-layout-audit 确认 + 本线逐字取证）

font2partial 的 S2 白名单只按「窗口原点 (8,152) + sprite 矩形」判定，而战斗里**至少 4 个不同窗口共用该原点**：

| # | 窗口 | 窗口描述符身份（`[0x800E9568]`） | 期望 | D 现状 |
|---|---|---|---|---|
| 1 | 完整 6 指令战斗窗（名字行 + 2 列×3 行） | d0 高 16 位 `0x0001`，96×72（ui-1636 实测 94×70） | 12px | 12px（正常） |
| 2 | 早期单人战斗主指令窗（战斗/逃跑，单列） | d0hi=1，**64**×72 | 8px | 被切 12px 且 headfix 左移 16px → 战斗压左边框、光标压字 |
| 3 | 战斗道具/装备/咒文列表 + 说明窗 | d0hi=**2**，**198~200**×72 | 8px | 铜剑 12px / E 皮甲 8px 混排，说明行半截变宽 |
| 4 | 消息速度提示窗（消息/速度/变更/是） | d0hi=1，**58~64**×70~72，行首全角空格 | 8px | 消息左移、速度/变更右移、行首缩进错位 |

另 S2 名字行居中修正（headfix）此前对**所有** y≤165 的行生效，把 2/3 两个窗口的顶行误判为“居中名字行”。

## 2. 修复实现（`src\f2menu12.cs`，仅排版/字体选择，不改译文/字库/侧车）

1. **窗口身份门控**：在 0x80087604 sprite 提交点读取渲染器已载入的窗口描述符
   `[0x800E9568]` 的 d0 高 16 位、`[0x800E9584]/[0x800E9588]`（=描述符 +0x1c/+0x1e 的宽高副本）。
   S2 追加：**d0 高 16 位 = 0x0001、宽 88..120、高 70..72、地图 0x6C**。
   → 排除 64×72（早期主指令窗）、58~64×70~72（速度提示窗）、198~200×72（道具列表+说明）、128×40（敌列表）、48×64（队伍窗）。
2. **内容门控**：命中 S2 的窗内本帧若出现 sprite x<24 的字符（速度提示窗行首全角空格 x=16）→ 该窗**整帧**不切 12px。
3. **名字行居中修正**：只对「顶行 y≤165 且 x≥40」（真正居中的角色名）生效；命令列（x=24/64）不再被左移。
4. S1/S3/S10 的判定与 12px 输出**完全没有改动**。

## 3. P0 三用例 + 意图窗 A/B（`work\p0_verify.json`，工具 `tools\verify_p0.ps1`/`tools\compare_p0.py`）

复现配方沿用 ui-1636-diag/repro_all（state_battle1 → 遇敌 → 各窗口），1x 256×240 逐帧 PNG 比对：

| 用例 | 对比 | 帧数 | 结果 |
|---|---|---:|---|
| 早期战斗主指令窗（用户 battle.webp） | 候选默认 vs 关闭 S2 | 100 | **0 差** |
| 战斗道具列表+说明（用户 item.webp） | 候选默认 vs 关闭 S2 | 44（道具窗相位） | **0 差** |
| 消息速度提示窗（用户 speed.webp） | 候选默认 vs 关闭 S2 | 180 | **0 差** |
| 完整 6 指令战斗窗（意图内 12px） | 候选默认 vs final-ui 默认 | 36 | **0 差**（12px 保持） |
| 完整 6 指令战斗窗 | 候选默认 vs 关闭 S2 | 36 | 36 帧不同（=意图内 12px 差异） |

**env A/B 确认**（state_battle1 配方，1x 逐帧；对照=同 exe `DQ4_F2MENU12=0`）：

| env | 早期战斗窗 | 战斗道具/说明窗 | 速度提示窗 | 完整 6 指令窗 |
|---|---|---|---|---|
| `DQ4_F2MENU12=0` | 基线 | 基线 | 基线 | 8px（基线） |
| `DQ4_F2MENU12_WINS=none` | **0 差** | **0 差** | **0 差** | 8px |
| `DQ4_F2MENU12_WINS=S2`（仅 S2） | **0 差**（几何排除） | 道具窗相位 **0 差**（frame≥480） | **0 差**（内容门控） | 12px（意图内） |
| 默认（S1/S2/S3/S10） | **0 差** | 道具窗相位 **0 差** | **0 差** | 12px（`cand vs finalui` 0 差） |

**audit 精确配方复测**（详见 `docs\evidence\audit_cases.md`）：


| audit 用例 | 对比 | 结果 |
|---|---|---|
| `battle_cmd`（完整 6 指令窗） | 候选默认 vs final-ui 默认 | **0 差** |
| `battle_cmd` | 候选默认 vs 关闭 S2 | 32 帧差，bbox=(25,156,87,215) ⊂ S2 窗（意图内 12px） |
| `battle_item`（战斗道具/装备列表+说明） | 候选默认 vs 关闭 S2 | 仅 frame10–35 差（=S2 指令窗相位）；**道具窗相位 frame≥40：0 差** |

证据图（`shots\`，左=D 现状 / 右=候选）：

- `ev_battle_before_after.png`：战斗 12px→原生 8px，光标 ▶ 恢复可见、两行 left=24
- `ev_battleitem_before_after.png`：道具窗恢复全 8px，E 标记/光标/名字/说明行原生对齐
- `ev_speed_before_after.png`：速度提示窗三行 left=24，光标不压字
- `ev_fullcmd_12px.png`：意图内 6 指令窗 12px 完好（莱安居中 + 2 列×3 行）
- `ev_ds4x_battle.png` / `ev_ds4x_item.png`：DS 真 4x scanout 下同样修复有效（1024×960）

## 4. 门禁（全部在本目录执行；exe=候选）

| 门禁 | 结果 | 证据 |
|---|---|---|
| font2 参考帧 | ✅ **1288/1288 diff=0**；outside_frames=0（9 场景）；布局指标 Δ0.0/右余 14/14/30/22/15 不变 | `work\f2_analysis.md`、`logs\gate_f2menu*` |
| S1/S3/S10 回归 | ✅ status 页 60 帧 / 10 项主菜单 32 帧，候选 vs final-ui 默认 **0 差** | `work\rg_*` |
| CN 5/5 | ✅ **PASS 5/5 × 1x / 1x_soft / 4x / 8x**（exit=0，全场景 PASS） | `logs\cn_*.log`、`work\cn\` |
| menu townC 强度窗 | ✅ 321/321 区域一致；outside_S1=0；`F2MENU12=0` 回退 321/321 0 差；首帧一致 | `work\menu_analysis.md` |
| `--panel-selftest` | ✅ PASS=172 FAIL=0 | 直接运行输出 |
| `--name-input-shot` | ✅ PASS=136 FAIL=0 | `work\selftest_nameui` |
| nameflow | ✅ 20/20 | 运行输出 |
| name8 / nameflow8 | ✅ 25/25 | 运行输出 |
| ESC | ✅ 9/9 | 运行输出 |
| F5/F9 + 双卡 | ✅ GL exit=0；DS exit=0xC0000005（FINAL21–24 基线既有）；两边 **FAILS=0**、双卡 sha 不变 | `logs\qsave*` |
| JP 标题 | ✅ FINAL24/cand 5/5 逐字节相同 | `logs\jp*` |
| 窗口 F2 尺寸矩阵 | ✅ 1x 256×240 / 4x 1024×960 / 8x 2048×1920 / wide4x 1704×960 / wide6x 2556×1440；零拷贝探针 **mismatch_px=0** | `work\win_f2perf_summary.json` |
| 窗口 fps | ⚠ 环境争用下 1x=58.7/8x=60/wide4x=58.6（阈值 59；同一 gate 在 final-ui 时 60/60.2），p95 22–29 vs 18 → **非候选引入**（本线仅改菜单绘制门控，窗口 gate 场景的 S1 行为与 final-ui 相同） | `logs\win_f2perf*` |

## 5. 回退语义

| env | 行为 |
|---|---|
| 不设置 | 默认：S1/S2/S3/S10（S2 带几何+内容门控） |
| `DQ4_F2MENU12=0` | 全关，逐像素回 FINAL24 8px 基线（font2 门禁 1288 帧 0 差） |
| `DQ4_F2MENU12_WINS=S1,S3,S10` | **稳妥回退**：S2 回 8px；已实测 battle/item/speed 三窗与全关 0 差，S1/S3/S10 保持 12px |
| `DQ4_F2MENU12_WINS=none` | 全部 8px |

## 6. 文本线接口（本线不做，仅供后续）

速度提示窗是**固定排版静态串**，本线只恢复原生对齐，不改译文：

- 记录 `48B067AB`：`　消息<FF02>　速度<FF02>　变更`（行首是全角空格 U+3000，代码 0xE048，用于缩进）
- 记录 `48B06799`：`　是`
- 记录 `48C07BB1`：`显示速度`（标题）
- `はやい` / `おそい` **不在 cntext 侧车**（纯日文静态串，需文本线定位/补译）
- 译文若调整，请保证“行首全角空格缩进”约定或同步调整固定排版块坐标，否则左对齐会变化。

另（audit 发现，非排版）：标题菜单 CN 重绘后 3 行，JP 原版第 4 项 `せっていをかえる` 在 CN 缺失——内容/菜单项问题，需 lead/文本线决策，本线未动。

## 7. 复跑

```powershell
$W='D:\dq4-kit\dq4-port\pcport\build\tmp\menu-layout-fix'
# 构建（SC/R2R）
powershell -NoProfile -File "$W\build_cs.ps1" -SelfContained -R2R
# P0 三用例 + 意图窗 A/B
powershell -NoProfile -File "$W\tools\verify_p0.ps1"
& 'C:\...\python.exe' -X utf8 "$W\tools\compare_p0.py"
# font2 门禁
powershell -NoProfile -File "$W\tools\gate_f2menu.ps1"; & python -X utf8 "$W\tools\f2_analyze.py"
# 其它门禁
powershell -NoProfile -File "$W\tools\gate_cn_tiers.ps1"
powershell -NoProfile -File "$W\tools\gate_menu_townc.ps1"
powershell -NoProfile -File "$W\tools\gate_qsave.ps1"
powershell -NoProfile -File "$W\tools\gate_jp.ps1"
python "$W\tools\nameflow_merge.py"; python "$W\tools\nameflow8_merge.py"; python "$W\tools\esc_check.py"
```
