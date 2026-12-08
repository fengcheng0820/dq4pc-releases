# F8 语言提示改用 font2 12x13 点阵 — 交付报告

工作区：`D:\dq4-kit\dq4-port\pcport\build\tmp\f8-toast-font2`（只写本目录；未改 live/D，未改译文/宽屏/字库数据）

## 0. 结论

| 项 | 值 |
|---|---|
| 基线 exe | `build\tmp\p0-qa-merge\bin\final\dq4pc.exe` = **AE61EA4B**，166,094,950 B |
| 候选 exe | `bin\final\dq4pc.exe` = **620D29C8FEA6784201E10644CD3650372AE5CFBDF08FEDCE846E7581F63AB72C**，166,115,430 B（同参数 R2R 构建，+20,480 B = 新增点阵渲染代码） |
| 候选包 | `bin\final\`（data/dll 与基线逐字节相同；仅 exe 变化） |
| 验收 | F8 双向 1x/4x 截图逐像素校验 **20/20 PASS**；重启、CN 5/5、JP title、F5/F9、name/panel **全部 PASS** |

F8 切 CN↔JP 时那条语言提示已改用**运行时 font2 12x13 点阵**绘制：1x 时 12x13 原生像素、
4x/6x 时按整数倍铺块（每逻辑像素 = scale×scale 方块），背景窗随 12px 文本实测宽度（必要时按空格折行）、
居中、不超画面框；窗口皮肤沿用游戏原生皮肤（52% 半透明黑底 + 米白/灰双线）。其它 toast 仍走原矢量路径。

## 1. 需求对照

| 需求 | 实现 | 证据 |
|---|---|---|
| F8 切 CN↔JP 的语言提示改用 font2 12x13 | `win.cs DrawToast` 内新增 font2 分支（仅 F8 两条消息带标记），字形来自运行时 `fontdb_font2.bin` + 面板内嵌 12x13 ASCII 表 | `evidence\win\analysis.json`：字形像素逐点重算比对 397/397、420/420、490/490、513/513，extra=0 |
| 不能糊字/串字，JP/CN 都正常 | 同一字库 2bit RLE 解码 + 与 `PanelCanvas.DrawGlyph2` 相同位序；双向消息都验证 | 4 条消息（CN→JP / JP→CN × 立即+完成）全部逐像素匹配；`evidence\report\before_after_*.png` |
| 居中 / 窗口皮肤 / 1x/4x 整数像素 | 水平居中于游戏画面框，竖直沿用原 toast 的 18%；`GameUiSkin` 原值双线窗；scale=整数 fit，铺 scale×scale 像素块 | analysis：8 条边框探针色值精确、4x 全 on-bit 的 4x4 块 100% 纯色（block_bad=0）、body 平均暗化 55% |
| 背景宽度随 12px 文本适配、不超框 | 窗宽 = 文本宽(12×字数) + 20px，上限 = 画面宽 − 16px；超长按空格折行（JP 方向的 `LANG -> 日文原文（下一句起生效）` 在 1x 折成 2 行） | 布局日志：win=236x29 / 164x29 / 164x44 / 188x29（frame=256）；analysis 校验 `winW = text+20` 且 ≤ frame−16 |
| 其它 toast/菜单不扩散 | `ShowToast` 默认 `font2=false`；仅 F8 两条消息传 true；其余调用点零改动 | F12 的 `TEXTURES: gpu-ds not active` 截图仍为 `mode=vector`（`evidence\win\other_toast_1x`） |
| 只写自己目录 | 源码/构建/包/证据/日志全部在 `build\tmp\f8-toast-font2` | — |

## 2. 原路径定位（改之前）

- 触发：`win.cs` 的 `GameWindow.KeyDown → ToggleLanguage()`（F8；Ctrl+F8 仍是 displayfx）。
  立即提示：`ShowToast("LANG -> ...（下一句起生效）", 1200)`；
  游戏线程帧边界 `LangToggle.OnFrame` 真正切换后回推：`InvokeUi(ShowToast(m, 1800))`
  （m = `语言：中文（新文本生效）` / `语言：日文原文（新文本生效）`，见 `langtoggle.cs Apply()`）。
- 绘制：`ShowToast → quickMsg/quickMsgUntil` → UI 线程 `DrawOverlay() → DrawToast(g,cw,ch)`
  → GDI+ `Font("Microsoft YaHei UI", ch/9, Bold)` + `MeasureString/DrawString`（矢量字、按窗口像素定字号）。
- 参考管道（本次复用）：运行时 font2 12x13 来自 `FontService.Db`（`fontdb_font2.bin`，GBK 21,791 字形）；
  ASCII 12x13 来自 `PanelFonts.TryGet2`（设置面板一级菜单同一份内嵌表）；窗口皮肤/像素画布工具在
  `settings.cs` 的 `GameUiSkin` / `PanelCanvas`。

## 3. 实现

新增 `build\src\f8toast12.cs`（约 380 行，仅本功能）：

- `Font2ToastGlyphs`：懒加载字形提供器
  - ASCII `0x20..0x7E` → `PanelFonts.TryGet2`（12x13）；
  - CJK/全角标点 → GBK 码查 `FontService.Db`（fontdb_font2.bin，12x13 2bit RLE → 规整为 26 字节/字形）；
  - fontdb_extras 自定义字形按 Unicode 回查；缺字/字库不可用时整条回退矢量 toast（不抛错）。
- `Font2ToastRenderer`：布局 + 缓存 + 绘制
  - 每字符 12px 步进；按空格优先折行（1x 下最长 JP 方向立即提示 = 2 行）；
  - 窗宽 = 文本 + 20px、上限 frame−16px；PadY=8、行距 2；水平居中，竖直 = 画面 18%；
  - 预生成 32bpp 位图（半透明黑底 + 米白/灰双线边框 + 不透明文字色），`DrawImageUnscaled`
    贴到窗口 DIB 的整数坐标 → 1x/4x 均为整数像素块，无插值；
  - 位图按 文本|scale|frameWidth 缓存，按消息变化重建。

修改 `build\src\win.cs`（5 处，diff 见 `patch\win.cs.diff`）：

1. `ShowToast(string s, int ms = 1800, bool font2 = false)`：新增标记，默认 false（其余 toast 行为不变）；
2. `DrawToast(Graphics g, int cw, int ch, int w, int h, int fit, int dw)`：签名补画面信息；
   `toastUseFont2 && langToastFont2Enabled && EnsureToastFont2()` 时走点阵，否则原矢量代码；
3. 两处 F8 消息 `ShowToast(..., true)`（立即提示 + 完成提示）；
4. `EnsureToastFont2()`：懒加载 + 日志（`[langtoast] font2 12x13 ready: db=21791 ...`）；
5. test-only 钩子：`DQ4_LANGTOAST_SHOT_DIR`（未设置=零影响）把含 toast 的整帧（frontDib）存 PNG，
   并在 `ComposeFrame` 末尾取证；回退开关 `DQ4_LANGTOAST_FONT2=0`（运行时切回矢量，实测见 §6.1）。

未改：`langtoggle.cs`、`font_service.cs`、`panel/settings`、data/*、译文、宽屏、audio。

## 4. 构建与候选包

- 工程：`build\`（= `p0-qa-merge\build\merged` 全量复制 + 上述改动；项目/源码/perfdiag）。
- 构建：`tools\build_exe.ps1`，与基线完全相同的参数（SDK 8.0.428 便携版；self-contained win-x64
  single-file；IncludeNativeLibrariesForSelfExtract=true；EnableCompressionInSingleFile=false；
  **PublishReadyToRun=true**——首轮漏 R2R 时 exe 147MB，补上后 166.1MB，与基线同量级）。
- 候选包：`bin\final\`（复制基线包后仅替换 `dq4pc.exe`），包内 data/dll 与基线 sha256 逐一相同。
- 独立 exe：`bin\dq4pc_f8toast_font2.exe`（同 620D29C8）。
- 构建日志：`logs\publish_r2r.log`。

## 5. 窗口取证方法（可复现）

真实窗口模式运行（`--window`），加载 `p0-qa-merge\states\state_town1.bin` + 独立记忆卡，
INI `language=jp` 起（也测了 JP 起→CN→JP 双向），用 PostMessage 发真实 F8（VK 0x77）各一次；
`DQ4_LANGTOAST_SHOT_DIR` 钩子把 **frontDib**（= 玩家看到的整帧：放大后的游戏画面 + HUD + toast）
存 PNG，同时日志记录 `[langtoast] font2 12x13 lines=.. text=..px win=.. scale=.. frame=.. at=x,y msg=".."`。
`tools\analyze_shots.py` 再按同一运行时数据（fontdb_font2.bin + 内嵌 ASCII 12x13 表）重算字形并逐像素校验。

> 说明：钩子是 test-only（env 未设置时 `MaybeShotLangToast` 只做一次 env 判断即返回；正常游玩零影响）。

## 6. 测试结果

### 6.1 F8 双向 1x / 4x（核心）

运行：`tools\run_win_cases.ps1`（1x+4x），再加 `other_toast/F5F9` 的 `tools\run_misc_win.ps1`。
每条消息每种模式取 2 帧；`font2_*` = 默认新路径，`vector_*` = `DQ4_LANGTOAST_FONT2=0` 的改前对照。

| 消息 | 逻辑布局（1x/4x 共用） | 1x 截图 | 4x 截图 |
|---|---|---|---|
| `LANG -> 中文（下一句起生效）` | 1 行 216px，窗 236×29 | `font2_1x\01..02`（256×240, scale=1） | `font2_4x\01`（1024×960, scale=4） |
| `语言：中文（新文本生效）` | 1 行 144px，窗 164×29 | `font2_1x\03..04` | `font2_4x\02..03` |
| `LANG -> 日文原文（下一句起生效）` | **2 行（空格折行）** 144px，窗 164×44 | `font2_1x\05..06` | `font2_4x\04` |
| `语言：日文原文（新文本生效）` | 1 行 168px，窗 188×29 | `font2_1x\07..08` | `font2_4x\05..06` |

- `evidence\win\analysis.json`：**20 checks / 0 fails**。逐字节重算字形像素：397/397、420/420、
  490/490、513/513 全命中，`extra=0`、`block_bad=0`（4x 每个 on-bit 的 4×4 块全为纯文字色）；
  8 条窗框探针（外米白/外灰/内灰/内米白）色值精确；水平居中误差 0；`winW=text+20 ≤ frame−16`；
  body 平均亮度约为整帧的 55–67%（RGB 各通道，52% 黑底生效）；日志无 `[langtoast] fallback`。
- 对照：`vector_1x` 下原矢量 toast 在 1x 会超宽换行/裁切（如只显示 “LANG -> 中”），
  改后 12px 点阵一行放下（见 `evidence\report\before_after_1x.png` 左=改前/右=改后）。
- 4x 为真 4x 扫描输出（DS，1024×960 客户区），点阵按 4×4 块绘制（同图右侧）。
- 另外 8x 零拷贝附加冒烟：`--gpu-ds-res 8 --gpu-ds-scanout 8`（零拷贝 overlay 路径）
  F8 后 `[langtoast] ... scale=6 frame=256` 正常绘制、`[zerocopy] frames=596 failures=0` 退出 0
  （`work\win\font2_8x_zc\run.log`）。

### 6.2 重启

`work\win\restart_A/restart_B`（`tools\run_win_cases.ps1` 内置）：

- A：JP 启动 → F8 → CN，正常退出后 INI `language=cn`（语言偏好持久化）；
- B：用同一 INI 重启 → 启动日志 `[lang] startup language=CN source=ini`，F8 → JP，
  该方向的 font2 提示截图 3 张全部 analysis PASS（含 2 行折行那条）。
- 两次退出码均 0。

### 6.3 CN 5/5（headless 无回归）

`tools\run_cn_accept_local.ps1`（5 场景：prologue / church / menu / churchsave / battle，soft 1x）：

- 候选：**RESULT: PASS (5/5 scenes passed)**，28.59s；所有场景 exit=0、end_frames 100% 命中
  （10301/8321/8762/8100/10928）、无 halt、unimpl=0、CN font active glyphs=21791、CN glyph lookups 1860；
- 基线同跑：PASS 5/5；
- 两包 **97/97 张截图逐字节相同**（`work\cn\cn5_compare.json`，diff=0）→ 本次改动不进入 headless 画面路径。
- 日志：`logs\cn5_cand_1xsoft.log`、`logs\cn5_base_1xsoft.log`。

### 6.4 JP title（headless 无回归）

基线 vs 候选各跑 60 帧（`title_game_jp.bin`，soft，`--shot-every 10`）：
7/7 PNG 逐字节相同；`[end]` 行完全一致（frames=2110，cycles=1191053119，gpuW0/1、gpuRd 相同）。

### 6.5 F5 / F9

- 窗口冒烟：F5 存档 `[quick] saved slot 0 ... frames=8464`、F9 读档 `[quick] loaded slot 0`，退出 0；
- `--quickstate-test 3`：基线/候选均 `[quickstate-test] FAILS=0`（各 10 条 PASS，记忆卡未被修改）。
- F5/F9 的即时存档提示走原 `DrawQuickNotice/PanelCanvas` 路径，本次未改。

### 6.6 name / panel

- `--name-input-shot`：`[nameui] checks: PASS=177 FAIL=0`，72 张截图；
- `--panel-selftest`：`[panel-selftest] PASS=172 FAIL=0`；
- 设置面板「游戏」页 1x/4x 离屏截图：基线 vs 候选 **逐字节相同**（2/2）。
- （`work\regress\regress_summary.json`：8 checks / 0 fails。）

### 6.7 其它 toast 未扩散

F12（soft 渲染器）触发 `TEXTURES: gpu-ds not active`：截图 `mode=vector`（`evidence\win\other_toast_1x`），
证明不带 F8 标记的 toast 仍走原 GDI+ 矢量路径。

### 6.8 资源一致性

候选包 vs 基线包 sha256 相同的文件：`gpu_ds.dll`、`spu_ds.dll`、`System.Text.Encoding.CodePages.dll`、
`uitranslate.bin`、`data\fontdb\fontdb_font2.bin`、`data\fontdb\font1_8x14.bin`、
`data\cntext\cntext_inject.bin`、`data\nameinput\nameui_font8.bin`。

## 7. 回退

- 运行时（不换文件）：`set DQ4_LANGTOAST_FONT2=0` → F8 提示立刻回原矢量 toast
  （本次已实测，见 `vector_1x/vector_4x` 全部 `mode=vector`）。
- 文件级：把 `p0-qa-merge\bin\final\dq4pc.exe`（AE61EA4B）覆盖回候选包的 `dq4pc.exe`；
  一键脚本 `rollback\restore_baseline.ps1`（校验 sha256 后复制，自动备份候选 exe）。详见 `rollback\ROLLBACK.md`。

## 8. 范围与注意

- 只改了 `dq4pc.exe` 内 F8 toast 的绘制；未动译文、宽屏、字库/侧车、面板/取名/存档/音频/渲染。
- F8 提示仍是 GDI HUD 覆盖层：HUD 关闭（`Settings.Hud=0`）时与原版一样不显示 toast（行为不变），
  面板/取名/ESC 确认期间也不显示（与原版一致）。
- 竖直位置沿用原 toast 的“画面 18%”，1x 下与 HUD 第二行可能有轻微重叠（与改前相同的位置语义）。
- 8x 零拷贝只做了冒烟（overlay 路径同一 `DrawOverlay → DrawToast` 代码，已确认无异常、整数 scale=6）；
  本次主验收为 1x / 4x。
- 提示文案未改（仍是 `LANG -> …（下一句起生效）` 与 `语言：…（新文本生效）`），只是字模换成 12x13。
- 4x 实机窗口客户区在测试机为 1024×960（真 4x 扫描输出），toast 按 scale=4 绘制；窗口更小/更大时
  scale 跟随整数 fit 自动变化（例如 8x 零拷贝窗口为 scale=6）。

## 9. 复现命令（本目录 tools，均只写本目录）

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build_exe.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_win_cases.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_misc_win.ps1
python tools\analyze_shots.py evidence\win\font2_1x evidence\win\font2_4x evidence\win\restart_A evidence\win\restart_B
python tools\make_sheets.py
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_regressions.ps1
```

## 10. 文件清单

```
REPORT.md                         本报告
bin\final\                        候选包（dq4pc.exe = 620D29C8；其余文件同基线）
bin\dq4pc_f8toast_font2.exe       候选 exe 单文件
out\dq4pc_merged.exe              构建原始产物（同 620D29C8）
build\                            完整工程（src\win.cs 已改 + src\f8toast12.cs 新增）
patch\f8-toast-font2.patch        合并补丁（win.cs + 新文件）
patch\win.cs.diff                 仅 win.cs 的 unified diff
patch\f8toast12.cs                新增文件副本
patch\APPLY.md                    应用/构建/验证说明
rollback\ROLLBACK.md              回退说明（运行时开关 / 文件级）
rollback\restore_baseline.ps1     一键恢复 AE61EA4B
evidence\SUMMARY.json             机读汇总（哈希/各门结果）
evidence\EVIDENCE_INDEX.md        证据索引
evidence\report\before_after_1x.png   4 条消息 1x 改前(左)/改后(右)
evidence\report\before_after_4x.png   4 条消息 4x 改前(左)/改后(右)
evidence\win\font2_1x\*.png       1x 新路径整帧（8 张）
evidence\win\vector_1x\*.png      1x 改前对照（8 张）
evidence\win\font2_4x\*.png       4x 新路径整帧（6 张，1024×960）
evidence\win\vector_4x\*.png      4x 改前对照（6 张）
evidence\win\restart_A|restart_B  重启取证（各 3 张）
evidence\win\other_toast_1x       其它 toast 仍矢量（2 张）
evidence\win\analysis.json        20 项截图逐像素校验结果
work\win\<case>\run.log           原始运行日志（[lang]/[langtoast]/[langshot]/[zerocopy]）
work\regress\                     回归门日志与结果
work\cn\                          CN 5/5 两包截图/日志/cn5_compare.json
tools\                            构建/窗口取证/分析/回归脚本
logs\publish_r2r.log              构建日志
```
