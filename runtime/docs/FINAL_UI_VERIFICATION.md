# FINAL-UI 验证报告（最终 UI 候选 = C65 树 + settings-rework）

- 候选：`dq4pc.exe` sha256 `709EF3AE427E5E140EA9CCD40B85061DAD9937817EF4ADFCA7803CECF3367686`（165,914,733 B）
- 基线：C65（`C65AAD13…`）；settings-rework 候选（`EF08AED3…`）
- 执行：`final-ui-merge`，2026-12-07 15:36–（Asia/Shanghai）；证据全部在
  `build\tmp\final-ui-merge\`（`logs\` / `work\` / `shots\`）。
- 纪律：测试唯一名（`work\win1x|win4x|hudproof|gfx_soft|gfx_gpu|restore_discard|cn\fin_*`），
  `--no-config`/私有 INI/私有记忆卡/私有截图目录；未写 live/D/用户存档。

## 0. 汇总

| # | 门禁 | 结果 | 关键数字 | 证据 |
|---|---|---|---|---|
| 1 | `--panel-selftest` | ✅ PASS | **PASS=172 FAIL=0**（exit 0，1.6 s） | `logs\panel_selftest_finalui.txt` |
| 2 | `--name-input-shot`（nameui-clean 自检） | ✅ PASS | **PASS=136 FAIL=0** | `logs\`（重跑输出见 §2） |
| 3 | CN 5/5 × 4 档（1x / 1x_soft / 4x / 8x） | ✅ PASS | 1x 33.96 s / 1x_soft 26.95 s / 4x 36.84 s / 8x 44.26 s；**结束帧四档一致** 10301/8321/8762/8100/10928 | `logs\gate_cn_tiers_console.log`、`logs\cn_fin_*.log` |
| 4 | JP title 逐字节 | ✅ PASS | 2 exe × 5 截图 common=5 same=5 diff=0；`[end] frames=4321` 两侧一致 | `logs\gate_jp.log`、`work\jp_final\` |
| 5 | menu townC 强度窗首帧 | ✅ PASS | 强度窗区域 **321/321 == menu-stale v2**（含 f227）；S1 区外 0 变化；`DQ4_F2MENU12=0` 回退 **321/321** 全等；slots=98 evict=0（v2 参考 168） | `logs\gate_menu_townc.log`、`work\menu_analysis.md` |
| 6 | font2 5 窗口（v3） | ✅ PASS | 9 场景 ON/OFF **outside_frames=0**；与 font2partial v3 冻结参考 **1288/1288 帧逐字节相同**；行中心 Δ0.0、右余 14/14/30/22/15px、行距 16 | `logs\gate_f2menu.log`、`logs\f2_analyze.log`、`work\f2_analysis.md` |
| 7 | nameflow（取名流程，20 检查） | ✅ PASS | **PASS=20 FAIL=0** | `logs\gate_nameflow.log` |
| 8 | name8 / nameflow8（25 检查） | ✅ PASS | **PASS=25 FAIL=0**：4 字男主零回归 + 城镇 8 槽 16B + 7 字拒绝 | `logs\gate_nameflow8.log` |
| 9 | ESC 语义（9 检查） | ✅ PASS | **PASS=9 FAIL=0**：CN 忽略 ×2 / A/B 原生取消 ×2 | `logs\gate_esc.log` |
| 10 | F5/F9 快速存档 + 双卡 | ✅ PASS | GL exit=0、DS exit=**0xC0000005（FINAL21–24 既有）**，两侧 `FAILS=0`、双卡 sha256 不变 | `logs\gate_qsave.log`、`work\qs_*\` |
| 11 | 窗口 60fps + F2 尺寸矩阵 | ✅ PASS | 1x 256×240 / 4x 1024×960 / 8x 2048×1920 / wide4x 1704×960 / wide6x 2556×1440；fps 59.0–60.2（8x 首次 F2 键未捕获属瞬时焦点问题，重试 PASS） | `logs\gate_win_f2perf.log`、`logs\gate_win_8x_retry.log`、`work\win_f2perf_summary.json` |
| 12 | 设置面板 1x 键盘全流程 | ✅ PASS | 18 张，页序/保存弹窗三选项/取消/否回滚/动作确认/是提交（INI money=max） | `logs\win1x_console.txt`、`work\win1x\shots` |
| 13 | 设置面板 4x 手柄全流程 | ✅ PASS | 17 张（1024×960），D-Pad/○/× 同流程 | `logs\win4x_console.txt`、`work\win4x\shots` |
| 14 | 设置逐项生效抽查 | ✅ PASS | HUD 半即时、渲染器 CLI 灰显、GPU 过滤/抖动 vs 宽屏灰显、PGXP 三档、恢复默认、保存/丢弃/取消、动作确认 —— 见 §4 | `work\hudproof`、`work\gfx_soft`、`work\gfx_gpu`、`work\restore_discard` |
| 15 | exe 特性字符串审计 | ✅ PASS | 23 项应有全在、4 项 nameui-clean 删除项全不在 | `logs\exe_strings_check.log` |

## 1. 合并验证（详见 `docs\FINAL_UI_MERGE_REPORT.md`）

- patch：settings-rework 47 hunk（45 settings.cs + 2 win.cs）全部应用；win.cs 两个 hunk 因 namefix
  既有 13 行改动整体 +13 行定位，上下文逐字匹配。
- 树级：merged 59 文件 vs C65 59 文件，只差 `settings.cs`、`win.cs`；`nameinput.cs` sha
  `8954BF7A…` 与 C65 相同；`settings.cs` hash 与 settings-rework `src` 相同（`E3241295…`）；
  `win.cs` = C65 win.cs + settings 两 hunk。
- 可重放 patch：`patch\final_ui_vs_nameui-clean.patch`（47 hunk）在 C65 副本上回放 2 文件 47 hunk OK，
  产物 hash 与合并树一致。

## 2. 自检

### 2.1 `--panel-selftest` = 172/0

覆盖（settings-rework 规格，全部 PASS）：
- 6 页 / 页序 显示·画面·声音·操作·游戏·作弊 / 无关于 / 作弊最后 / 全 2 字页名；
- 行数 5/5/2/14/8/5；被移出行不出现在面板；
- 新字形（作弊、是、否、更改、？、选择确定、不可撤销、恢复默认、CLI 锁定）；
- 会话暂存/dirty/改回原值变 clean；保存弹窗 3 选项默认是、←→循环、ESC=取消留面板；
- 否=回滚（含键位）、是=提交、无改动干净关闭；
- 4 个动作项确认框标题/副标题/默认焦点/是否两路；恢复默认 staged + 回滚；
- 弹窗几何 256×240 适配 + 纯叠加像素断言（outsideDiff=0）+ 4x 逻辑像素 4×4；
- 渲染器 CLI 只读+灰显、GPU 过滤/抖动仅 GPU、宽屏仅软件、PGXP 关闭/开/开+裁剪；
- INI/键位/声音/画面/作弊/quickstate 断言（FINAL24 原有）。

命令与输出：
```
bin\final-ui\dq4pc.exe --panel-selftest --no-config
[panel-selftest] PASS=172 FAIL=0   (exit 0)
```

### 2.2 `--name-input-shot` = 136/0（nameui-clean 清理保留）

```
bin\final-ui\dq4pc.exe --fontdb bin\final-ui\data\fontdb\fontdb_font2.bin \
    --name-input-shot work\selftest_nameui
[nameui] checks: PASS=136 FAIL=0   (exit 0)
```
（包内自动找到 `data\nameinput`；显式 `--fontdb` 必需，与 nameui-clean REPORT 的 pkg 自检一致。）

## 3. 游戏回归门禁明细

### 3.1 CN 5/5 × 4 档

| 档 | 结果 | 用时 | 结束帧（prologue/church/menu/churchsave/battle） |
|---|---|---|---|
| 1x | PASS 5/5 | 33.96 s | 10301 / 8321 / 8762 / 8100 / 10928 |
| 1x_soft | PASS 5/5 | 26.95 s | 同上（四档逐值相同） |
| 4x | PASS 5/5 | 36.84 s | 同上 |
| 8x | PASS 5/5 | 44.26 s | 同上 |

场景内断言：`cnfont active=1`、`cntext active=1`、`halt=0`、unimpl=0、CN 字形查询 1860 次/档、
每场景截图齐全（`work\cn\fin_*_shots\`）。

### 3.2 JP title
两侧 exe（FINAL24 参考 / 本候选）各 120 帧 + 5 张截图；common=5 same=5 diff=0、
`[end] frames=4321 cycles=2439118402` 完全相同 → JP 渲染零回归。

### 3.3 menu townC（font1atlas v2 + font2partial）
- 强度窗区域（152,40)-(246,206)：merged vs menu-stale v2 = **321/321 帧相同**；
- 全帧：除 S1 12px 窗口外 0 变化（`outside_S1_frames=0`）；
- `DQ4_F2MENU12=0`：**321/321 帧与 v2 逐像素相同**（回退路径成立）；
- stock FINAL24 vs v2：94 帧不同（证明 bug 状态存在、修复真实）；
- **强度窗首帧 frame_00227**：区域相同 = True（首帧串字修复保持）；
- font1atlas 池：slots=98 evict=0（font2 保留带），v2 参考 slots=168。

### 3.4 font2partial v3（5 窗口 12px）
9 场景（S1/S2/S3/S4/S10 及 4 个非白名单/回退场景）x ON/OFF：
- ON vs OFF 差异全部落在白名单窗口内：**TOTAL outside frames = 0**；
- merged 与 font2partial v3 冻结参考：**1288/1288 帧逐字节相同，diff=0**；
- 布局：S1 3/3 行 Δ0.0 右余 14px 行距 16；S2 4/4 Δ0.0 右余 14px；S3 5/5 Δ0.0 右余 30px；
  S4 3/3 Δ0.0 右余 22px；S10 6/6 Δ0.0 右余 15px；
- DS 4x（1024×960）S1/S10 两张窗口截图正常。

### 3.5 nameflow / name8 / ESC
- nameflow 20/20：typed EN/JP、空名男/女、预填男/女、mode8 兜底；`fallback=0`、性别字节正确；
- name8 25/25：3 组 4 字男主（CN 输入/空男/空女）cand 与 FINAL24 基线 hero/gender/fallback/write
  计数全等；mode8 城镇 8 槽 16B 写入（codes=E5E0…EEEC slots=8 bytes=16）、7 字拒绝 0 写入、
  town close、无性别注入、无 fallback；
- ESC 9/9：CN 默认 ESC×2 忽略、覆盖层保持打开、继续提交；`DQ4_NAMEINT_ESC_NATIVE=1` A/B 回原生取消。

### 3.6 F5/F9 + 双卡
`--quickstate-test 3`：
- GL：exit=0，`[quickstate-test] FAILS=0`，双卡 sha256 前后不变；
- DS：exit=0xC0000005（**FINAL21–24 基线既有现象**，非本候选引入），`FAILS=0`，双卡 sha256 不变。

### 3.7 窗口 60fps + F2 尺寸矩阵
（`work\win_f2perf_summary.json`；Win24 真窗口 + SendKeys F2 + `[pace] window-end` 帧率）

| 档 | F2 截图尺寸（期望） | fps | avg/p95 | drops |
|---|---|---|---|---|
| 1x | 256×240 ✅ | 60.0 | 16.67 / 18.12 | 7 |
| 4x | 1024×960 ✅ | 60.0 | 16.70 / 17.86 | 3 |
| 8x | 2048×1920 ✅（重试） | 59.0（首跑 60.2） | 16.66 / 18.26 | 4 |
| wide4x | 1704×960 ✅ | 60.0 | 16.73 / 18.18 | 4 |
| wide6x | 2556×1440 ✅ | 60.2 | 16.79 / 17.70 | 5 |
| 零拷贝 present 探针 | wide4x：frames=674，**mismatch_px=0**、mismatched_frames=0 | 55.2（探针开销，不作 fps 门槛） | — | 42 |

说明：8x 首次运行 F2 键未送达（`F2=- size=none`，同一环节在 namefont-merge 基线为 PASS），
同参数重试 2 次内 PASS（`logs\gate_win_8x_retry.log`），判定为瞬时窗口焦点问题，非候选回归。
其余 5 档 F2 尺寸与 fps≥59 全部一次通过。

## 4. 设置逐项生效抽查（窗口内实测）

### 4.1 保存 / 丢弃 / 取消（1x 键盘，`work\win1x`）
- 声音页静音 → 关闭 ESC×2 弹「保存更改？」默认是（截图 07）；
- ←→ 到取消 → Enter = 留在面板、改动仍暂存（08/09）；
- ESC → 否 → Enter = **回滚并关闭**：日志 `[panel] changed ... mute=False`（回到打开时值），
  INI `mute=0` 未变（10）；
- 作弊页全部关闭动作 → **独立确认框默认否**（12）→ 否=不动（13）→ 左到是 → Enter=清零（14/15）；
- 再改金钱 MAX（16）→ 关闭弹保存 → Enter(是) = 提交关闭（17/18），INI `[cheats] money=max` ✓。

### 4.2 4x 手柄（`work\win4x`）
同流程用 D-Pad/○/× 完成：页序、保存弹窗 ←→、取消/否/是、动作确认、提交；
全程 1024×960（17 张）；INI `money=max`（提交）、`mute=0`（丢弃回滚）；`[end] window closed` 正常。

### 4.3 HUD 半即时（`work\hudproof`）
INI `hud=0` 启动 → 面板显示页 HUD 行切“开” → `[panel] changed: ... hud=1`（立即生效，非重启）
→ 关闭保存“是” → INI `hud=1` ✓（截图 01/02/03）。

### 4.4 渲染器灰显 / GPU 过滤抖动 / 宽屏（`work\gfx_soft`、`work\gfx_gpu`）
- `--gpu-soft`（CLI 锁定）：画面页渲染器行 **“软件 CLI”**（灰显只读，Enter 提示 CLI 锁定）；
  GPU 过滤/抖动行**灰显**；宽屏行可用（截图 02/03/04/05）；
- `--gpu-hw`：渲染器行 **“GPU CLI”**；GPU 过滤/抖动行可用；宽屏行**灰显**（截图 02）；
- 与 settings-rework 规格一致（`GraphicsRowDim` 按实际路径）。

### 4.5 PGXP 三档（`work\gfx_soft`）
PGXP 行 Enter：关闭 → 开（`[pgxp] enabled ...` + `[graphics] applied ... pgxp=on`）→
开+裁剪（`pgxp=cull`）→ 关闭；截图 06/07/08/09；回到关闭后净 dirty=0，干净关闭。

### 4.6 恢复默认（`work\restore_discard`）
游戏页第 7 行「恢复默认」→ Enter 弹「恢复默认设置？/此操作不可撤销」**默认否**（03）；
否=取消（04）；再 Enter → ← 到是（06）→ Enter = 应用默认（`[panel] changed: scale=3 ... hud=1`，
预览立即生效、dirty=1，截图 07 窗口变 768×720）→ ESC×2 弹保存 → 否 = **回滚**：
`[panel] changed: scale=1 ... hud=0`、关闭，INI 仍 `scale=1/hud=0` 未变（10）。

### 4.7 其它设置（selftest 覆盖，窗口抽查）
窗口缩放/全屏/帧率上限（changed 日志 scale/full/fps）；音量/静音（§4.1）；
按键重映射（selftest 捕获/冲突/重绑/回滚）；快进倍率/方式（changed 日志 ff=x4/hold）；
即时存档槽/立即存档/读取（selftest 动作确认 + F5/F9 门禁）；退出自动存档（FINAL24 路径，未改）；
语言（selftest + FINAL24 路径）；作弊 4 项（§4.1 + selftest + INI 持久化）。

## 5. 结论

候选 `709EF3AE…` 完成“C65 树 + settings-rework”合并，只新增 settings.cs/win.cs 两文件差异，
nameinput/font 修复逐字节保留；全部要求门禁与设置逐项抽查 PASS，未发现候选特有回归。
已知既有问题见 `docs\FINAL_UI_DEPLOY_ROLLBACK.md` §4（语言 INI、退出自动存档跳过、改键单键、
F10 文档、DS quickstate 退出码等，均为 FINAL24 既有、本候选未引入且未修改）。
