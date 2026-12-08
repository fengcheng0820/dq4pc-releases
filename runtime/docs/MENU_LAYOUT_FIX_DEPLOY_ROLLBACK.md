# MENU-LAYOUT-FIX 部署 / 回退 / 兼容说明

## 1. 这是什么

在 FINAL-UI 候选（exe `709EF3AE…`）之上，只修 **font2partial S2 误命中**：
战斗道具/装备列表+说明窗、早期单人战斗主指令窗、消息速度提示窗共用窗口原点 (8,152)，
被 S2 白名单误切 12px 导致的混排/压字/错位。**未改译文、字库、侧车、镜像、存档格式。**

- 候选 exe：`dq4pc.exe`，sha256 `372D40C5FCE84506507AA6EBC065A70AD70369BAD87EC02485FD14C88CF4C9EE`
- 源码仅 1 文件差异：`src\f2menu12.cs`（patch 见 `docs\patches\menu_layout_fix_vs_finalui.patch`）
- 部署：整包覆盖到目标目录即可；存档/记忆卡/INI 无格式变化，可与 FINAL-UI 互换。

## 2. 默认行为

- S1 主指令菜单 / S4 冒险之书 / S3 作战子菜单 / S10 教堂服务：12px（与 font2partial 原候选逐像素一致）
- **S2 战斗指令：仅“完整 6 指令窗”12px**（名字行 + 2 列×3 行；窗口身份 d0 高 16 位=0x0001、宽 88..120、高 70..72、战斗地图 0x6C）
- 早期单人战斗主指令窗（战斗/逃跑）、战斗道具/装备/咒文列表+说明、消息速度提示窗：**回原生 8px**
- JP 模式零影响（CN 资源不加载时不挂接）

## 3. 回退（按需选择，命令行 env 或 `_dq4env.cmd`/启动器）

| 需求 | 做法 | 实测 |
|---|---|---|
| 稳妥回退：S2 全回 8px，S1/S3/S10 保留 12px | `set DQ4_F2MENU12_WINS=S1,S3,S10` | battle/item/speed 三窗与全关 **0 差**；status 不变 |
| 完全回 FINAL-UI 8px 基线 | `set DQ4_F2MENU12=0` | font2 门禁 1288 帧 0 差 |
| 全 8px | `set DQ4_F2MENU12_WINS=none` | — |
| 只开某个窗口 | `DQ4_F2MENU12_WINS=S1` / `S3` / `S10`（S4 映射到 S1） | — |

回退**不需要换 exe**；回退到 FINAL-UI 旧 exe 也只影响菜单字体，不影响存档。

## 4. 已知边界

- 窗口 fps 门禁在本机并行压测期间偶尔 <59（1x 58.7 / wide4x 58.6）；同 gate 在 final-ui 基线为 60。
  本候选只改菜单字形绘制门控，不涉及呈现/窗口路径；建议空载复跑 `tools\gate_win_f2perf.ps1`。
- DS 路径 `--quickstate-test` 退出码 `0xC0000005` 是 FINAL21–24 基线既有（FAILS=0、双卡 sha 不变），非本候选引入。
- 速度提示窗 `はやい/おそい`、`消息/速度/变更/是` 译法与 JP 残留属文本线，本候选只恢复原生对齐（见 REPORT §6 的记录 ID）。
