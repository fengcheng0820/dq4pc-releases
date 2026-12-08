# FINAL-UI 合并报告（nameui-clean C65 树 + settings-rework 面板重做）

- 角色：`final-ui-merge`（delegated by `lead`）
- 工作目录：`D:\dq4-kit\dq4-port\pcport`
- 唯一写入：`build\tmp\final-ui-merge\`（未改 live `pcport\src` / `pcport\build\dq4pc.exe` / `D:\DQ4_PC_CN`
  / 镜像 / 用户存档 / 其它 agent 目录）
- 日期：2026-12-07 15:36–（Asia/Shanghai）

## 0. 一句话结论

以 **C65 树**（`build\tmp\nameui-clean\src`，= namefont-merge E037 树 + nameinput 清理；
exe `C65AAD13…`）为基线，逐 hunk 应用 **settings-rework** 的 `settings.cs` + `win.cs` 改动
（45 + 2 = **47 hunk，0 rejected / 0 fuzz**），构建出最终 UI 候选：

> `bin\sc\dq4pc_finalui.exe` / 包内 `dq4pc.exe`
> **sha256 `709EF3AE427E5E140EA9CCD40B85061DAD9937817EF4ADFCA7803CECF3367686`，165,914,733 B**
> （SC / R2R / single-file，.NET 8 win-x64；publish 日志无 warning / error）

合并树只改了 **2 个源文件**（`settings.cs`、`win.cs`），nameinput/font 修复逐字节保留；
门禁全绿（panel-selftest 172、nameui 136、CN 5/5×4 档、JP title 逐字节、menu townC、font2 5 窗口
1288/1288 帧、nameflow 20/20、name8 25/25、ESC 9/9、F5/F9+双卡、窗口 60fps + F2 尺寸矩阵）。

## 1. 基座 / 候选 / 输入

| 输入 | 路径 | 指纹 |
|---|---|---|
| C65 基线树 | `build\tmp\nameui-clean\src`（59 文件 = 57 + gen/2） | exe `C65AAD13…`（165,877,876 B） |
| C65 基线 exe | `build\tmp\nameui-clean\bin\sc\dq4pc_nuiclean.exe` | `C65AAD13E20E6126B2EED11AF3A8996BE33FF38E5B93C807278404AE0B0DA827` |
| settings-rework 候选 | `build\tmp\settings-rework\deliver\dq4pc_settings_rework.exe` | `EF08AED3647602BFA4EE2E6FA32CE9878F9934C07E9025DC28EB23F693AA3E16`（165,873,829 B） |
| settings patch（vs FINAL24） | `build\tmp\settings-rework\deliver\settings_rework_vs_FINAL24.patch` | `C629B032…`，109,063 B，47 hunk（45 settings.cs + 2 win.cs） |
| settings-rework 全量树（对照） | `build\tmp\settings-rework\src` | 只与 FINAL24 差 settings.cs/win.cs |

C65 树 = FINAL24 + namefix + name8 + font1atlas v2 + font2partial v3 + nameui-clean；
与 FINAL24 的树级差异为 7 个文件：
`f2menu12.cs / font1atlas.cs / font_service.cs / gpu_hw.cs / interp.cs / nameinput.cs / win.cs`
（settings.cs 两边本来逐字节相同）。

## 2. 逐 hunk 合并（settings patch → C65 树）

### 2.1 settings.cs：直接应用，0 偏移

C65 树的 `settings.cs` sha256 = FINAL24 树的 `settings.cs`（`219DAD49…`），
patch 45 个 hunk 全部原位、严格上下文匹配通过。

### 2.2 win.cs：+13 行偏移（namefix 的既有改动导致）

C65 树的 `win.cs` 含 namefix 的 3 处改动（GenderBackdrop 零拷贝合成、合成背景绘制/F2 截图分支），
共比 FINAL24 多 13 行，位于 patch 两个 win.cs hunk（FINAL24 行 4707 / 4812）**之前**。
两个 hunk 的上下文与 C65 内容逐字匹配，只需把 hunk 行号整体 +13：

| hunk（FINAL24 行号） | 内容 | C65 实际行号 | 结果 |
|---|---|---|---|
| `@@ -4707,17 +4707,35 @@` | `--panel-script close` 改为走保存确认 + 日志加 dirty/dlg/dfocus/closed | 4720 | OK |
| `@@ -4812,11 +4830,13 @@` | `OnSettingsChanged`：`cfg.ShowOverlay = Settings.Hud`（HUD 半即时修复）+ changed 日志加 hud | 4825 | OK |

应用工具：`tools\apply_patch.py`（严格字节/上下文匹配；原样用于 settings.cs，win.cs 用
`patch\settings_rework_vs_C65_offsets.patch`（只改两个 hunk 行号））。

### 2.3 树级合并结果（`tools\merge_audit.py`，日志 `logs\merge_audit.txt`）

```
merged vs C65(nameui-clean): 59 files vs 59 files
  only-in-first: (none)  only-in-second: (none)
  differing: ['settings.cs', 'win.cs']          <-- 只新增 2 文件差异
  nameinput.cs hash merged=8954bf7a568d c65=8954bf7a568d equal=True
C65 vs FINAL24 (pre-settings baseline):
  differing: f2menu12.cs font1atlas.cs font_service.cs gpu_hw.cs interp.cs nameinput.cs win.cs
merged vs settings-rework: differing = 同上 7 文件（settings.cs 两边相同；win.cs = C65 namefix + settings 改动）
```

哈希核对：

| 文件 | merged（本候选） | 对照 |
|---|---|---|
| `settings.cs` | `E32412950CD9354FC89D06BFBB9519A9AE6C986D574D26998FD3D82A3CBEDB0F` | = settings-rework `src\settings.cs`（逐字节相同） |
| `win.cs` | `6A24ED75EBB4A3CD53A30CB477FB67EC38BE4AADCE7793DD9D1B7092EA504C0A` | = C65 `win.cs`(3533CA19…) + 2 hunk settings 改动 |
| `nameinput.cs` | `8954BF7A568D4AF42191A18D758CA53ACB7D4BD627B47106625226530C183919` | = C65 `nameinput.cs`（nameui-clean 清理原样保留） |
| 其它 56 文件 | — | 与 C65 逐字节相同 |

### 2.4 可重放 patch

`patch\final_ui_vs_nameui-clean.patch`（109,210 B，sha256 `D7B3C8E268DC46D11BC6FD6F43872DF1EFD7A6D80E838375F459717AEA461859`，
45 + 2 = 47 hunk，C65 → merged）。
回放验证：把 C65 `src` 全量复制到 `work\patch_replay\`，用该 patch 应用 → 2 文件、
47 hunk OK，产物 sha256 与 `src\settings.cs` / `src\win.cs` 一致（见 `logs\patch_replay_report.json`）。

## 3. 构建

```powershell
# 树：build\tmp\final-ui-merge\src（59 文件）
# 工程：Dq4Pc.FinalUi.csproj（源文件清单与 nameui-clean 相同：src\*.cs + src\gen\*.cs + perfdiag.cs）
powershell -NoProfile -ExecutionPolicy Bypass -File build_cs.ps1 -SelfContained -R2R
# 工具链：build\tmp\perfdotnet\dotnet（portable .NET SDK 8.0.34；DOTNET_CLI_HOME/NUGET_PACKAGES/TEMP 均在本目录）
```

结果：`bin\sc\dq4pc_finalui.exe`，**165,914,733 B**，
sha256 `709EF3AE427E5E140EA9CCD40B85061DAD9937817EF4ADFCA7803CECF3367686`。
（比 C65 exe +36,857 B、比 settings-rework exe +40,904 B = settings.cs 面板代码 + win.cs HUD 修复的增量。）

## 4. 合并后特性清单（= C65 全部 + settings 重做）

**继承自 C65（逐字节保留）**

- namefix：取名空名默认名跟随性别、提交后性别窗/记忆卡 prompt 干净 CN 底图、CN 覆盖层 ESC 不回退原生假名。
- name8：移民町 8 字中文取名（mode-aware 4/8、8 槽 16B、无性别窗、7 字拒绝、真实地址 0x800E95E4）。
- font1atlas v2：菜单/窗口首帧串字修复（回收 rows 9/10 + 帧感知 LRU + 双 plane；slots=98 evict=0）。
- font2partial v3：5 个安全窗口 12px（S1/S2/S3/S4/S10），`DQ4_F2MENU12=0` 可回退。
- nameui-clean：取名界面图标/提示/功能精简（136 项自检；22 类删除项见
  `build\tmp\nameui-clean\DELETE_LIST.md`）。

**新增（settings-rework，只动 settings.cs/win.cs）**

- 6 页设置面板：显示 / 画面 / 声音 / 操作 / 游戏 / 作弊（「关于」删除、「金手指」→「作弊」并移到最后）。
- 面板行表按 settings-audit 精简（被移出行底层 INI/CLI/env 能力全保留）。
- 会话内暂存 + 关闭「保存更改？」是/否/取消（默认是）；否=按打开快照回滚（含键位/缩放/全屏/音量/画面/作弊）。
- 4 个动作项独立确认：立即存档（默认是）/ 读取存档（默认否）/ 恢复默认（默认否）/ 全部关闭作弊（默认否）。
- 新增「恢复默认」动作（`ResetDefaultsPreservingRuntime`，保留运行期渲染器探测状态）。
- HUD 半即时修复：`OnSettingsChanged` 同步 `cfg.ShowOverlay`（不再需要重启）。
- 渲染器 CLI 锁定只读+灰显；GPU 过滤/抖动仅 GPU 路径灰显；宽屏仅软件路径灰显；PGXP 收为 关闭/开/开+裁剪。

## 5. 源码差异汇总（相对 FINAL24）

| 文件 | 来源 |
|---|---|
| `settings.cs`、`win.cs`（settings 部分） | settings-rework（本合并新应用） |
| `nameinput.cs` | namefix + name8 + nameui-clean |
| `f2menu12.cs`、`font1atlas.cs`、`font_service.cs`、`gpu_hw.cs`、`interp.cs`、`win.cs`（namefix 部分） | C65 树既有（namefont-merge） |

## 6. 已知既有问题（非本候选引入，未修改；详见 `docs\FINAL_UI_DEPLOY_ROLLBACK.md` §4）

1. **语言 INI 持久化**：启动 `--cn` 会把 `language` 回写 `jp`（FINAL24 既有语义），运行中 F8 切换有效。
2. **退出自动存档**：转场期被 `transition_quiet` 静默跳过（FINAL24 既有）。
3. **面板改键只写单键**：原绑定第二键在面板重绑后丢失（INI 可多键；按键引擎未改）。
4. **F10 文档不一致**：`docs\USAGE.md` 写默认关、代码默认开；文档不在本次写入范围，未改。
5. DS 下 F5/F9 quickstate-test 退出码 `0xC0000005` 为 FINAL21–24 基线既有（`FAILS=0`、双卡 sha 不变）。
6. `finalqa` 旧 harness 的 2 条 nameflow 正则针对旧日志文案（FINAL24 原 exe 同样 FAIL）——口径问题，不是候选回归。
7. 16:9 暂停、未新增宽屏功能；译文/字库/侧车未改。
