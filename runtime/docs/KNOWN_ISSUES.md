# DQ4 PC · 已知问题与限制（FINAL P0）

更新：2026-12-07 · 适用：FINAL P0 候选（基线 = FINAL M2+M3+M4 + textfix-merge）
基线 exe：`5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3`

> 本清单区分三类：
> **[P0]** = 本轮 P0 修复线目标；状态已由 `p0-qa-merge` 独立终验更新（2026-12-08）。
> 终验证据见 `docs\P0_FINAL_QA_REPORT.md`；**[既有]** = 已知但本轮不修/不测；**[设计]** = 有意行为，不是 bug。
> 每个问题尽量给出「影响 / 绕过或回退开关」；运行期开关均无需换文件。

---

## 1. P0 本轮目标（合并后按终验更新状态）

| # | 问题 | 现象 / 影响 | 状态 | 绕过 / 回退 |
|---|---|---|---|---|
| P0-1 | **DS 读档后首帧瞬态** | DS 1x/4x/8x 用 `--load-state` 或 F9 载入 legacy 存档后，f1–f2 有 1–2 帧画面不完整（f0 已完整且为目标 Nx，f3/f4 起正常；DS 4x/8x 多一帧）。约 16–50ms。 | ✅ 已修复（终验 PASS；证据 `docs\P0_FINAL_QA_REPORT.md`） | 不影响存档/操作；高倍档等 1 帧再截图 |
| P0-2 | **GL 4x 窗口崩溃** | `--gpu-hw-res 4` 窗口模式 exit `0xC0000005`（-1073741819），无 pace/end 日志；A473 基线同样崩溃，headless 4x 参照正常。GL 4x/8x 本身是 1x 最近邻放大。 | ✅ 已修复（终验 PASS；证据 `docs\P0_FINAL_QA_REPORT.md`） | 4x 用 `play_cn_quality.cmd`（DS 真 4x）；GL 用 1x（`play_cn.cmd`） |
| P0-3 | **语言 INI 持久化失效** | 启动带 `--cn` 时会把 `[general] language` 回写 `jp`；下次启动语言不持久。运行中 F8/面板「游戏→语言」切换有效（下一句/下一帧生效）。 | ✅ 已修复（终验 PASS；证据 `docs\P0_FINAL_QA_REPORT.md`） | 用 F8 运行中切换，或启动器固定 `--cn` |
| P0-4 | **退出自动存档在转场时静默跳过** | `autosave_exit=1` 关窗时若处于转场/读盘窗口，p0-f5guard 判定不安全 → 只写日志 `[state] autosave on exit skipped`，不落盘。 | ✅ 已修复（终验 PASS；证据 `docs\P0_FINAL_QA_REPORT.md`） | 等画面稳定再关窗；需要即时存档可手动 F5 |
| P0-5 | **面板改键只写单键** | 设置面板「操作」页重映射一个动作只记录 1 个键，不支持组合键（如 Ctrl+S）；手写 INI 可写多个键（逗号分隔）。 | ✅ 已修复（终验 PASS；证据 `docs\P0_FINAL_QA_REPORT.md`） | 手写 `save\dq4pc.ini` `[control]` 行 |
| P0-6 | **F10 文档与代码默认值不一致** | 旧 `docs/USAGE.md` 写 F10 默认关，代码/面板实际默认开（`settings.PanelKeyF10=true`，默认 INI `panel_key_f10=1`）。 | ✅ 已修复（p0-docs；终验 PASS） | 见 README/USAGE：F10 默认开；旧 INI 显式 0 时仍关 |
| P0-7 | **Exclusive 音频模式自愈** | WASAPI exclusive 模式在设备切换/丢失/独占被抢时恢复路径弱（shared 模式已有 watchdog/重开）。 | ✅ 已修复（终验 PASS；证据 `docs\P0_FINAL_QA_REPORT.md`） | INI `[audio] output=thread` + 默认 auto（shared 优先）；`DQ4_AUDIO_OUTPUT=legacy` 回旧输出级 |

> 合并后若某项已修复，README/USAGE/KNOWN_ISSUES 中对应条目应改为已修复；
> 未修复项保持 [既有] 并在 P0_RELEASE_NOTES 里如实披露。

---

## 2. 既有画面/渲染问题（本轮不修）

| # | 问题 | 说明 / 影响 | 绕过 / 回退 |
|---|---|---|---|
| K-1 | **4x 零拷贝未默认开启** | M4 实测 attach/resize 竞态下条件性不稳定（同条件基线 exe 也崩），已按 lead 指示回退；默认 4x 与 M2+M3 一致走 worker。 | 不需要；如需试验 `DQ4_ZEROCOPY=1`（8x/wide 默认已是 1） |
| K-2 | **GL 4x/8x 为最近邻放大** | GL 路径没有真 Nx 扫描输出（架构既有）；真 4x/8x 用 DS 启动器。 | `play_cn_quality.cmd` / `play_cn_8x.cmd` |
| K-3 | **8x/wide 零拷贝依赖 WGL/驱动** | attach 对运行目录布局敏感（裸目录可能 AV）；失败自动回退 CPU。 | 保持包布局；`DQ4_ZEROCOPY=0` |
| K-4 | **480i/FMV/后处理少数帧走 CPU scanout** | 自动回退（日志可查），非 bug。 | — |
| K-5 | **4x/8x 与 FINAL21 有 1 帧相位差** | churchesave 场景的非功能相位差，为转场 cap 修复的预期副作用。 | — |
| K-6 | **宽屏 16:9 暂停** | 按用户指令 wide 全部暂停：不新增/不修/不测、不作为门禁；现有 wide 启动器保留原样（原 truecolor）。户外 field 可扩展，室内/战斗/教会/标题/FMV 自动 4:3；真宽屏需页重映射（未做）。 | 默认 4:3：`play_cn.cmd` / `play_cn_ds.cmd` / `play_cn_quality.cmd`；4:3 对照 `advanced\play_cn_43control.cmd` |
| K-7 | **设置面板「宽屏 16:9」仅软件路径可用** | 非软件渲染时灰显；默认关（`wide16x9=0`）。 | 保持默认 |
| K-8 | **DST 纹理替换/后处理默认全关** | 属 opt-in 功能；默认不启用（`tex_replacements=0` 等）。 | 需要时用 `advanced\play_cn_textures.cmd` / `play_cn_texpost.cmd` |

---

## 3. 既有音频问题（本轮不修）

| # | 问题 | 说明 / 影响 | 绕过 / 回退 |
|---|---|---|---|
| A-1 | **F9 读档后 1 次瞬态 click** | 与 M2 基线相同（输出环 flush + fade-in 之后的单次瞬态）。 | 不影响使用；A/B 用 `DQ4_AUDIO_OUTPUT=legacy` |
| A-2 | **混响未运算（干声）** | SPU reverb 未实现；native SPU 音色更接近真机但仍非逐字节。 | 要 FINAL17 逐字节音色：`--spu-compat` / `advanced\play_cn_legacy_spu.cmd` |
| A-3 | **无 CD-DA/XA 音轨** | 本作无 CD 音轨，不影响。 | — |
| A-4 | **USB/蓝牙/物理声卡热切换未真机覆盖** | 有设备 watchdog/重开逻辑，但仅本机设备+模拟切换验证。 | 默认 `output=thread`；`DQ4_AUDIO_OUTPUT=legacy` 回旧路径 |
| A-5 | **exclusive 模式自愈弱** | 见 P0-7；shared 模式正常。 | 默认 auto（shared 优先）；强指定用 waveOut |

---

## 4. 文本 / 字形 / UI

| # | 问题 | 说明 / 影响 | 绕过 / 回退 |
|---|---|---|---|
| T-1 | **战斗文本残留 12 次 miss** | 非日文，测试字符表相关（在 CN 验收 5 场景中统计）；不影响主流程。 | 文本修复线后续处理（本轮范围外） |
| T-2 | **未接入的 0x0482 块 2 行日文** | 是否可达未验证；旧文档「3,785 条待译」是 v134 对照表口径（含标点/占位），不代表可见日文量。 | — |
| T-3 | **12×13 只用于一级指令菜单** | 列表类窗口/战斗消息/菜单小字仍是 8×14（已用 font1_8x14 优化）；if 译文 ≥3 字/列会超框（本版无此情况，后续改译需核算）。 | `DQ4_F2MENU12=0` 回 8×14 |
| T-4 | **标题菜单 CN 重绘只覆盖原生 3 行** | JP 第 4 项「せっていをかえる」不在 CN 重绘表；窗口/探针模式下第 4 行由 PC 设置入口注入为「更改设定」，正常游玩显示 4 行中文。 | 正常游玩无影响 |
| T-5 | **文本里「是」等少量记录保持日文/原样** | 速度窗第 4 行「是」按设计保留（records 修复只改「更改/消息/速度」与「消息速度」「快/慢」）。 | — |
| T-6 | **取名覆盖层限制** | CN 模式覆盖层默认开；JP 模式原生假名；名字用端口中文码，CN/JP 混用可能显示异常。 | `--name-input-native off`；CN/JP 分卡 |
| T-7 | **设置面板字模内嵌** | `[ui] font=` 不再参与渲染（兼容保留字段）。 | — |

---

## 5. 性能 / 稳定性 / 兼容

| # | 问题 | 说明 / 影响 | 绕过 / 回退 |
|---|---|---|---|
| S-1 | **DS quickstate 测试退出码** | headless `--quickstate-test` 在 DS 渲染下进程 exit `0xC0000005`（FINAL21–24 既有），但测试本身 `FAILS=0`、双卡 sha 不变；不影响游戏内 F5/F9。 | 用 GL 跑该自检（exit=0） |
| S-2 | **未做全 5 章流程长测** | 已覆盖序章、1 章教会/城下町/城堡/世界地图/多场战斗/存读档；完整通关未走查。 | — |
| S-3 | **只在日版原盘 SLPM-86916 验证** | 其它改版镜像未验证。 | — |
| S-4 | **记忆卡/即时存档跨模式不兼容** | 即时存档含镜像路径+整机 RAM，禁止跨镜像/CN-JP 加载；记忆卡标准格式但 CN 名字端口码在 JP 无映射。 | CN/JP 各用各卡（启动器已分开） |
| S-5 | **全屏是无边框窗口** | 非独占模式；切出/切回用 F11 / Alt+Enter / Alt+Tab。 | — |
| S-6 | **单实例保护** | 再启动会激活已有窗口；`DQ4_ALLOW_MULTI=1` 可跳过（不建议，双开会互抢记忆卡/声卡）。 | — |
| S-7 | **门禁为共享机器测量** | 窗口性能测试在其它任务并行时可能被抢占（fps/帧时间噪声），主证据用逐帧 work 分布与 frame%15 尖峰结构；非候选引入。 | — |
| S-8 | **未启用 4x 非 wide 零拷贝** | 见 K-1。 | — |

---

## 6. 设计行为（不是 bug）

1. **F8 切换后当前已显示的消息保持原语言**，下一句/下一次重绘起用新语言。
2. **ESC 在游戏内不退出**（用户要求取消 ESC 退出）；退出点窗口 X。
3. **F1 窗口缩放热键已移除**（用户要求）；用设置面板「显示→窗口缩放」。
4. **F10 默认开**（本版修正的文档事实）；旧 INI 显式 `panel_key_f10=0` 时仍关。
5. **F5 在转场/读盘窗口拒绝保存**（p0-f5guard 保护，防坏档）；旧档轮换 `.prev`。
6. **宽屏暂停**（用户指令）；wide 启动器保留但不在推荐/验收范围。
7. **标题/启动快照缺失时优雅降级**（回完整引导），不崩溃。

---

## 7. 问题反馈需要带的信息

- 复现步骤（启动器 / 场景 / 按键 / 帧数）；
- `save\audio_diag.txt`（音频）、`window_crash.log`（崩溃）、日志 `[state]` / `[quick]` /
  `[exitconfirm]` / `[nameint]` 行；
- 是否覆盖过 `save\`（记忆卡/即时存档/INI）；
- 包内 `docs/SHA256SUMS.txt` 校验结果与 `dq4pc.exe` 实际 sha256。
