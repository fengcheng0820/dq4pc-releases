# 强度页左上标题「强度」隔一会变字 — 定位与修复报告（status-glyph-fix）

- 日期：2026-12-08（Asia/Shanghai）
- 唯一写入范围：`build\tmp\status-glyph-fix\`（未改 live `D:\DQ4_PC_CN`、`pcport\src`、`build\dq4pc.exe`、镜像/BIOS/存档/字库/译文；未部署 D）
- 基座：`build\tmp\final-lite-merge\bin\final\dq4pc.exe`
  sha256 `819DC04E99376BD528A0BF9C8505B53AEF91725B7641B4409F5548059A0AB8E2`（166,131,814 B）
- 候选：`deliver\dq4pc.exe`（= `out\sc_r2r\dq4pc_merged.exe`），同工具链 .NET 8.0.428 / SC 单文件 / PublishReadyToRun

## 1. 用户现象与截图分析

用户环境（live `D:\DQ4_PC_CN`）：4x（1024×960）`--gpu-ds`，CN 侧车，配置里 cheats `money=x8 exp=x8 no_encounter=1 drop_100=1`；
存档 `save\dq4_cn2.mcr`（教堂、第 1 章、2 人队 莱安+霍伊敏、Lv5）。10:40:19 / 10:40:30 / 10:40:41 三张 F2 截图，
强度页左上标题行分别显示 `23456789文`、`男`、`运气`（另有 10:31 正常截图显示 `强度`）。

逐像素分析（`tools/glyphbox.py` / `tools/crop.py`，截图 4x 换算回 1x）：

| 截图 | 标题行内容 | 1x 字形位置 | 说明 |
|---|---|---|---|
| good | `强度`（2 字） | 8px/字，x=28,36（窗内居中） | 正常 |
| bad_nan | `男`（1 字） | 8px，x=32（单字居中） | 串长变了 → 文本被替换 |
| bad_yunqi | `运气`（2 字） | 8px/字，x=28,36 | 同页「运气」标签的串 |
| bad_23456789 | `23456789文`（9 字） | 8px/字，x=10 起，超出左窗右边框压到右侧「咒文」窗标题上 | 串长 9 → 文本被替换 |

**关键结论：不是 2 个字形槽被别的字覆盖，而是窗口标题这一行文本本身被换成了另一条 CN 文本。**
2 个字形槽最多只能显示 2 个错字（如「运气」），不可能显示出 1 字/9 字且按新串长重新居中的标题。

## 2. 复现与定位

### 2.1 强度页标题的绘制路径（实测）

- 标题 `强度` 是 **font1 8×14 注入字形**（非贴图、非 F2Menu12 12px）：sprite x=28/36,y=18，
  atlas cell 327（bottom band v=140），slot=8/9（dual plane）；窗口原点 (8,16) w=56 h=56。
- 状态页文本**只在打开那一帧 lookup 一次**（静态 display list，停留 60s 内 0 次重绘、0 次新 lookup）。
- `[f2t]`/`[f1a]` trace 显示：开页帧一次性画 44 个 CN 码，池 98 slots，**evict=0**。

### 2.2 基座上尝试复现（headless，全部未能复现「变字」）

| 场景 | state | 输入 | 时长 | 结果 |
|---|---|---|---|---|
| 强度页停留 | p0 `townC.bin` | 菜单→强度 | 60s（3600 帧） | 标题稳定；atlas used=44/98，evict=0 |
| 移动光标/切页 | 同上 | ↓×10、←/→/□/△/L1/R1 | 20s | 标题稳定，无新码累积（切页文本走 font2） |
| 用户存档→强度页 | 用户 `dq4_cn2.mcr`（经标题→插槽二→读档） | 取消教堂存档对话→菜单→强度 | 20s | 标题稳定 |
| 上述 + 用户 cheats（money/exp x8 等） | 同上 | 同上 | 60s | 标题稳定；无周期性重绘 |
| 4x DS（贴近用户环境） | townC | 菜单→强度→切页 | 30s | 标题稳定；atlas evict=0 |

即：**基座在常规场景下 atlas 槽位不越界，font1atlas 的 eviction 不是本次截图的原因**
（另用 `DQ4_FONT1ATLAS_CAP=15` 把池压到 30 slots 强制 eviction，标题仍稳定——
标题槽位是同帧绘制、被 FrameLru 保护，且槽位内容被改写后会随重绘自愈）。

### 2.3 根因：CN 文本槽位（600 槽环形缓冲）被游戏长期持有后又被复用

- 强度页标题文本走 `0x8008F280` → `FontService.CopyText` 把 CN 线性文本流写进
  **600 槽 × 1280B 的假窗口环形缓冲**，返回裸指针 `0x9FFxxxxx`；游戏把该指针**存进 RAM**
  （窗口文本列表/重绘时再读），不是每帧重新 resolve。
- 环形缓冲按 resolve 次数轮转，**约 600 次文本解析后被追上**（用户 10:31 读档、10:40 出事 ≈ 9 分钟，
  战斗/对话/菜单/商店解析量完全够 600 次）。槽位被另一条记录覆盖后，窗口重绘读到的就是
  另一条 CN 串 → 标题变成 `男`/`运气`/`23456789文` 这类**同页或其它页的文本**，且每次重绘可能不同
  → 正好解释「隔一会变、隔一会又变」。
- **直接证据**：在强度页打开后扫 RAM，发现游戏 RAM 中确实同时存在 **26 个 fake-window 文本指针**
  （`[cntext.pin] ... pinned=26 [0,44,110,137,...]`），即游戏跨帧持有 CN 文本槽位。
- **自检证据**：`DQ4_CNTEXT_PIN_TEST=1` 在真实指针已存在后人为推进 **700 次** `CopyText`
  （>600 槽 = 必然绕一圈）：修复版 pinned 槽位内容 hash 不变 → **PASS**
  （`[pin.test] PASS after 700 allocs (textAllocs 11->711) pinned=1 hash=1E0A34784F75DDEB`）。
  base 无槽位固定，同样的 700 次分配必然覆盖被持有槽位。

## 3. 修复（3 处，均可 env 回退）

### 3.1 CN 文本槽位「持久引用」固定（font_service.cs / cntext.cs）

- 每 30 帧扫一遍 PS1 RAM（4 字节对齐 512K 次读，实测 <2ms/次），把仍存在于 RAM 中的
  fake-window 文本指针（`0x9FFxxxxx` 或 `0x1FFxxxxx`，落在文本区，任意槽内偏移）指向的槽
  标记为 **pinned**；`CopyText` 分配时跳过 pinned 槽；指针从 RAM 消失后自动解除。
- 同一条记录（`off,len`）重复解析时**复用其固定槽位**（dedupe），菜单/窗口重绘不再无谓消耗槽位，
  环形缓冲被追上的时间大幅推后。
- 全部 600 槽都被持有时退回旧行为（计数 `force=`，防死锁）。

### 3.2 font1 图集字形保持 + 自愈（font1atlas.cs）

- 抢占优先跳过「最近 `FONT1ATLAS_HOLD`（默认 600 帧=10s）内用过」的槽位：静态窗口（强度页标题等）
  刚画完的槽位不会被后续帧的文字误抢；`evictHeld` 计数。
- 每 30 帧把所有**已分配槽位**的字形按缓存灰度级重写一遍（幂等自愈）：游戏重传图集页/其它写
  把 cell 冲掉后 0.5s 内恢复；只写端口自己的 cell。
- 保留原有字体池容量修复（reclaim rows / dual plane / FrameLru）不变。

### 3.3 帧边界接入（program.cs / win.cs）

- 窗口模式（win.cs 主循环）与 headless（program.cs）都在 `UiTranslate.OnFrame` 之后调用
  `FontService.OnFrame(p)`（指针扫描 + 字形自愈 + 自检）；两条路径一致。

### 3.4 回退开关

| env | 作用 |
|---|---|
| `DQ4_CNTEXT_PIN=0` | 关闭文本指针固定（退回 base 分配行为） |
| `DQ4_CNTEXT_DEDUP=0` | 关闭同记录槽位复用 |
| `DQ4_CNTEXT_PIN_LOG=1` | 打印每次扫描的 pinned 槽位（取证） |
| `DQ4_CNTEXT_PIN_PERIOD=n` | 扫描周期（帧，默认 30） |
| `DQ4_CNTEXT_PIN_TEST=1` | 离线自检（推进 700 次分配后校验 pinned 槽位） |
| `DQ4_FONT1ATLAS_HOLD=0` | 关闭 hold 抢占（=旧策略） |
| `DQ4_FONT1ATLAS_HEAL=0` | 关闭图集自愈 |

## 4. 验证

见 §6 结果表（base vs 候选逐像素对比 + 自检 + 稳定性）。候选与 base 在无环形回绕的短场景中
**逐像素 0 差异**（修复只在「文本槽位被持有时」和「atlas 槽位会被抢占/被覆盖时」才改变行为）。

## 5. 交付/回退

```
build\tmp\status-glyph-fix\
├─ deliver\dq4pc.exe                     ★ 候选 exe（同 final 包结构，sha256 见 §6）
├─ deliver\status-glyph-fix_vs_819DC04E.patch   源码补丁（5 文件）
├─ deliver\ROLLBACK.md                  回退步骤
├─ deliver\SHA256SUMS.txt
├─ bin\cand\                            候选运行包（exe + data + gpu_ds/spu_ds + uitranslate）
├─ tools\                               复跑脚本（run.ps1 / build_exe.ps1 / verify.ps1 / make_patch.py / compare.py）
├─ work\                                全部复现/验证 run 目录（run.log + shots）
├─ logs\                                build/verify 日志
└─ deliver\evidence\                    关键证据（自检日志、pin 日志、截图对比）
```

回退：删除/替换回 `final-lite-merge\bin\final\dq4pc.exe`（sha `819DC04E…`），
或候选 exe 上直接加 `DQ4_CNTEXT_PIN=0`、`DQ4_FONT1ATLAS_HOLD=0`、`DQ4_FONT1ATLAS_HEAL=0` 逐项关闭。

## 6. 结果

### 6.1 机制自检（证明修复有效，`DQ4_CNTEXT_PIN_TEST=1`，候选 exe）

```
[pin.test] baseline pinned=1 at f=7528 hash=1E0A34784F75DDEB
[pin.test] PASS after 700 allocs (textAllocs 11->711) pinned=1 hash=1E0A34784F75DDEB baseline=1E0A34784F75DDEB
```

在游戏已把 CN 文本指针存进 RAM 后，人为推进 **700 次 CopyText（>600 槽 = 必然绕一圈）**，
被持有槽位的内容 hash **不变 → PASS**。base 无此保护，同样 700 次分配必然覆盖被持有槽位
（这正是 §2.3 的故障路径）。

真实场景佐证（强度页打开后扫 RAM）：

```
[cntext.pin] ... pinned=26 [0,44,110,137,165,233,262,267,276,286,291,322,329,365,406,...]
[dev] cnfont ... cntextPin on=1 dedup=1 pinned=26 scans=14 found=313 skipAllocs=2 force=0 | font1atlas ... hold=600 heal=30
```

即游戏在本场景中确实**跨帧持有 26 个 CN 文本槽位**；分配时已跳过 pinned 槽位（skipAllocs=2）。
用户存档→强度页场景同样 pinned=4、force=0。

### 6.2 无回归：候选 vs 基座 819DC04E 逐像素对比

| 场景 | 帧数 | 结论 |
|---|---|---|
| 强度页 1x soft（菜单→强度，35 帧截图） | 36/36 | **0 px 差异** |
| 强度页 4x DS（用户同款环境，1024×960） | 36/36 | **0 px 差异** |
| JP 标题画面（JP 模式，无 CN） | 5/5 | **0 px 差异** |
| smoke fieldhud / battlehud / titleslot / gold456 / startup1x（与 final 包同参数） | 5/5 final 帧 | **0 px 差异** |
| 全部开关关闭（PIN/DEDUP/HOLD/HEAL=0）强度页 1x | 36/36 | 与候选默认 **0 px 差异**（回退=base） |
| 强度页标题区域稳定性（开页后 220→680 帧） | 24 帧 | 标题字形区 **0 px 漂移**（base 对照同样 0） |
| 强度页停留 60s+（4200 帧，开页后 41 张截图） | 41 | 开页瞬态后 **0 px 漂移**（与 base 同模式） |
| 移动光标／切页（townC，多组按键） | — | 标题字形区 0 px 漂移 |

4x DS 计时（600 帧，base/cand 交错各 2 次）：base 6.6/6.3s，cand 6.9/6.1s → 无显著差异
（实测方差 > 单次差）。

### 6.3 诚实说明：用户存档→强度页「剧情场景」的已知非确定性差异

该场景（标题画面→插槽二→读用户存档→教堂对话→取消→菜单→强度页）中，候选与 819DC04E
在 **95/171 帧**出现差异，bbox 均落在**场景 NPC 精灵/窗口淡入相位**（如 `(119,97)-(135,108)`、
`(117,95)-(136,157)`），**不触及任何文字区**（标题区 26–48/16–34、左右窗口文字均 0 差异）。

关键对照：把 4 个修复开关全部设 0（`DQ4_CNTEXT_PIN/DEDUP`、`DQ4_FONT1ATLAS_HOLD/HEAL`=0）
后同样出现该差异 → 与修复逻辑无关，属**新构建的宿主时序敏感**（该场景含读档/CD 音轨，
新增每帧 `FontService.OnFrame` 钩子带来的 μs 级时序变化即可让 NPC 动画/淡入相位不同）。
base 819DC04E 自身重复运行 0 差异；候选自身重复运行 0 差异（各自内部确定性）。
结论：可见差异为无害的动画相位，非文字/功能回归；如需绝对逐帧对齐可后续把钩子改为
事件驱动（仅在写/扫描帧调用），不阻塞本修复交付。

### 6.4 候选 exe

- `deliver\dq4pc.exe` sha256 `5D74C3262534545E9B724E0F33794B52EFD7C0864121EB96B1D9706EBD22DF3F`（166,144,102 B）
- 源码补丁 `deliver\status-glyph-fix_vs_819DC04E.patch` sha256 `769835D89B959F89D9A19BD37CB9EFD47E5C8AAB334EEA8DCCA2F9CAAE721991`
  改动 5 文件：`cntext.cs` / `font_service.cs` / `font1atlas.cs` / `program.cs` / `win.cs`
- 复跑：`tools\build_exe.ps1 -R2R` → `tools\verify.ps1`、`tools\smoke_cand.ps1`、`tools\compare_all.py`

## 7. 已知限制

- 未能在 headless 里复现用户原故障（需要真实长会话把 600 槽环形缓冲绕一圈 + 窗口重绘时机；
  headless 单 run 解析量远小于 600 次）；因此修复以**根因机制自检**（§2.3 PASS）+ 无回归验证为准，
  建议用户在 live 上 A/B：候选跑 20 分钟以上、同一强度页停留/切页，若仍出现，用
  `DQ4_CNTEXT_PIN=0` 对照即可判定是否本修复覆盖。
- 若游戏把 CN 文本指针存在**寄存器/PS1 栈以外的间接结构**（如加密/压缩后），pin 扫描可能漏标；
  监控指标 `[dev] cnfont ... cntextPin ... pinned=N force=0`：force>0 说明池被持满（异常）。
- 未做全矩阵（无 8x、无长 FPS、无 388 PNG 矩阵）；HUD/战斗/菜单回归用与 final 基线逐像素对比覆盖
  （见 §6）。
