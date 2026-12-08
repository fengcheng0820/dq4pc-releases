# name-center-party 交付状态（给 lead / QA）

- 角色：subagent `name-center-party`（delegated by `lead`），2026-12-08 10:59–12:10（Asia/Shanghai）
- 工作目录：`D:\dq4-kit\dq4-port\pcport`；**唯一写入范围** `build\tmp\name-center-party\`
- 基座：`build\tmp\final-lite-merge`（源码 `build\src`，包 `bin\final`，exe **819DC04E**）
- 结论：**候选 PASS（自测）**，未部署 live D、未改其它 agent 目录。

## 0. 候选 / 回退（QA A/B 用这一行）

| 项 | 值 |
|---|---|
| **候选 exe** | `build\tmp\name-center-party\bin\cand\dq4pc.exe`<br>sha256 **`E3A3BCB56E8DB0D0B71CCA80CF13A602997888B0B2CBF5B59A598A233651B3CD`**，166,131,814 B（SC 单文件 .NET8 / R2R） |
| 基座 exe | `build\tmp\final-lite-merge\bin\final\dq4pc.exe`<br>sha256 `819DC04E99376BD528A0BF9C8505B53AEF91725B7641B4409F5548059A0AB8E2`，166,131,814 B |
| 源码 patch | `patch\namecenter_party_vs_819DC04E.patch`（只有 `src\namecenter.cs` 一个文件改，63 个 .cs 其余逐字节相同；本机无 git，已用脚本验证补丁可精确还原候选源码） |
| 运行期回退 | `DQ4_NAMECENTER=0`（关闭整个名字居中；**与基座同 env 逐像素一致**，已验 multi/single） |
| 整包回退 | 换回基座 exe 819DC04E；无需改 data/dll（候选未改任何数据/字库/侧车） |
| 部署方式 | 候选 exe 直接覆盖基座包 `dq4pc.exe` 即可（同包 data/dll 不变） |

## 1. 修了什么

多人队伍（2/3/4 人）的野外 HUD / 战斗状态栏窗口变宽后，旧 namecenter 只认 `w=48` 单人窗口，
多人窗口（w=40n+8）名字仍按游戏原生左对齐 → 2 字名偏左 8px、3 字名偏左 4px，看起来随名字长短漂移。
本候选把名字行判据扩展到多人窗口并按**每个成员自己的名字字数**居中（实际排版宽度 8px/字，dx=(32-8n)/2）。

实测多人窗口几何（trace 取证）：

| 队伍人数 | 野外 HUD | 野外名字区中心 | 战斗状态栏 | 战斗名字区中心 |
|---|---|---|---|---|
| 2 | 88x64 @(152,160) | 176, 216 | 88x64 @(8,16) | 32, 72 |
| 3 | 128x64 @(112,160) | 136, 176, 216 | 128x64 @(8,16) | 32, 72, 112 |
| 4 | 168x64 @(72,160) | 96, 136, 176, 216 | 168x64 @(8,16) | 32, 72, 112, 152 |

- 战斗状态栏在战斗结算/隐藏等级行阶段高度会从 h=64 变为 **h=50**（列 x/名字区不变），
  本候选两种高度都覆盖（实测 2/3/4 人在 h=50 下同样居中，base 偏差 -8/-4/0/-8.5 → cand ≤0.5）。
- 名字区宽统一 32px，列 pitch 40（32 名字区 + 8 间隔）；单人 48x64 行为**完全不变**。
- 1/2/3/4 字名 dx = +12/+8/+4/0；实测 ink 中心与名字区中心差 ≤0.5px（JP ≤1px），换字数中心不漂。

## 2. 不动的东西（回归）

- 强度页左列表（w=56 行）、菜单选人窗（w=64 行）**分支原样未改**：A/B 逐像素 0 差。
  左对齐例外（status-list-align 线）与之正交，本候选未触碰。
- 战斗指令窗 S2（96x72）、敌人列表（128x40）、状态详情卡（88x72）、对话框正文、窗框/▶/HP/MP/等级/数字列：均为 0 变动（multi 改动帧的 diff bbox 只在名字行 band：field y164-175 / battle y20-31）。
- 单人 HUD（48x64、48x50 变体）：11 个单成员场景 A/B **逐像素 0 差**（含 JP 模式、主角 1/2/3/4 字名）。

## 3. 验证摘要（1x soft；详细见 REPORT.md / evidence/）

| 项 | 结果 |
|---|---|
| 2/3/4 人野外 HUD / 战斗状态栏名字居中 | PASS：base 偏差 -8/-4/0 → cand 全部 ≤0.5px（`evidence/summary.md` §1） |
| 战斗状态栏 h=50 变体（结算/无 Lv 行，2/3/4 人） | PASS：base -8/-4/0/-8.5 → cand 0/0/0/-0.5（`summary.md` §1b，4 人实测） |
| 主角 1/2/3/4 字名（多成员窗） | PASS：中心 95.5/96/96/96（field 区中心 96）、31.5/32/32/32（battle 32） |
| 每人不同字数混排（1/2/3/4 字同窗） | PASS：每列独立居中，偏差 ≤0.5px |
| EN(全角拉丁) / JP | 多成员窗通过（≤1px） |
| 真实 2 人存档状态（QA cn2: 莱安+霍伊敏） | PASS：176/216 中心精确命中 |
| 单人回归 | 11 场景 0 像素差 |
| 1x / 4x | 4x 只差名字行 band（4x 坐标），单人 4x 0 差，测量中心 /4 一致 |
| CN 5/5 | PASS 5/5；cnfont/cntext 统计与 final-lite 基线完全一致，97 张截图逐像素 0 差 |
| F5/F9（`--quickstate-test 3`） | FAILS=0（base/cand 同） |
| `DQ4_NAMECENTER=0` 回退等价 | 与基座同 env 逐像素 0 差（4 例：2/4 人野外、4 人战斗、h=50 结算、单人野外） |
| 源码审计 | 63 .cs 中仅 `namecenter.cs` 改（`evidence/source_audit.json`）；live D exe 仍 819DC04E |

## 4. 可用状态（QA 直接读）

`build\tmp\name-center-party\states\`（只读复制用）：

- `real_p2_field.bin`：真实 2 人（莱安 slot0 + 霍伊敏 slot9，QA cn2 状态，菜单关闭；按 `20:13:8` 开菜单出 HUD）
- `syn_p2_field.bin` / `syn_p3_field.bin` / `syn_p4_field.bin`：2/3/4 人野外（同上按键）
- `syn_p2_battle.bin` / `syn_p3_battle.bin` / `syn_p4_battle.bin`：2/3/4 人战斗状态栏 h=64（无需按键）
- `syn_p2_batok50.bin` / `syn_p3_batok50.bin` / `syn_p4_batok50.bin`：2/3/4 人战斗状态栏 **h=50** 变体（无需按键）
- `syn_p4_field_mix.bin` / `syn_p4_battle_mix.bin`：4 人且 slot0..3 分别 1/2/3/4 字名
- `base_p1_town1_jp.bin`（JP 单人 field）、`base_p1_battlecmd.bin`（单人战斗）、`card_blank.mcr`
- 说明与复跑见 `states\README.md`；`evidence\states_validation.txt` 有每个 state 的 trace 期望值。

## 5. 边界 / 未做

- 未部署 live `D:\DQ4_PC_CN`，未实机人工试玩；所有结论为 headless 逐帧像素 + trace。
- 3/4 人状态为 RAM 队伍注入（改 `0x80010C10` 指针表 + `0x80010C70/74/78` 计数；游戏上限 4 人），
  不是剧情自然到达的多成员存档；真实 2 人存档已验证（QA cn2）。
- 未跑全矩阵（无 8x、无 FPS、无长时 CN/全场景）；只做本任务要求的最小回归。
- 强度页左列表左对齐例外不在本候选内（由 status-list-align 线实现）。
