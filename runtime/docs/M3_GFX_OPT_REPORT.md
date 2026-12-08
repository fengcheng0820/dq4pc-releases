# REPORT · M3 画面后端一致性 + 4x/8x 画质候选（标准 4:3）

- 角色：`m3-gfx-opt`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\m3-gfx-opt\`
  未改 live `pcport\src` / `pcport\build\dq4pc.exe` / `D:\DQ4_PC_CN\` / 镜像 / 用户存档 / 译文 / 字库 / 侧车 / 其它 agent 目录。
- 日期：2026-12-07 18:53–19:4x（Asia/Shanghai）
- **范围（按用户最新指令 + lead 裁决收窄）**：只做**标准 4:3** 的 1x/4x/8x × DS/GL/soft；
  **不新增/不修/不优化任何 wide/16:9**，现有 wide 功能原样保留、不作本轮门禁；不碰 wide 启动器。
- 判定：**候选就绪**。修复 2 个真实差异（DS 默认抖动色带 P0、DS 4x/8x 读档首帧尺寸 P1），
  全部门禁绿：CN 5/5×4 档、JP 标题 5/5、F5/F9+双卡、首帧矩阵 13/13、GL/soft 默认路径逐字节不变。

---

## 0. 一句话结论

在冻结基线 exe `A4739735…`（= live `D:\DQ4_PC_CN\dq4pc.exe`）+ FINAL24 DLL `EC627534…` 上，
本线只做两处**有审计证据的真实差异**修复，产出候选：

1. **DS 默认抖动 truecolor → PS1 dither（psx）**：修 DS 1x/4x/8x 的可见色带，与 soft/GL/原版观感一致；
   逐像素仅 1 LSB 级差（maxdiff≤10），几何/文字/结构 0 变化；`truecolor/scaled/...` 仍可显式选。
2. **DS 4x/8x 读档（`--load-state`/F9 legacy 存档）首帧 256×240 → 目标 Nx**：
   DLL 侧把"legacy 快照首帧"按 NxN 最近邻扩到请求的 true-scanout 尺寸；
   扩帧内容 = 原 1x 快照 **逐字节最近邻复制**（decimate == 原帧，0 差），其后所有帧与修复前逐字节相同。

候选 = **exe `C363E78E…`（165,976,166 B，在 A4739735 基础上 +2 处 C# 改动）**
+ **gpu_ds.dll `BEF45B16…`（2,268,672 B，在 FINAL24 `EC627534` 基础上 +1 处 C++ hunk）**
+ 13 个非 wide 启动器把 `--gpu-ds-dither truecolor` 改 `psx` + 回退 DLL `EC627534`。

---

## 1. 输入 / 基座

| 层 | 来源 | sha256 / 大小 | 说明 |
|---|---|---|---|
| exe 基线 | `build\tmp\final-name-menu-merge\bin\pkg\dq4pc.exe`（= live D） | `A4739735…` / 165,976,166 B | CN/取名/菜单最终合并树 |
| 源码树 | `build\tmp\final-name-menu-merge\src`（60 文件） | — | 本目录复制为 `src\`，只改 `program.cs` 两处 |
| DLL 基线 | 同上 `bin\pkg\gpu_ds.dll`（= FINAL24） | `EC627534…` / 2,267,648 B | 本目录 `dll\` 为 `final24merge\dll` 只读副本，只改 `src\abi\abi_v1.cpp` |
| 审计清单 | `build\tmp\m3-gfx-audit\M3_GFX_FIXLIST.md`（只读引用） | — | F1(P0)/F2-F3(P1) 采纳；F4/F5/F6 记录不改 |

- 构建链复现：本目录 `src\` 原样重建 == `A4739735…`（165,976,166 B，逐字节）。
- DLL 构建：便携 clang 23（llvm-mingw）+ CMake/Ninja，`final24merge\dll` 树原样重建 == 2,267,648 B（仅 build 路径字符串不同，非逐字节）。

---

## 2. 修复 1（P0，audit F1）：DS 默认抖动 = PS1 dither

### 2.1 问题
`gpu_ds.dll` 默认 dither=`truecolor`（关抖动），而软件/GL 后端默认保留 PS1 dither（原版观感）。
DS 1x/4x/8x 在渐变/光照区出现**可见色带**。审计 title 背景 ROI（只读引用
`m3-gfx-audit/evidence/sheet_dither_*.png`）：soft/GL 118 色/最大同色 run 27/梯度 4.05，
DS1x 默认 87/59/0.25。

### 2.2 改动
- `src\program.cs`：DS 模式且未显式给 `--gpu-ds-dither`、且外部未预置 `DQ4_DS_DITHER` 时，
  默认写 `DQ4_DS_DITHER=unscaled`（CLI 名即 `psx`）并打一行 log。
  显式 `--gpu-ds-dither truecolor|scaled|psx-blend|...` 仍然优先 → 保留可选档位。
- 13 个**非 wide** 启动器（见 `bin\final\launchers\`）：`--gpu-ds-dither truecolor` → `psx`。
  wide 启动器**未改**（宽屏暂停）。
- 未改 DLL、未改面板、未改 soft/GL 默认（GL `GpuDither` 仍默认开 = 原版）。

### 2.3 我的独立复测（本目录，title 背景 ROI (140,8)-(250,160) @1x，frame 30）

| 档 | 唯一色 | 最大同色 run | 平均梯度 |
|---|---:|---:|---:|
| soft 1x | 210 | 27 | 4.167 |
| GL 1x | 210 | 27 | 4.164 |
| **DS 1x 候选（psx）** | **207** | **27** | **4.208** |
| DS 1x 旧默认（truecolor，参照 exe） | 152 | 59 | 0.310 |
| GL 4x | 210 | 108 | 1.035 |
| **DS 4x 候选（psx）** | **220** | **104** | **1.092** |
| DS 8x 候选（psx） | 221 | 208 | 0.550 |

- 1x 三后端一致性（同帧逐像素，title frame 30/60）：
  soft↔GL MAE **0.011**（maxd 9）；soft↔**DS 候选(psx)** MAE **0.44**（maxd 9）；soft↔DS 旧默认 MAE 2.07。
  → 候选 DS 与 soft/GL 的差只剩 1 LSB 级抖动图案差，几何/文字/窗口 0 变化。
- 证据图：`bin\final\evidence\dither_title_{soft1x,gl1x,ds1x_psx_cand,ds1x_truecolor_old,gl4x,ds4x_psx_cand,ds8x_psx_cand}.png`。

### 2.4 边界
- 改的是"DS 档默认观感"，使 DS 向 soft/GL/原版对齐；soft/GL 默认路径**逐字节不变**（见 §5）。
- `scaled` 档审计实测为输出像素级噪声、与 soft/GL 不一致，**不推荐**，仅保留为可选。

---

## 3. 修复 2（P1，audit F2）：DS 4x/8x 读档首帧 256×240 → 目标 Nx

### 3.1 问题（修复前，本目录/审计均复现）
`--load-state`（= F9 同一路径）加载**legacy（软件/GL 存档）**后，DS 4x/8x 的**第 0 帧以 256×240
native 输出**，第 1 帧起才是 1024×960 / 2048×1920；窗口/呈现会看到一帧尺寸跳变，F2/自动截图首帧尺寸错误。
根因（源码定位）：`abi_v1.cpp` 的 `ResolveHiresScanoutPlan()` 在
`legacy_snapshot_pending || scanout_override != nullptr` 时返回 false（legacy 首帧必须走 1x CPU
scanout 显示"读档时刻的 VRAM 快照"），于是这一帧永远不进入 true-scanout 路径。

### 3.2 改动（`dll\src\abi\abi_v1.cpp`，1 个 hunk，`patch\m3_firstframe_nx_dll.patch`）
- `ProduceScanoutFrame()`：CPU scanout 分支记录 `legacy_cpu_frame = (ctx->scanout_override != nullptr)`；
  在 overlay blits 之后、present stage 之前，若该帧是 legacy 快照帧且请求了 Nx true-scanout，
  调用新增 `ExpandFrameNearestNx()` 把完成的 1x 帧做**精确 NxN 最近邻复制**，并更新
  `frame_w/frame_h/display_info/reserved[0]/hires_scale_applied`。
- 生效倍率 = `min(opt_scanout_scale, internal_resolution_scale)`（与 `ResolveHiresScanoutPlan` 一致），
  并按 2560×1920 上限 clamp；只在默认 present 管线（nearest、无 present scale/aspect/postfx）、
  4:3、显示开启、非 wide、非 24bit/480i 时生效。
- 边界：`--gpu-ds-res 1 --gpu-ds-scanout 4`（被 DLL 告警回退 1x）**不会**被扩（min=1）；
  `--gpu-ds-res 8 --gpu-ds-scanout 4`（SSAA）首帧 = 1024×960（=4x 输出）✓。

### 3.3 证明（`bin\final\evidence\firstframe_*`，`work\gate_firstframe_evidence\`）
参照 exe（A4739735，无 `--shot` drain）+ 同一 legacy 存档，stock DLL vs 候选 DLL：

| 场景 | 档 | stock f0 | 候选 f0 | 候选 f0 降采样 vs stock f0 | 其后 6 帧 stock vs 候选 |
|---|---|---|---|---|---|
| church | 4x | 256×240 | **1024×960** | maxd 0（逐像素相同） | 6/6 逐字节相同 |
| church | 8x | 256×240 | **2048×1920** | maxd 0 | 6/6 相同 |
| menu | 4x | 256×240 | **1024×960** | maxd 0 | 6/6 相同 |
| menu | 8x | 256×240 | **2048×1920** | maxd 0 | 6/6 相同 |
| battle | 4x | 256×240 | **1024×960** | maxd 0 | 6/6 相同 |
| battle | 8x | 256×240 | **2048×1920** | maxd 0 | 6/6 相同 |
| title | 4x | 256×240 | **1024×960** | maxd 0 | 6/6 相同 |
| title | 8x | 256×240 | **2048×1920** | maxd 0 | 6/6 相同 |
| GL 4x 对照 | — | — | 1024×960（本来就对） | — | — |

- `work\gate_firstframe_evidence\summary.json` = **13/13 PASS**；`logs\gate_firstframe_evidence.log`。
- 集成（候选 exe 的 `--shot` 先 drain）：`work\gate_firstframe_integration\summary.json` = **13/13 PASS**，
  4x/8x 自动截图首帧也已是 Nx（`logs\gate_firstframe_integration.log`）。

### 3.4 附带（低风险，静音自动化口径）：`--shot` 前 drain
`src\program.cs` 增加 `DrainDsBeforeShot()`：**仅 DS 且 ScanoutScale>1** 时，在 `--shot`/`final.png`
保存前调用 `DrainScanout(true)`（F2 截图本来就有该逻辑，audit F2-3/G4 的 1 帧相位问题）。
**1x 路径不调用**，因此既有 1x 逐字节像素基线完全不变。

### 3.5 已记录但本轮不修（如实披露）
- **F9/读档后 f1–f2 仍有 2 帧"残缺"瞬态**（DS 1x 到 f3 恢复，DS 4x/8x 因异步多一帧到 f4 恢复；
  soft/GL 无）。审计把根因线索指向 lazy VRAM / 异步 scanout；本线实测：
  `DQ4_DS_LAZYVRAM=0` 与"重放 GP0 绘制环境 E1–E6"对该瞬态**均 0 改善**（后者已回退，不留风险代码），
  判断是 native GPU 时序模型在读档后 1–2 帧内与 guest 绘制不同步（非 draw env/非 VRAM 内容）。
  影响：F9/读档后约 16–50 ms 的画面不完整；**f0 已完整且为目标 Nx**（lead 验收目标达成），f3/f4 起完全正常。
- GL 的 4x 是"1x 最近邻放大"而不是真 4x 渲染（audit F4）：属架构差异，本轮不改，只在文档记录。
- 过滤器保持默认 nearest（audit F5：开 linear/bilinear 会糊字，默认正确）；`DQ4_DS_VRAM_READ` 默认不改。

---

## 4. 候选 / 交付物

```
build\tmp\m3-gfx-opt\
├─ bin\final\
│  ├─ dq4pc.exe                 ★ 候选 exe  C363E78E… / 165,976,166 B
│  ├─ gpu_ds.dll                ★ 候选 DLL  BEF45B16… / 2,268,672 B
│  ├─ rollback\gpu_ds.dll       ↩ 回退 DLL = FINAL24/live EC627534… / 2,267,648 B
│  ├─ launchers\                ★ 13 个非 wide 启动器（truecolor→psx），含 advanced\ 层级
│  ├─ docs\M3_GFX_OPT_REPORT.md（本报告）、M3_GFX_DEPLOY_ROLLBACK.md
│  ├─ patch\m3_dither_default_psx_exe.patch、m3_firstframe_nx_dll.patch
│  ├─ evidence\                 首帧 stock/候选 PNG 对（8 组）+ dither ROI 对照图（7 张）
│  ├─ logs\                     CN 4 档、首帧 evidence/integration、JP、构建日志
│  ├─ SHA256SUMS.txt、README.txt
├─ src\  (60 文件，仅 program.cs 改动)
├─ dll\  (66 文件，仅 src\abi\abi_v1.cpp 改动；bin\gpu_ds.dll 为构建产物)
├─ patch\ candidate.json REPORT.md docs\ work\ logs\ tools\
```

- 未含：镜像/BIOS/记忆卡/用户存档/译文/字库/侧车；未发布（仅本地候选）。
- 候选只替换 exe + DLL（+ 需要新默认的启动器）即可，ABI/存档格式不变；旧 DLL/旧 exe 仍可单独使用（fail-open）。
- 包内 `bin\pkg\` 是本目录私有测试包（exe/dll/data/save 私有副本），不属于交付。

---

## 5. 门禁结果（全部在本目录执行）

| 门禁 | 结果 | 证据 |
|---|---|---|
| **首帧矩阵**（church/menu/battle/title × DS4x/8x × stock/cand DLL；ref exe 证据口径） | ✅ **13/13 PASS**（stock f0=1x；cand f0=Nx；cand f0 降采样 == stock f0 **maxd 0**；后续帧 0 差；GL4x 对照通过） | `work\gate_firstframe_evidence\summary.json`、`logs\gate_firstframe_evidence.log` |
| 首帧矩阵（集成口径，候选 exe 的 `--shot` drain） | ✅ **13/13 PASS** | `work\gate_firstframe_integration\summary.json` |
| **CN 5/5 × {DS1x, DS4x, DS8x, soft1x}**（出货默认 psx；另一轮显式 truecolor 也 PASS） | ✅ **4 档全 PASS 5/5**（结束帧 10301/8321/8762/8100/10928；cn_glyphs=1860） | `logs\cn_m3_*.log`、`work\cn\` |
| **CN 验收截图尺寸分布**（同一轮，5 场景 × 97 张/档） | ✅ **97/97 全部为目标尺寸**：DS1x 256×240、**DS4x 97× 1024×960**、**DS8x 97× 2048×1920**、soft 256×240（即 legacy 读档首帧 1x 已在接受门禁里消失） | `work\cn\m3_*_shots\`、`logs\cn_m3_*.log` |
| **JP 标题**（final24 官方 exe vs 候选 exe，GL） | ✅ 5/5 PNG **逐字节相同**；`[end] frames=4321 cycles=2439118402` 一致 | `logs\jp_cmp.log`、`work\jp\` |
| **F5/F9 + 双卡**（`--quickstate-test 3`，GL/DS1x/DS4x） | ✅ `FAILS=0`、两卡 sha 不变；DS 退出 0xC0000005 为 FINAL21-24 既有基线（测试本身 FAILS=0） | `work\qsave_summary.json` |
| **GL/soft 默认路径零回归**（旧 exe A4739735 vs 候选 exe，1x） | ✅ GL 1x 4/4、soft 1x 4/4 **逐字节相同** | `work\runs\v2_*_ref|_cand` |
| **1x 三后端一致性**（title/战斗读档） | ✅ soft↔GL MAE 0.011；soft↔DS(psx) MAE 0.44（maxd 9=1 LSB）；旧 DS truecolor 2.07 | 本报告 §2.3 |
| **DS 4x/8x 结构** | ✅ DS4x(psx) 降采样 vs GL4x 降采样：2D/文字一致（ROI 梯度 1.09 vs 1.04）；3D 采样差异为真 4x 预期 | §2.3 表 |
| **1x 默认像素基线** | ✅ `--shot` drain 只作用于 4x/8x；1x 帧路径不变（首帧矩阵 1x 用例 6/6 相同） | `work\gate_firstframe_evidence\summary.json` |
| **wide** | ⏸ 按用户指令暂停；未改任何 wide 启动器/DLL wide 逻辑；未作为门禁 | — |

---

## 6. 复跑（本目录）

```powershell
$M='D:\dq4-kit\dq4-port\pcport\build\tmp\m3-gfx-opt'
# 构建（先 exe 后 DLL）
powershell -NoProfile -File "$M\build_cs.ps1" -SelfContained -R2R
powershell -NoProfile -File "$M\dll\build.ps1"
# 首帧门禁（evidence = ref exe 无 drain；integration = 候选 exe）
powershell -NoProfile -File "$M\tools\gate_firstframe.ps1" -Exe "$M\bin\ref\dq4pc_ref_A4739735.exe" -OutTag '_evidence'
powershell -NoProfile -File "$M\tools\gate_firstframe.ps1" -OutTag '_integration'
# CN 5/5 × 4 档（出货默认 dither=psx）
powershell -NoProfile -File "$M\tools\gate_cn_m3.ps1"
# JP / F5F9
powershell -NoProfile -File "$M\tools\gate_jp_m3.ps1"
powershell -NoProfile -File "$M\tools\gate_qsave_m3.ps1"
```

---

## 7. 风险 / 限制

1. **启动器必须成对更新**：live D 的 DS 启动器显式传 `--gpu-ds-dither truecolor`，会覆盖 exe 新默认；
   部署时需同时替换 `bin\final\launchers\` 中 13 个文件（或至少 4:3 的 11 个；wide 2 个不动）。
   若只换 exe+DLL 不换启动器：dither 仍为 truecolor（不坏，只是色带仍在），首帧修复仍生效。
2. 读档后 f1–f2 瞬态仍存在（见 §3.5），f0 已达标；判断为 native 时序模型问题，本轮不动。
3. `--shot` 的 drain 仅 4x/8x 生效，1x 自动化像素基线不变；4x/8x 的自动化截图相位变为"当前帧"
   （这正是 audit F3 的意图），与旧基线比较时以内容/结构为准。
4. GL 4x ≠ 真 4x（架构差异，记录不改）；4x/8x 文字仍是 1x 字模整数块（预期，不加过滤）。
5. 未做真窗口 F2/面板/取名覆盖层在 8x 的逐像素复验（窗口层改动未涉及；验证以 headless 显示路径 + 既有窗口门禁证据为准）。
6. DLL 为 DuckStation 派生源码构建（CC BY-NC-ND），仅个人本地自用，不发布。
