# ui-systemmenu-fix 报告：设置面板按 Down 弹出 Windows 标题栏系统菜单

- 日期：2026-12-08（Asia/Shanghai）
- 子任务：`ui-systemmenu-fix`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`build\tmp\ui-systemmenu-fix\`
  **未写** live `D:\DQ4_PC_CN`、`pcport\src`、`pcport\build\dq4pc.exe`、镜像/BIOS/存档/字库/译文/宽屏，未写其它 agent 目录。
  结束时 live D exe 实测仍为 `819DC04E…`（166,131,814 B，2026-12-08 10:18:32），未被本任务改动。
- 基座：`build\tmp\final-lite-merge\build\src`（61 个 .cs）+ 包 `build\tmp\final-lite-merge\bin\final`（exe sha256 `819DC04E…`）
- 交付候选：`bin\cand\dq4pc.exe`
  sha256 **`8F679F54658BB60442C6956D39A11657863B9BFA71F4BAFDCF12474716E5F3E0`**，166,131,814 B
  （SC 单文件 / win-x64 self-contained / .NET 8.0.428 / PublishReadyToRun，参数与基座同 pipeline；
  `obj\…\R2R\dq4pc_merged.r2r.dll` = 89,800,704 B，与基线 R2R 产物同尺寸，R2R 实证）

## 0. 结论

| 项 | 结果 |
|---|---|
| 根因 | **F10 是 Windows 的「激活菜单栏」系统键**。游戏 Form 没有菜单栏、`OnKeyDown` 里 F10 走 UI 热键分支时**没有 `e.Handled`**，`WM_SYSKEYDOWN(VK_F10)` 落到 `DefWindowProc` → `WM_SYSCOMMAND(SC_KEYMENU)` → `WM_ENTERMENULOOP` 进入菜单模式；此时按 Down/方向键就会弹出**窗口标题栏系统菜单**（还原/移动/大小/关闭）。 |
| 第二泄漏路径 | 轻按 Alt 松开、Alt+Space（以及 Alt+字母产生的 `WM_SYSCHAR`）同样会经 `SC_KEYMENU` 进入菜单模式；面板打开时按 Down 也会弹系统菜单。原生入口（游戏内菜单）打开面板、不按 F10 时**不触发**（base 实测 menuDetected=False）。 |
| 修复 | `win.cs` 4 处（1 个文件）：① F10 `KeyDown`/`KeyUp` 都消费（面板仍在 KeyUp 打开）；② 窗口层在 Alt+Enter 之后兜底吞掉 `WM_SYSCOMMAND(SC_KEYMENU)`；③ 静默吞掉 `WM_SYSCHAR`/`WM_SYSDEADCHAR`；④ `DQ4_SYSMENU_GUARD=0` 环境变量可运行时回退。**只保留 Alt+Enter 全屏**。手柄输入路径零改动。 |
| 复现（base 819DC04E） | F10 后游戏 UI 线程 `GetGUIThreadInfo` flags=**0xC**（GUI_INMENUMODE\|GUI_SYSTEMMENUMODE，menuOwner=游戏窗口）；面板窗口画面在按 Down 前后**逐像素相同**（Down 被系统菜单吃掉）。WinForms 等价复现记录到完整消息序列（见 §2.2）。 |
| 修复验证（候选） | F10→Down→Down→ESC、F10 重开、Alt+Enter、F11、F8、Alt+Space、原生入口（`--panel-open`）全部 PASS；**所有场景 menu flags 全程 0x0**，无 `SC_KEYMENU`/`WM_ENTERMENULOOP`/`WM_INITMENUPOPUP`；1x/4x/GL(Intel Arc, GL3.3) 均 PASS；包形态（基座 DLL+data 同目录，native SPU+GL 1x）同样 PASS。 |
| 回归门禁 | `--panel-selftest` **172/172 PASS**（base 与候选一致）；`--keybind-selftest` **72/72 PASS**（一致）；面板 5 页离屏渲染 base vs 候选**逐像素相同（5/5 同 sha256）**。 |
| 回退 | 环境变量 `DQ4_SYSMENU_GUARD=0` 实测恢复 bug 现象（flags=0xC）；或换回 `rollback\dq4pc_final-lite-merge_819DC04E.exe` / 反向打 patch。 |

## 1. 复现方法与证据

### 1.1 真实 exe（base 819DC04E，窗口模式，1x/3x）

窗口模式启动（`--window`，soft/GL 渲染，加载 `p0-qa-merge\states\state_town1.bin`），向游戏窗口 `PostMessage`
F10 按下/抬起（`WM_SYSKEYDOWN/UP, VK=0x79, sc=0x44`），再投 Down（`WM_KEYDOWN/UP, VK=0x28`），
外部每 150ms 用 `GetGUIThreadInfo(游戏窗口线程)` 读菜单状态：

`evidence\repro_base819DC04E_menu_probe_f10down_s3.txt`（节选）：

```
11:07:15.159 [post] WM_SYSKEYDOWN vk=0x79 sc=0x44 ...
11:07:15.266 [post] WM_SYSKEYUP   vk=0x79 sc=0x44 ...
11:07:16.077 [menu] after-F10  flags=0xC inMenu=True sysMenu=True popupMenu=False owner=0xAA0024 active=0xAA0024
11:07:16.592 [menu] after-Down1 flags=0xC inMenu=True sysMenu=True popupMenu=False owner=0xAA0024
11:07:17.882 [menu] after-ESC-close flags=0xC ...          <- 系统菜单模态循环拥有键盘，面板/ESC 均失效
...
11:07:24.658 [menu] after-AltSpace flags=0xC ...           <- Alt+Space 也能弹系统菜单
```

- `0xC` = `GUI_INMENUMODE(0x4) | GUI_SYSTEMMENUMODE(0x8)`，`hwndMenuOwner` 就是游戏窗口句柄 → **标题栏系统菜单**。
- 面板截图 `base819DC04E_3x_01_panel_open.png` 与按 Down 后 `base819DC04E_3x_02_after_down1_frozen.png`
  **sha256 同为 `4B247D8079558ADD…`（逐像素相同）**：Down 没有进入面板，被系统菜单吃掉。
- 原生入口路径（`--panel-open`，无 F10）base 实测 menuDetected=False → 本 bug 需要 F10（或 Alt 菜单键）激活菜单模式。

### 1.2 Win32 消息序列（最小 WinForms 等价复现）

用与 `GameForm` 相同配置的 WinForms 探针（`Sizable`、`KeyPreview`、无 Menu、F10 在 KeyUp 开面板、
完全照抄 `OnKeyDown/OnKeyUp` 分支）投递同样的消息，逐条记录窗口过程收到的消息
（`evidence\probe_base.log`，完整源码 `evidence\probe_Program.cs`）：

```
WM_SYSKEYDOWN  w=0x79 (VK_F10)            <- F10 按下
[keydown] F10 not consumed (ui-key path)  <- 游戏 KeyDown 未设置 e.Handled
WM_SYSKEYUP    w=0x79                     <- F10 抬起
[keyup] F10 -> OpenSettingsPanel          <- 面板在 KeyUp 打开
WM_SYSCOMMAND  w=0xF100  (SC_KEYMENU)     <- DefWindowProc 请求进入菜单模式
WM_ENTERMENULOOP                          <- 进入菜单模式（模态循环）
WM_MENUSELECT
WM_KEYDOWN     w=0x28 (Down)              <- 面板已开，按 Down
WM_INITMENUPOPUP l=0x10000                <- lParam 高字=1 => 窗口(系统)菜单弹出！
WM_MENUSELECT
WM_UNINITMENUPOPUP ...
```

对照实验（同一探针）：

| 探针变体 | F10 消费 | 窗口层守卫 | F10→Down 结果 |
|---|---|---|---|
| base（等价当前游戏） | 否 | 无 | `SC_KEYMENU`+`ENTERMENULOOP`+`INITMENUPOPUP(系统菜单)`，复现 |
| fixf10 | KeyDown `Handled=true` | 无 | 无 `SC_KEYMENU`，Down 正常 |
| fixsyscmd | 否 | 吞 `SC_KEYMENU` | 无菜单循环，Down 正常 |
| native（不经 F10） | — | 无 | 无菜单（原生入口本来不触发） |
| altclosed / altspace（面板关闭/打开） | — | 无 | 轻按 Alt 松开 → `SC_KEYMENU`；Alt+Space → `WM_SYSCHAR` → `SC_KEYMENU` → Down 弹系统菜单 |
| guardseq（本修复组合） | 是 | 吞 `SC_KEYMENU`+`WM_SYSCHAR` | 全序列 0 菜单消息 |

> 结论：`WM_SYSKEYDOWN(VK_F10)` 未消费 → `WM_SYSCOMMAND(SC_KEYMENU)` → `WM_ENTERMENULOOP`；
> 之后 **Down 打开窗口系统菜单**（`WM_INITMENUPOPUP` 高字=1 是窗口菜单的标志）。
> `WM_SYSCHAR` 是 Alt+Space/Alt+字母路径的必经泄漏点（`TranslateMessage` 独立投递，即使 KeyDown 已 Handled 也会来）。

## 2. 修复（仅 `src\win.cs`，相对基座 4 段）

完整补丁：`bin\cand\ui-systemmenu-fix_vs_final-lite-merge.patch`（6,448 B，sha256 `4ADA3D21…`）。
把补丁应用到基座源码树后得到的 `src\win.cs` 与 `build\src\win.cs` **逐字节相同**
（`tools\verify_patch.py` → `PATCH_VERIFY PASS`，两份 sha256 均为 `2D0CA669…`；证据 `evidence\patch_verify.txt`）。

1. `Win32` 常量：新增 `WM_SYSCHAR=0x0106`、`WM_SYSDEADCHAR=0x0107`、`WM_SYSCOMMAND=0x0112`、`SC_KEYMENU=0xF100`。
2. `GameWindow` 静态开关：`sysMenuGuard = Env("DQ4_SYSMENU_GUARD") != "0"`（默认开，可运行时回退）。
3. `OnKeyDown`：F10 一律 `e.Handled=true; e.SuppressKeyPress=true; return;`（只吞系统键语义；
   面板仍在 `OnKeyUp` 打开，热键行为不变）。放在 `IsUiKey` 早退之前，保证 F10 的 `WM_SYSKEYDOWN` 不再进 DefWindowProc。
4. `OnKeyUp`：F10 分支同样 `e.Handled=true; e.SuppressKeyPress=true;` 后 `OpenSettingsPanel()`，窗口层完全看不到 F10。
5. `HandleNativeMessage`（`GameForm.WndProc` 在 `base.WndProc` 之前调用）：Alt+Enter 全屏分支**保持最先处理**；
   其后 `sysMenuGuard` 打开时：
   - `WM_SYSCOMMAND` 且 `(wParam & 0xFFF0)==SC_KEYMENU` → 吞掉并记一行 `[window] swallow SC_KEYMENU`；
   - `WM_SYSCHAR / WM_SYSDEADCHAR` → 静默吞掉（Alt+Enter 消费 SYSKEYDOWN 后同样会产生一条 SYSCHAR，也一并挡住）。

设计取舍：

- **不吞 `WM_SYSKEYDOWN`**（除 F10 在 WinForms 层消费外）：面板第 3 页录制 Alt+组合键需要 `KeyDown` 带 Alt 修饰；
  若窗口层吞 SYSKEYDOWN 会把面板改键功能弄坏。泄漏点是 `SYSCHAR`/`SC_KEYMENU`，只在窗口层堵这两个。
- **只保留 Alt+Enter**：它在守卫之前已 `ToggleFullscreen()` 并 `return`；Alt+F4/Alt+Tab 不是 `SC_KEYMENU`，不受影响。
- 覆盖层（设置面板/取名/退出确认）都走同一个窗口过程守卫，所以面板、覆盖层打开时系统键全部吞掉；
  覆盖层里的普通按键仍走原 `KeyDown` 状态机，逻辑零改动。
- 手柄：XInput 轮询 / `PollPanelGamepad` / `Panel.HandlePad` 一行未动，不受窗口消息守卫影响。

## 3. 验证（全部为本包候选 exe）

测试方法同 §1.1（PostMessage 投递真实 Win32 键消息 + 外部 `GetGUIThreadInfo` 探测 + 游戏自身日志 + 窗口截图），
每个场景独立进程、独立目录、独立配置（唯一 tag），退出码均为 0。
明细：`bin\cand\evidence\cand_*_summary.json / _menu_probe.txt / _run.log`。

| # | 场景（候选 exe） | 结果 | 证据 |
|---|---|---|---|
| 1 | **F10 → Down → Down**（1x soft） | **PASS**：menu 全程 `0x0`；`[panel] open`；Down 依次切换页 0→1→2；无 `SC_KEYMENU/MENULOOP/MENUPOPUP` | `cand_f10down_s1_summary.json`、`fixed_winmsg_f10down_s3.txt`、`cand_1x_02/03_*.png` |
| 2 | F10 → Down → Down（**4x**） | PASS，同上；4x 帧 1024x960 正常 | `cand_f10down_s4_*`、`cand_4x_*.png` |
| 3 | F10 → Down（**GL 渲染器 1x**，Intel Arc GL3.3，与用户默认启动器一致） | PASS：`[graphics] renderer=gpu`，menu 0x0，面板开/关、F8、全屏均正常 | `cand_f10down_gl_s1_summary.json` |
| 4 | **原生入口**（`--panel-open`，不按 F10）→ Down×2 → ESC | PASS：menu 0x0，面板页 0→1→2，ESC 关闭 | `cand_panelopen_s3_*`、`fixed_winmsg_panelopen_s3.txt` |
| 5 | 面板打开时 **Alt+Space**（base 会弹系统菜单） | PASS：`WM_SYSCHAR` 被吞，menu 0x0，面板仍响应 Down | `cand_altspace_s3_*`、`fixed_winmsg_altspace_s3.txt` |
| 6 | 设置导航正常（键盘） | PASS：Down 让页焦点 0→1→2；截图 01/02/03 内容不同（面板页切换）；ESC 关闭（04 截图回到游戏） | `cand_1x_01/02/03/04_*.png` |
| 7 | **Alt+Enter 全屏** 开/关 | PASS：日志 `[window] fullscreen on` / `off`（每轮出现 2 次 = Alt+Enter + F11） | `cand_f10down_s1_run.log` |
| 8 | **F10 开/关面板**（重开） | PASS：`[panel] open` 两次、`[panel] close` 两次 | 同上 |
| 9 | **ESC 关闭面板** | PASS：`[panel] close -> resumed`；ESC 不再退出游戏（既有行为不变） | 同上 |
| 10 | **F8 语言切换** | PASS：`[lang] mode CN -> JP` → `JP -> CN`（两次，切回） | 同上 |
| 11 | **回退开关** `DQ4_SYSMENU_GUARD=0` | 按预期恢复旧行为：F10 后 menu flags=**0xC**（证明开关有效、可回退） | `cand_rollback_s3_summary.json`、`cand_rollback_s3_menu_probe.txt` |
| 12 | 无回归：面板/键位自测（headless） | base 与候选均 **panel 172/172 PASS、keybind 72/72 PASS**（含面板手柄导航 HandlePad 用例） | `base819DC04E_*_selftest.txt`、`cand_*_selftest.txt` |
| 13 | 无回归：面板渲染 | 5 页离屏渲染 base vs 候选 **5/5 逐像素相同（sha256 全等）** | `panel_render_compare.json`、`panel_render_*_page*.png` |
| 14 | 源码审计 | 61 个 .cs 中 **仅 `win.cs` 变化**，其余 **60/60 逐字节相同**（无删除/新增） | `source_audit.json` |
| 15 | **包形态集成**：把候选 exe 放进"基座 DLL+data 同目录"的包（`gpu_ds.dll`/`spu_ds.dll`/`uitranslate.bin`/`data\fontdb`/`data\cntext`），1x GL + **native SPU** 跑 F10→Down 全序列 | PASS：`[spu-native] native SPU backend active`、`[gpu-hw] enabled Intel Arc GL3.3`、menu 0x0、面板开/关、F8、全屏×2 正常，exit=0 | `pkg_cand_gl_s1_summary.json`、`pkg_cand_gl_s1_run.log`、`fixed_winmsg` 同源构建 |
| 16 | 补丁可复现 | 补丁应用到基座源码后与 `build\src\win.cs` **逐字节相同** | `patch_verify.txt`（`PATCH_VERIFY PASS`） |

关键修复日志（`fixed_winmsg_f10down_s3.txt`，候选，完整序列）：

```
WM_SYSKEYDOWN w=0x79 (F10)      <- 被 OnKeyDown 消费，窗口层收不到后续菜单激活
WM_SYSKEYUP   w=0x79            <- 面板在 KeyUp 打开
WM_KEYDOWN    w=0x28 (Down)  -> [panelkey] Down page=1 open=1    <- 面板导航
WM_KEYUP      w=0x28
WM_KEYDOWN    w=0x28 (Down)  -> [panelkey] Down page=2 open=1
WM_KEYUP      w=0x28
WM_KEYDOWN    w=0x1B (ESC)   -> [panelkey] Escape open=0        <- 面板关闭
WM_SYSKEYDOWN w=0xD (Alt+Enter) -> consumed (fullscreen)        <- 只保留的系统热键
WM_SYSCHAR    w=0xD             -> consumed（否则会漏给 DefWindowProc）
WM_KEYDOWN/UP w=0x77 (F8) x2    -> [lang] CN->JP->CN
WM_SYSKEYDOWN w=0x12 (Alt) / w=0x20 (Space) + SYSCHAR -> SYSCHAR consumed，无 SC_KEYMENU
```
（`[panelkey]` 是验证构建的临时诊断日志，交付 exe 已移除；`fixed_winmsg_*` 来自同源验证构建
`work\builds\verify_plain_with_diag`，sha256 `B736B565…`；交付构建 sha256 `8F679F54…` 与其源码一致，仅去掉诊断。）

## 4. 边界 / 未做

1. **未改动 live D**：`D:\DQ4_PC_CN\dq4pc.exe` 仍为 `819DC04E…`（166,131,814 B，时间戳 2026-12-08 10:18:32）。
2. 自动化用 `PostMessage` 投递 Win32 键盘消息（与项目既有 window smoke 相同做法），**不是物理键盘/SendInput**；
   建议用户实机 F10 → Down 一次确认（本修复不依赖输入来源，消息序列已覆盖真实窗口过程）。
   包形态集成测试（native SPU + GL + 基座 DLL/data，见 §3 第 15 行）已通过，仍未做实机人工手感。 
3. **手柄未实机测试**（本环境无手柄输入）；补丁不触碰 XInput/手柄代码，面板自测 172 项（含 D-Pad 导航逻辑）base/cand 一致 PASS。
4. 未跑大矩阵：只跑设置面板链路 1x/4x/GL + 原生入口 + Alt+Space + 回退开关；未跑 8x、长 FPS、全场景 CN 5/5。
5. 行为变化（按需求“只保留 Alt+Enter 全屏”）：游戏窗口内**轻按 Alt / Alt+Space 不再弹标题栏系统菜单**；
   标题栏图标/右键仍可打开系统菜单（鼠标路径未改）。需要旧行为时设 `DQ4_SYSMENU_GUARD=0`。
6. 未提交/合并到任何公共源码树；只交付本目录与 patch。

## 5. 交付物

```
build\tmp\ui-systemmenu-fix\
├─ bin\cand\
│  ├─ dq4pc.exe                         ★ 候选 exe 8F679F54…（166,131,814 B）
│  ├─ ui-systemmenu-fix_vs_final-lite-merge.patch   源码补丁（仅 win.cs，4 段）
│  ├─ README.md                         部署/回退/复跑说明
│  ├─ docs\REPORT.md                    本报告
│  ├─ src\win.cs                        修好后的完整 win.cs（与 patch 等价，便于比对）
│  ├─ tools\                            build_exe.ps1 / make_patch.py / run_window.ps1 / MenuDetect.ps1
│  └─ evidence\                         复现+修复日志/截图/自测/渲染对比/源码审计/哈希
├─ rollback\
│  ├─ dq4pc_final-lite-merge_819DC04E.exe   回退 exe（基座原版）
│  └─ README.md
├─ patch\ui-systemmenu-fix_vs_final-lite-merge.patch
├─ out\sc_r2r\dq4pc_merged.exe          构建产物（= bin\cand\dq4pc.exe）
├─ build\src\                           修复后源码树（61 .cs + csproj + perfdiag.cs）
├─ tools\                               全流程脚本（可复跑）
└─ work\                                窗口测试 runs / 探针 / 验证构建（非交付）
```

## 6. 回退

| 场景 | 操作 |
|---|---|
| 部署后想立刻回退行为（不换 exe） | 设置环境变量 `DQ4_SYSMENU_GUARD=0` 后启动（实测恢复 flags=0xC） |
| 回退到基座 exe | 用 `rollback\dq4pc_final-lite-merge_819DC04E.exe` 覆盖候选 `dq4pc.exe`（sha256 `819DC04E…`） |
| 回退源码 | 在源码树执行 `patch -R -p1 < bin\cand\ui-systemmenu-fix_vs_final-lite-merge.patch`（或 `git apply -R`） |
| 回退构建 | 用 `tools\build_exe.ps1 -R2R` 从 `build\src` 重建；或直接用基座 `build\tmp\final-lite-merge\build` 重建 |

## 7. 复跑入口

```powershell
# 构建（.NET 8.0.428 portable SDK，同基座参数，R2R）
build\tmp\ui-systemmenu-fix\tools\build_exe.ps1 -R2R

# 复现 / 验证（窗口模式 + PostMessage 键序 + GetGUIThreadInfo 系统菜单探测）
#   -Exe 可指向基座 819DC04E 复现，或候选 exe 验证；-Scenario f10down|panelopen|altspace；-Scale 1..4
build\tmp\ui-systemmenu-fix\tools\run_window.ps1 -Exe <exe> -Tag <唯一名> -Scenario f10down -Scale 3

# 回归门禁 + 证据打包
build\tmp\ui-systemmenu-fix\tools\collect_evidence.ps1
```
