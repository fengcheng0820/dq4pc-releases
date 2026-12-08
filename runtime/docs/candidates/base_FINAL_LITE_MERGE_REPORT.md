# FINAL-LITE-MERGE 报告（P0 基座 + 4 候选合并 + 金币侧车 · 最小冒烟交付）

- 执行子任务：`final-lite-merge`（delegated by `lead`），2026-12-08（Asia/Shanghai）
- 工作目录：`D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`build\tmp\final-lite-merge\`（含本包 `bin\final\`）
  未写 live `D:\DQ4_PC_CN`、未写 `pcport\src` / `pcport\build\dq4pc.exe`、镜像/BIOS/记忆卡/存档/
  字库/译文/宽屏，未写其它 agent 目录；**未部署 D**。
- 基座：P0 源码 `build\tmp\p0-qa-merge\build\merged\src` + P0 运行期包
  `build\tmp\p0-qa-merge\bin\final`（exe `AE61EA4B…`，166,094,950 B）

## 0. 结论

| 项 | 结果 |
|---|---|
| **最终 exe（SC 单文件 / R2R）** | `bin\final\dq4pc.exe`，sha256 **`819DC04E99376BD528A0BF9C8505B53AEF91725B7641B4409F5548059A0AB8E2`**，166,131,814 B |
| **金币侧车** | `bin\final\data\cntext\cntext_inject.bin`，sha256 **`011B6B4946449EE69F4B9A977BAF7B306D3EA66A61E4FE4DB29C80808D853891`**（直接采用候选，未改） |
| **源码合并** | base + 4 候选 = 精确 5 改 + 2 新；其余 56 个 .cs（含 src\gen 2 个）逐字节相同；win.cs 3-way 合并 0 冲突（f8 12 段 + luma 18 段） |
| **构建** | .NET SDK **8.0.428** + `PublishReadyToRun=true`（SC/R2R；Crossgen2 产物 `R2R\dq4pc_merged.r2r.dll` 89,800,704 B 实证） |
| **最小冒烟** | 8 项全 PASS（1x 启动、HUD 名字居中、标题书槽 font2、F8 提示 font2、战绩单位 Ｇ、CN 5/5 1x soft、F5/F9、4x 启动） |
| **D / live** | 全程未写；结束时 D exe 仍 `B7E59D07…`、侧车仍 `468AEAFB…`（时间戳未变） |
| **包规模** | `bin\final\` 约 486.8 MB（含两个回退 exe + 证据） |

## 1. 输入（候选 sha 与源码差异）

| 输入 | exe sha256（前16） | 源码新增/修改 vs P0 |
|---|---|---|
| P0 基座 | `AE61EA4B5C4F2B79` | 基线（166,094,950 B） |
| name-center-fix | `B7E59D0778272E63` | 新增 `namecenter.cs`；`interp.cs` +5；`program.cs` +1（当前 live D exe 即此候选） |
| f8-toast-font2 | `620D29C8FEA67842` | 新增 `f8toast12.cs`；修改 `win.cs`（5 处，12 段 diff） |
| adventure-book-font2 | `EAF05277D974959D` | 修改 `f2menu12.cs`（S4B 标题书槽窗） |
| hires-luma-fix | `311FAD88E15F6966` | 修改 `win.cs` + `gpu_ds.cs`（18 段 win.cs diff） |
| 金币侧车候选 | — | `deliver\data\cntext\cntext_inject.bin`，sha256 `011B6B49…` |

## 2. 源码合并与核对

- 方法：基座全量复制（59 个 src\*.cs + src\gen 2 个 + perfdiag.cs + csproj），
  4 个候选各自整文件放入；`win.cs` 用「base→cand 替换块」双向 3-way 合并
  （`tools\merge_win.py`，脚本可复跑）：
  - base→f8 共 12 个替换/插入块，base→luma 共 18 个块，**重叠块 0**；
  - 合并结果 vs f8 只差 luma 的 18 块、vs luma 只差 f8 的 12 块，块内容逐行相等。
- 静态核对（`evidence\source_audit.json`）：
  - P0 共 61 个 .cs（src 下 59 个 + src\gen 2 个）：**56 个逐字节相同**（54 个 src\*.cs + 2 个 gen），**5 个修改**：
    `f2menu12.cs`、`gpu_ds.cs`、`interp.cs`、`program.cs`、`win.cs`；
  - **2 个新增**：`f8toast12.cs`、`namecenter.cs`；无删除；
  - 4 个候选源码树相对 P0 的差异与上表**完全一致**（无夹带）。
- 源码完整补丁：`patch\final-lite-merge_vs_P0.patch`（7 文件）+ manifest；
  各候选原始补丁在 `patch\cand_*.patch`。

## 3. 构建

```
dotnet publish build\Dq4Pc.FinalLiteMerge.csproj -c Release -r win-x64 --self-contained true \
  -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true \
  -p:EnableCompressionInSingleFile=false -p:PublishReadyToRun=true -o out\sc_r2r
```
- SDK：便携 **8.0.428**（`build\tmp\textfix-records\dotnet`，与 P0 包同参数/pipeline）。
- R2R 实证：`build\obj\Release\net8.0-windows\win-x64\R2R\dq4pc_merged.r2r.dll`
  = 89,800,704 B（Crossgen2 输出），`R2R\dq4pc_merged.dll` = 2,093,056 B。
- 日志：`evidence\publish_r2r.log` / `publish_r2r_verbose.log`。
- 产物 166,131,814 B（单文件自包含 win-x64；比 P0 大 36,864 B = 4 处新代码）。

## 4. 运行包组装

- `dq4pc.exe` = 上述重建 exe（改名）。
- `data\fontdb\*`、`data\nameinput\*`、`save\dq4_cn*.mcr`、`gpu_ds.dll`、`spu_ds.dll`、
  `System.Text.Encoding.CodePages.dll`、`uitranslate.bin`、`play_cn*.cmd`、`_dq4env.cmd`
  = 从 P0 运行期包**逐字节复制**（sha256 复核全 OK；包内全量清单见 docs\SHA256SUMS.txt）。
- `data\cntext\cntext_inject.bin` = 金币侧车候选（011B6B49，1,485,766 B；只改 4 字节）。
- 启动器 dry-run 验证：`play_cn.cmd -dry-run -nopause` 在包内相对路径解析正确
  （bios/image 经 DQ4_BIOS/DQ4_IMAGE 覆盖，其余全部指向包内 data\ / save\）。

## 5. 最小冒烟（不跑全矩阵）· 全部 PASS

方法：baseline = P0 包 exe `AE61EA4B`（1x/4x 同参数同状态），final = 本包 exe；
无头 1x soft（256x240）逐帧像素 A/B；窗口 F8 用 PostMessage + 测试钩子整帧截图。
证据在 `evidence\`，逐帧 JSON 在 `evidence\compare_smoke.json` / `compare_cn.json`。

| # | 冒烟项 | 结果 | 关键证据 |
|---|---|---|---|
| 1 | **1x 启动**（boot 快照 → 标题，3600 帧，7 帧截图） | PASS：exit=0，`[end] frames=4750` 与基线一致；**7/7 帧与基线 0 像素差**；末帧非黑比例 0.928 | `evidence\compare_smoke.json`、`ev_startup_1x_final.png` |
| 2 | **野外 HUD 名字居中** | PASS：17 帧中 15 帧有变化，差异 bbox **(200,164)-(224,175)**（=HUD 名字行，窗外 0 差）；日志 `[dev] namecenter ... hits=1 shifted=1 lastDx=8 ... wx=192 wy=160`（2 字名 +8px 居中） | `ev_field_hud_1x_base_vs_final.png` |
| 3 | **战斗栏/战斗 HUD 名字居中** | PASS：4 帧中 3 帧变化，差异 bbox **(16,20)-(40,31)**（战斗 HUD 名字行）；`shifted=1 lastDx=8 wx=8 wy=16`；战斗指令窗 S2 为游戏原生居中——日志 `skipped=1`、像素 0 差 | `ev_battle_hud_1x_base_vs_final.png` |
| 4 | **标题右侧插槽窗 font2** | PASS：9 帧中 6 帧变化，差异 bbox **(150,20)-(185,47)** 全部落在右窗口 (136,16)-(200,56) 内，窗外 0 差；日志 `[f2c] win=S4B row=0/1 chars=3 inner=138+60 target=150 dx=-2`、`f2menu12 ... wins=S1,S2,S3,S10,S4B ... rowcenter=6`；基线无 S4B trace | `ev_title_slot_1x_base_vs_final.png`（上=8x14 左对齐；下=12x13 居中） |
| 5 | **F8 提示 font2** | PASS：窗口 1x soft，F8 PostMessage 两次；6 张 `mode=font2` 整帧截图（768x720，scale=3）；日志 `[langtoast] font2 12x13 ready: db=21791 ascii=12x13`、`lines=2 text=144px win=164x44 scale=3`；矢量对照跑（DQ4_LANGTOAST_FONT2=0）6 张 `mode=vector` | `ev_f8_toast_font2_crop.png` / `..._done_crop.png` |
| 6 | **战绩单位 `Ｇ`** | PASS：`gold0`（0 金）/`gold456`（456 金）末帧与 textfix-gold-unit **候选证据图逐像素相同（0 px）**；与基线（旧侧车）差异只在 **(208,80)-(224,91)** 单位字格（70 px） | `ev_gold0_1x_base_vs_final.png`（上=`0金币`；下=`0Ｇ`）、`ev_gold456_...png` |
| 7 | **CN 5/5（只跑 1x soft 一条）** | PASS：exit=0，`RESULT: PASS (5/5 scenes)`，23.94 s，cn_glyphs_used=1860；97/97 PNG 与 P0 参考逐帧对比，42 帧有差异且**全部落在 name-center 名字行区域（窗外 0 px）** | `evidence\cn_accept_1x_soft_console.txt`、`compare_cn.json` |
| 8 | **F5/F9 quickstate** | PASS：`--quickstate-test 3`，exit=0，`FAILS=0`；quick save/load、RAM/frames 精确还原、双卡镜像恢复、读档后继续 120 帧、记忆卡文件未被改写全部 PASS；槽文件 5,114,593 B | `evidence\quickstate_test_console.txt` |
| 9 | **4x 启动一次** | PASS：boot 快照 → 标题 3600 帧（DS res4/scanout4），exit=0，7/7 帧非黑；同场景与基线 0 像素差（luma 修正在该标题画面上不触发，属正常） | `evidence\compare_smoke.json`、`ev_startup_4x_final.png` |

补充说明：
- 1x 启动 / 4x 启动与基线 0 像素差 = 本次 4 处改动在启动路径上完全惰性（无回归）。
- CN 5/5 的 42 个变化帧全部集中在 name-center 名字行（战斗 HUD 行 (16,20)-(40,31)、
  野外 HUD 行 (200,164)-(224,175)、菜单角色选择行 (24,52)-(64,62)），无其它像素变化。
- F8 提示截图是「整帧（游戏画面+HUD+toast）」，mode=font2/vector 文件名由钩子自带。

## 6. 回退

| 场景 | 操作 |
|---|---|
| 部署前 live D 的 exe（name-center 候选） | `rollback\dq4pc_namecenter_B7E59D07.exe`（sha `B7E59D07…`）覆盖 dq4pc.exe |
| P0 最终包基线 | `rollback\dq4pc_P0_AE61EA4B.exe`（sha `AE61EA4B…`）覆盖 dq4pc.exe |
| 金币单位回退 | `rollback\cntext_inject_old_468AEAFB.bin`（sha `468AEAFB…`）覆盖 data\cntext\cntext_inject.bin |
| 运行期单项回退 | `DQ4_NAMECENTER=0` / `DQ4_F2MENU12_TITLEBOOK=0` / `DQ4_LANGTOAST_FONT2=0` |
| 源码回退 | `git apply -R patch\final-lite-merge_vs_P0.patch` |

详见 `docs\DEPLOY_ROLLBACK.md`。

## 7. 边界 / 未做

1. **未部署 D**（按纪律由 lead/用户执行）；未改镜像/BIOS/记忆卡/存档/字库/译文/宽屏。
2. **未跑全矩阵**（按任务要求只做最小冒烟）：未跑 8x、FPS 长测、388 PNG 全量矩阵、
   keybind/panel/nameflow/nameui 全量门禁；这些在 4 个候选各自的报告中已分别 PASS。
3. `--quickstate-test` 为无头自测（沿用 P0 QA 的既有做法）；未做真人窗口 F5/F9 手感复测。
4. 4x 冒烟只验证「能启动 + 标题画面无回归」；luma 修正的观感验证见 hires-luma-fix 候选报告
   （其 4x/8x 矩阵 PASS），本次未重复其长矩阵。
5. 侧车为二进制补丁候选（011B6B49…），文件大小/索引/其它记录逐字节不变（候选报告 §2.1 14/14 PASS）。

## 8. 复跑

```powershell
$W='D:\dq4-kit\dq4-port\pcport\build\tmp\final-lite-merge'
# 1) 合并（win.cs 3-way）+ 静态核对
python -X utf8 "$W\tools\merge_win.py"
python -X utf8 "$W\tools\source_audit.py"
# 2) 构建（8.0.428 + R2R）
powershell -NoProfile -File "$W\tools\build_exe.ps1" -R2R
# 3) 组包（运行期文件 / 金币侧车 / 回退 / patch）
powershell -NoProfile -File "$W\tools\assemble_final.ps1"
# 4) 最小冒烟
powershell -NoProfile -File "$W\tools\smoke_headless.ps1"
python -X utf8 "$W\tools\compare_smoke.py"
powershell -NoProfile -File "$W\tools\smoke_window_f8.ps1"
python -X utf8 "$W\tools\analyze_f8win.py"
# 5) CN 5/5 1x soft（复用 p0-qa-merge 验收 harness）+ 对比
#   （命令见 docs\DEPLOY_ROLLBACK.md 附录或 evidence\cn_accept_1x_soft_console.txt）
```
