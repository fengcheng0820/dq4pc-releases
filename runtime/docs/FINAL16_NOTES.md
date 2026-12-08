# DQ4 PC 重译版 FINAL16 发布说明

- 版本：**FINAL16**（2026-12-06）
- 基线：FINAL15 整合（PGXP v2 / 取名 v2 / 皮肤 v2 / 双卡 / 4x quality）+ 3 个 FINAL16 补丁 + 文本侧车 v160
- 适用：`D:\DQ4_PC_CN` 类目录布局（exe + game\ + data\ + save\）
- 发布包清单：见同目录 `PACKAGE.md` / `SIZES.csv`
- 包内 README：用 `staging\README_FINAL16.txt`（11,506 B，sha256 `A01E4A23…`）

---

## 1. 一句话版本

FINAL16 = FINAL15 全部新功能（PGXP v2、中文取名覆盖层 v2 + 皮肤、双卡、4x 画质档）
**加上**取名「确认名字 / 记录冒险之书」弹窗排版修复、标题菜单原生「更改设定」入口、
战斗结算残句修复，以及中文文本侧车 v160（战斗消息 24 条 + 尊称 86 条修正）。
默认 1x 画面观感与 FINAL14e 保持一致，所有新特性都是 opt-in 或独立改进。

---

## 2. 本次更新（相对 FINAL14e）

### 2.1 FINAL16 新增（本版）

| # | 内容 | 证据/说明 |
|---|---|---|
| 1 | **取名弹窗排版**：确认名字/记录记忆卡/忙碌/帮助弹窗改为「压平背景 + 统一排版」——底层取名界面不再透字叠字，文字缩进 10px、标题→横线 6px、横线→正文 8px、正文行距 16px、窗宽 208 | 离屏自测 124 PASS / 0 FAIL（基线 96）；1x 与 512×480 实帧像素校验 96 PASS / 0 FAIL；底层透字率 96–100% → **0%** |
| 2 | **标题菜单原生设置入口**：标题左窗第 4 行「更改设定」（原生字体/窗框/▶，元素 id `0x62D9`），○ 打开 PC 设置面板；战斗子菜单里的旧设置入口（`0x62D8`）保留 | Down×3+○ 实测 `[title] native menu item selected (elem=0x62D9) -> open PC settings panel`；旧入口 triggers=1；JP 标题基线 f3000 sha 与 FINAL15 逐字节相同 |
| 3 | **战斗残字修复**：战斗结算过渡帧中文字形 GP0 上传丢失导致的「残句」（如「伤害！！莱安受」）→ hook `0x8002D7DC` 把 128B 字形幂等镜像进 VRAM | 确定性 A/B：`state_bat_start` 481 帧中 30 帧落在修复窗口、显示完整句；`state_bat_ok` 321 帧中 21 帧同理；其余逐字节相同 |
| 4 | **中文文本侧车 v160**：v159 战斗译文/控制符修正 24 条 **+ 尊称统一修订 86 条**（大人/殿下/陛下/先生/小姐/父称/神父/修女等），17,976 条全量 | v160 与 v159 entries/cmap 完全一致，仅 86 条字节变化；无新增 >17 单位行、无缺字；CN 回归 5/5 PASS |

### 2.2 FINAL15 已在本版整合（FINAL14e 没有的）

| # | 内容 | 说明 |
|---|---|---|
| 5 | **双记忆卡** | 新增 `--memcard2`；标题「继续/开始冒险」的原生插槽窗可选「插槽一/二」并从 2 号卡读档；即时存档（F5/F9）双卡状态各自恢复、互不写坏 |
| 6 | **画质档 quality（opt-in）** | `play_cn_quality.cmd`：4x 内部超采样 → 真 2x 扫描输出（窗口/F2 为 512×480），窗口 nearest 放大；菜单 VRAM 回读保持 nearest，文字不糊 |
| 7 | **皮肤 v2** | 设置面板/取名/确认/即时提示统一为半透明黑 alpha132 + 米白/灰双线边框 |
| 8 | **PGXP v2** | 顶点缓存默认开 + 片头 tile guard + DuckStation 整数投影；片头云层/字幕不再出现白线/折线伪影；仅 3D 表面生效（2D/UI/文字不变） |
| 9 | **操作/稳定性** | ESC 不再退出（关面板/取名回退，X 或 Alt+F4 退出）；F7 切换即时存档槽 0–9 + 提示；F1 缩放循环；单实例保护（重复启动聚焦旧窗口）；帧节拍/CPU 快速路径默认开启（`DQ4_*` 可回退） |

---

## 3. 安装 / 更新

### 3.1 全新安装

1. 把发布包整个目录放到任意**可写**位置（例：`D:\DQ4_PC_CN`），保持 `game\`、`data\`、`save\` 相对结构。
2. 双击 `play_cn.cmd` 即可开始（首次会自动生成 `save\dq4pc.ini`、两张记忆卡、启动快照）。

### 3.2 从 FINAL14e / FINAL15 更新（不重下 351 MiB 镜像）

- 推荐：使用增量包 `staging\FINAL16_inc\`（160.86 MiB，仅 10 个替换文件）：
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\apply.ps1 -Target D:\DQ4_PC_CN -WhatIf   # 预演
  powershell -ExecutionPolicy Bypass -File .\apply.ps1 -Target D:\DQ4_PC_CN            # 安装
  ```
  apply 会先备份被替换/被删除的文件到 `D:\DQ4_PC_CN\_backup_FINAL16_<时间戳>\`，逐文件校验 sha，
  回滚时把备份按相对路径拷回即可。
- 手工更新：只替换下列 10 个文件 + 删除 §3.3 旧文件即可：
  `dq4pc.exe`、`gpu_ds.dll`、`data\cntext\cntext_inject.bin`、`play_cn.cmd`、`play_cn_ds.cmd`、
  `play_cn_quality.cmd`、`play_cn_soft.cmd`、`play_cn_framework.cmd`、`_dq4env.cmd`（新增）、`README.txt`。
- **不要覆盖** `save\`（记忆卡/即时存档/设置），也无需重下 `game\DQ4_JP.img`、`game\Scph1001.bin`、
  `data\fontdb\*`、`System.Text.Encoding.CodePages.dll`、`uitranslate.bin`。

### 3.3 删除的旧文件（47 个；不删也能跑，但属历史/测试产物）

`play_cn_ds_framework.cmd`、`test_battle_log.cmd`、`gpu_ds_lazyvram.dll`、
`data\cntext\cntext_inject_v145.bin`、`cntext_inject_v147.bin`、`data\cntext\uitranslate.bin`、
`diag.log`、`battle_freeze.log`、`save\audio_diag.txt`、`save\dq4pc.ini.bak`、
`save\dq4pc_pgxp_off.ini.bak`、`save\states\slot0.bin`、`slot5.bin`、
`screenshots\*.png`（15 张测试图）、`texts\` 旧版本导出（19 个）。
完整列表与体积见 `PACKAGE.md` §6 / `staging\REMOVE.txt`。

---

## 4. 文件与校验值（FINAL16 候选，2026-12-06 16:50）

| 文件 | 字节 | sha256（前 16） | 必需性 |
|---|---:|---|---|
| `dq4pc.exe` | 165,079,170 | `9FD904AC0186EFA8` | 必需（主程序，含取名存档热修） |
| `System.Text.Encoding.CodePages.dll` | 861,992 | `3B02D69231C817DB` | 必需（同目录） |
| `gpu_ds.dll` | 2,083,840 | `51A9EBA2068643E0` | DS/quality 必需 |
| `data\cntext\cntext_inject.bin` | 1,485,766 | `94876D873E0FF2ED` | 必需（v160） |
| `data\fontdb\fontdb_font2.bin` | 1,197,177 | `117E230033194BDC` | 必需 |
| `data\fontdb\fontdb_extras.bin` | 113 | `9AC6A0A134C5861F` | 必需 |
| `data\fontdb\font1_8x14.bin` | 51,666 | `CB3DD3F215D5D6AF` | 推荐 |
| `uitranslate.bin` | 226 | `651D662597E7872F` | 必需（包根） |
| `play_cn.cmd` / `_dq4env.cmd` | 1,674 / 4,287 | `874F9096…` / `C3311F08…` | 必需（默认启动） |
| `play_cn_ds.cmd` / `_quality` / `_soft` | 2,026 / 2,269 / 1,705 | 见 `staging\PACKAGE_SHA256SUMS_FINAL16.txt` | 推荐 |
| `play_cn_framework.cmd` / `dq4pc_framework.exe` | 2,134 / 1,597,952 | 见清单 | 可选回退 |
| `game\Scph1001.bin` / `game\DQ4_JP.img` | 524,288 / 368,057,424 | 见清单 | 必需 |

完整 62 行清单（含所有未变文件）：`staging\PACKAGE_SHA256SUMS_FINAL16.txt`。
核对命令（包根）：

```powershell
Get-FileHash -Algorithm SHA256 dq4pc.exe
Get-FileHash -Algorithm SHA256 gpu_ds.dll
Get-FileHash -Algorithm SHA256 data\cntext\cntext_inject.bin
```

发布前注意：`dq4pc.exe` / v160 侧车若在 lead 最终构建中重编/重建，哈希会变；
以 `SIZES.csv` 重跑后的值为准（见 `PACKAGE.md` §14）。

---

## 5. 启动方式

| 启动器 | 渲染 | 输出 | 说明 |
|---|---|---|---|
| `play_cn.cmd` | GL（OpenGL） | 1x 256×240 | **默认，日常用**。GPU 失败自动回退软件 |
| `play_cn_ds.cmd` | DuckStation GPU 原生（DS） | 1x | 实验/观感对照；失败自动回退 |
| `play_cn_quality.cmd` | DS | 4x SSAA → 2x（512×480） | 画质档（opt-in）；窗口/F2 512×480，nearest |
| `play_cn_soft.cmd` | 软件 | 1x | 最大兼容（花屏/黑屏时先用它） |
| `play_cn_framework.cmd` | 旧 Framework GL | 1x | 可选回退（FINAL13a，无新功能） |

- 启动器支持环境变量覆盖：`DQ4_ROOT` / `DQ4_BIOS` / `DQ4_IMAGE` / `DQ4_CARD` / `DQ4_CARD2` /
  `DQ4_FW_EXE`；`DQ4_ALLOW_MULTI=1` 允许多开。
- 调试：`play_cn.cmd -dry-run` 只打印命令行；`-nopause` 退出不等待。
- 首次窗口启动会自动生成 `save\states\boot_game_*.bin`（跳过 BIOS 的启动快照），之后启动更快。

---

## 6. 存档位置

| 路径 | 内容 | 说明 |
|---|---|---|
| `save\dq4_cn.mcr` | 1 号记忆卡 | 游戏内正式存档；教会/存档点固定写这里（原作限制） |
| `save\dq4_cn2.mcr` | 2 号记忆卡 | 双卡；标题「继续」可选插槽二读取；游戏内保存不写它 |
| `save\states\slotN.bin` | F5/F9 即时存档（槽 0–9） | 独立文件，不碰记忆卡；F7 切槽 |
| `save\states\boot_game_{cn,jp}.bin` | 启动快照 | 只跳过 BIOS，不含记忆卡 |
| `save\dq4pc.ini` | 设置 | 删除即回默认（不影响存档） |
| `screenshots\` | F2 截图 | 目录自动创建 |

升级/回滚不会动 `save\`；备份整个 `save\` 即备份全部进度。

---

## 7. 双卡（FINAL16 启动器默认开启）

- 启动器总是同时插两张卡（`--memcard` + `--memcard2`），文件不存在时游戏自动创建
  128 KiB 格式化空白卡并立即落盘。
- 标题画面「继续 / 开始冒险」的原生插槽窗口里有「插槽一 / 插槽二」，可选 2 号卡并
  从卡 2 读档进入游戏（列表显示两张卡的冒险书记录）。
- 游戏内教会/存档点保存固定写 1 号卡（DQ4 原作限制），所以 2 号卡主要用于标题读档。
- 不想要双卡：编辑 `_dq4env.cmd` 把 `--memcard2 "%CARD2%"` 去掉（本次打包版没有条件判断，
  是固定传入的）。
- 验证：`--mc-selftest` 71/71 PASS；双卡即时存档 FAILS=0；1 号卡 sha 前后一致、2 号卡未被写坏。

---

## 8. 热键

| 键 | 功能 |
|---|---|
| F1 | 窗口缩放循环（1x–4x；取名覆盖层内 F1 是帮助） |
| F2 | 截图（默认 256×240；quality 512×480；取名覆盖层打开时保存合成图） |
| F3 | 快进（按住；倍率可在设置改） |
| F4 | 暂停 |
| F5 | 即时存档（写 `save\states\slotN.bin`，弹出「即时存档完成」提示） |
| F7 | 切换即时存档槽 0–9（提示「即时存档槽：N」并写回配置） |
| F9 | 即时读档 |
| F10 | 设置面板（默认开启；标题第 4 行「更改设定」是同一面板） |
| F11 / Alt+Enter | 全屏切换 |
| Esc | **不再退出**：关面板 / 取名时清空拼音回退原生假名 / 其他位置无操作 |
| 窗口 X / Alt+F4 | 退出游戏 |

手柄/键盘映射：方向键、ZXCV、回车对应 PS1 手柄；设置面板内可改键。取名覆盖层里
Xbox B=确认、A=取消；键盘 X/K=确认、Z/J=取消。

---

## 9. 已知限制

1. **quality 是「4x 内部超采样 → 2x 输出」**：ABI 显示帧上限 1024×512，没有真 3x/4x 输出；
   窗口按 nearest 放大，不做整帧 linear。
2. **原作 1 号卡槽限制**：游戏内教会/存档点保存固定写 1 号卡；2 号卡只在标题「继续」的
   读档链路可选。这是 DQ4 原版行为，不是 bug。
3. **PGXP 边界**：仅 3D 表面（2D/UI/文字不受影响）；DS 深度缓冲未启用；CPU 构造的片头
   tile 由 tile guard 保护，超长折线（>1025 顶点）回退 native。排障开关：
   `DQ4_PGXP_TILEGUARD=0`、`DQ4_PGXP_NOVERTCACHE=1`、`DQ4_PGXP_HIGHPROJ=1`。
4. **取名后的原生存档链**：中文覆盖层覆盖「输入名字→性别→最终确认→是否记录记忆卡」；
   确认后进入**原生存档槽选择/存档画面**（原版 UI），这是有意的原生交接，不在覆盖层内。
5. **gpu_ds.dll 必须与 exe 同目录**：即使 `--gpu-ds-dll` 指向别处，exe 同目录同名 DLL 优先。
6. **.NET8 单文件**首次启动会解压运行时到 `%TEMP%`（约 0.1 s，之后复用）；`%TEMP%` 不可写时
   取名数据回退到 `data\nameinput\`（若随包提供）。
7. **Framework 回退版**是 FINAL13a 旧程序：没有双卡/4x/新版取名弹窗/标题设置入口，只作
   老系统或 .NET8 无法启动时的排障。它不认识 `--memcard2`（未知参数会 exit 2），所以
   `play_cn_framework.cmd` 特意不传该参数。
8. **ESC 行为**：FINAL14d 起 ESC 不再退出（避免误触），退出请用窗口 X/Alt+F4。
9. **DuckStation 许可证**：`gpu_ds.dll` 及派生源码为 CC BY-NC-ND-4.0，仅个人本地自用，
   不发布、不分发。

---

## 10. 验证摘要（FINAL16 预整合 + 组件实测）

| 项目 | 结果 |
|---|---|
| CN 5/5（v159/v160 侧车） | **PASS 5/5**（soft 34.9s / GL 42.2s / DS 40.0s；结束帧/计数器不变） |
| 取名弹窗排版（1x / 512×480） | 实帧与交付图逐字节相同；离屏断言 **124 PASS / 0 FAIL**；底层透字率 → **0%** |
| 标题设置入口 | Down×3+○ → 面板打开（`[panel] open frames=4398`）；ESC 关闭回标题；原生插槽窗仍可用 |
| 战斗残字 A/B | 481 帧中 30 帧、321 帧中 21 帧差异，全部落在修复窗口（残句→完整句），其余逐字节相同 |
| 双卡 | `--mc-selftest` 71/71 PASS；双卡 quickstate FAILS=0；标题/继续 2 号卡读档通过 |
| 4x quality | CN 5/5 PASS；97 张中 **92 张 512×480**（5 张首帧/回退 256×240）；菜单背景 1x-equiv 梯度 0.995（不软）；文字梯度 0.99–1.04（不糊） |
| PGXP v2 | 日志 `vertcache=on tileguard=on highproj=off`；片头无白线伪影；`DQ4_PGXP_NOVERTCACHE=1` 可回退 |
| 窗口/操作 | F2 256×240（默认）/512×480（quality）、F5/F9、F1/F7、ESC 后进程存活、60fps、exit=0 |
| 默认 1x 观感 | FINAL15 基线 vs FINAL14e：soft/GL/DS 各 97/97 PNG + 2/2 RAM dump 逐字节相同（FINAL16 只改取名/标题/战斗/文本路径） |

> 本版未做真机/用户验收，以上为开发侧实测；最终以 lead/用户实机为准。

---

## 11. 回退

| 场景 | 做法 |
|---|---|
| 回 FINAL14e/15 | 恢复 `apply.ps1` 的备份目录；或换回旧 `dq4pc.exe` + `gpu_ds.dll` + `cntext_inject.bin` + 旧启动器 |
| 回旧文本 v158 | 恢复 `data\cntext\cntext_inject.bin` 备份（v158 1,485,454 B） |
| 关掉 quality | 用 `play_cn.cmd`（默认 1x） |
| 关掉双卡 | `_dq4env.cmd` 里去掉 `--memcard2` 参数 |
| 设置异常 | 关游戏后删除 `save\dq4pc.ini`（回默认，不动记忆卡） |
| 花屏/黑屏 | 先用 `play_cn_soft.cmd`；再试 `play_cn_framework.cmd` |

---

## 12. 体积与文件构成

| 层级 | 文件数 | 大小 |
|---|---:|---:|
| 最小运行集（默认 GL） | 10 | 537,212,096 B = 512.33 MiB |
| 最小运行集 + DS/quality | 14 | 539,301,936 B = 514.32 MiB |
| 标准发布包 | 19 | 539,496,983 B = 514.50 MiB |
| 完整发布包（含回退/文档/文本/快照） | 70 | 558,622,644 B = 532.74 MiB |
| 增量更新包（不含镜像） | 10 | 168,674,356 B = 160.86 MiB |

镜像 `game\DQ4_JP.img` 351.01 MiB 占主要体积；程序 157.43 MiB；中文必需数据合计约
3.39 MiB（侧车 1.42 + 主字库 1.14 + 8×14 字模 0.05 + 补充字模 + CodePages 0.82 + uitranslate 226 B）。

---

*完整逐文件清单/必需性/字节/sha：`SIZES.csv`；打包执行步骤：`PACKAGE.md`；方法与证据：`REPORT.md`。*


## 10. 取名存档热修（2026-12-06 18:00）

- 修复 FINAL16 标题设置入口 hook 干扰取名「记录冒险之书？」提示，导致答「是」实际走「否」、不写卡的问题。
- 热修 exe：165,079,170 B，sha256 9FD904AC0186EFA84B5C4A2DAF40C0663AA54162B0D792BA3E97A90DDE59D6C8。
- 实测真实窗口：答「是」→ 原生存档槽选择 → 新增 BISLPMP86916DQ4-S02，continue 可见新书；既有存档块 0 字节变化。
