# ui-systemmenu-fix STATUS（交付摘要）

- 日期：2026-12-08（Asia/Shanghai）；任务：修「设置面板按 Down 弹出 Windows 标题栏系统菜单」
- **唯一写入范围**：`build\tmp\ui-systemmenu-fix\`（结束时复核：`pcport\src`、`pcport\build`、`final-lite-merge\`、
  live `D:\DQ4_PC_CN` 在任务期间均无本任务写入；未写其它 agent 目录；未部署 D）
- 基座：`build\tmp\final-lite-merge\build\src` + 包 `bin\final`（exe `819DC04E…`）

## 结论

| 项 | 结果 |
|---|---|
| 根因 | F10 是 Windows「激活菜单栏」系统键；游戏 Form 无菜单栏且 `OnKeyDown` 的 F10 分支未 `e.Handled` → `WM_SYSKEYDOWN(VK_F10)` 交给 `DefWindowProc` → `WM_SYSCOMMAND(SC_KEYMENU)` → `WM_ENTERMENULOOP`，之后按 Down 即弹出**窗口系统菜单**（还原/移动/大小/关闭）。Alt 轻按/Alt+Space 经 `WM_SYSCHAR`→`SC_KEYMENU` 是第二路径。 |
| 修复 | 仅 `src\win.cs` 4 段：F10 KeyDown/KeyUp 都消费（面板仍在 KeyUp 打开）；窗口层在 Alt+Enter 之后吞 `SC_KEYMENU` 与 `WM_SYSCHAR/WM_SYSDEADCHAR`；`DQ4_SYSMENU_GUARD=0` 可回退。只保留 Alt+Enter 全屏；手柄代码零改动。 |
| 候选 exe | `bin\cand\dq4pc.exe` sha256 **`8F679F54658BB60442C6956D39A11657863B9BFA71F4BAFDCF12474716E5F3E0`**，166,131,814 B（SC/.NET8/R2R，与基座同 pipeline；R2R 产物 89,800,704 B 实证） |
| 验证 | 候选：F10→Down→Down→ESC、F10 重开、Alt+Enter、F11、F8、Alt+Space、原生入口（--panel-open）全 PASS，**menu flags 全程 0x0**；1x/4x/GL(Intel Arc GL3.3) PASS；包形态集成（基座 DLL+data 同目录，native SPU+GL 1x）PASS；回退开关实测恢复 flags=0xC。回归：panel-selftest 172/172、keybind-selftest 72/72（base=cand）；面板 5 页渲染 base vs cand **逐像素相同 5/5**。 |
| 复现（base 819DC04E） | F10 后 UI 线程 `GetGUIThreadInfo` flags=**0xC**（GUI_INMENUMODE\|GUI_SYSTEMMENUMODE, menuOwner=游戏窗口）；Down 前后面板截图**同 sha256（冻住）**；WinForms 等价复现记录 `WM_SYSCOMMAND 0xF100 → WM_ENTERMENULOOP → Down → WM_INITMENUPOPUP(高字=1=系统菜单)`。 |
| 边界 | 未实机物理键盘/手柄人工试玩（自动化用 PostMessage+外部菜单探测，与项目既有 window smoke 一致）；未跑 8x/长 FPS/全场景矩阵；未部署 D/live。 |

## 交付物（本目录）

```
build\tmp\ui-systemmenu-fix\
├─ REPORT.md                    报告（= bin\cand\docs\REPORT.md）
├─ STATUS.md                    本文件
├─ SHA256SUMS.txt               顶层交付件哈希
├─ bin\cand\                    ★ 候选包
│  ├─ dq4pc.exe                 候选 exe 8F679F54…（166,131,814 B）
│  ├─ ui-systemmenu-fix_vs_final-lite-merge.patch   源码补丁（仅 win.cs，4 段）
│  ├─ README.md                 部署/回退/复跑说明
│  ├─ SHA256SUMS.txt
│  ├─ docs\REPORT.md
│  ├─ src\win.cs                修复后完整 win.cs（2D0CA669…）
│  ├─ tools\                    build_exe.ps1 / make_patch.py / run_window.ps1 / MenuDetect.ps1 / collect_evidence.ps1 / verify_patch.py
│  └─ evidence\                 复现+修复日志、截图、自测、渲染对比、源码审计、patch 校验、哈希
├─ rollback\
│  ├─ dq4pc_final-lite-merge_819DC04E.exe   回退基座 exe（819DC04E…）
│  ├─ README.md / SHA256SUMS.txt
├─ patch\ui-systemmenu-fix_vs_final-lite-merge.patch
├─ out\sc_r2r\dq4pc_merged.exe   构建产物（= bin\cand\dq4pc.exe）
├─ build\src\                    修复后源码树（61 .cs；相对基座仅 win.cs 改）
├─ tools\                        全流程脚本（含验证构建/补丁生成/窗口键序驱动）
└─ work\                         窗口测试 runs / WinForms 探针 / 验证构建（非交付）
```

## 回退

1. 行为级（不换 exe）：启动前 `DQ4_SYSMENU_GUARD=0`（实测恢复旧现象）。
2. 换 exe：`rollback\dq4pc_final-lite-merge_819DC04E.exe` 覆盖候选。
3. 源码：`patch -R -p1 < patch\ui-systemmenu-fix_vs_final-lite-merge.patch`（仅 win.cs 4 段）。

## 复跑

`tools\build_exe.ps1 -R2R` → `tools\run_window.ps1 -Exe <exe> -Tag <唯一名> -Scenario f10down|panelopen|altspace -Scale 1..4 [-GpuHw]`
→ `tools\collect_evidence.ps1`；补丁一致性 `python tools\verify_patch.py`（PATCH_VERIFY PASS）。
