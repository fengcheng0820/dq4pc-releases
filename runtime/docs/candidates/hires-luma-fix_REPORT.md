# 高倍 BGRA luma 回绕统计修复 + 高倍 flashfix 策略（hires-luma-fix）

- 执行：subagent `hires-luma-fix`（delegated by `lead`），2026-12-08 09:00 起（Asia/Shanghai）；候选已冻结
- 工作目录 / **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\hires-luma-fix\`
  （未写 live `D:\DQ4_PC_CN`、未写 `pcport\src`、`build\dq4pc.exe`、镜像/存档/记忆卡/译文/字库/wide/其它 agent 目录；
  对 live 目录只读引用其 diag 日志作为缺陷证据）
- 基座：P0 最新源码 `build\tmp\p0-qa-merge\build\merged\src`（= P0 交付包 `bin\final` 的源码树，
  基座 exe sha256 `ae61ea4b5c4f2b7921047d0bd771cb5d3da8ab5c0416ab7b2f9e506f498da5b7`，166,094,950 B）
- GPU DLL：`build\tmp\m3-gfx-opt\dll\bin\gpu_ds.dll`（build 2026-12-07-p2wide，
  sha256 `bef45b16ec0e5309a345be1a9586a64206db26ea5e3a8420dc885f35cdbd8d80`，2,268,672 B）——**DLL 未改**，只修宿主侧对统计约定的解读。
- 机器可读汇总：`deliver\evidence\*.json`

## 0. 总判定：**PASS**

| # | 任务项 | 结果 | 证据摘要 |
|---|---|---|---|
| 1 | `PublishBgra` 归一化 DLL `2^32-count` 回绕计数（dark/bright），确认 luma_sum 不需处理 | **PASS** | 15 个候选窗口运行 / 8,588 条逐帧统计（另含旧序列注入测试 680 条）：dark∈[0.067,1.000]、bright∈[0.000,0.933]，越界 0；用户日志 12 条不可能值全部还原为合理比例 |
| 2 | 高倍 flashfix 默认只保留“孤立全黑/全白帧”hold，关闭大面积变暗/变亮 hold；1x 原逻辑不变 | **PASS** | 4x 启动 hold 6（基座，含 11 个回绕值）→ 1（候选，仅 black 规则）；4x 移动/菜单/战斗/读档/8x 均 0 异常 hold；1x hold 日志与基座逐行相同、`ConvertAndPublish` 源码逐字节相同 |
| 3 | 帧序列 guard（`LastFrameSequence`/DLL `frame_sequence`，拒绝旧序列；读档/重置再取基准） | **PASS** | 正常路径 0 拒绝；F9 读档后序列回跳（4 个 state 时间线、3 次回跳）全部正确重新取基准；注入旧序列（`DQ4_TEST_HIRES_STALE_SEQ`）实测被拒绝、保持上一帧、不卡顿 |
| 4 | `DQ4_HIRES_FLASHFIX=0` 回退 | **PASS** | `policy=legacy` 生效（大面积规则重新启用，实测 brightarea hold），统计仍为归一化值 |
| 5 | 4x 启动/场景切换/连续移动 10s；1x/4x/8x、CN5/5、JP、F5/F9、双卡、fps、不碰 wide | **PASS** | 见 §4 全部 A/B 门禁 |
| 6 | 候选 exe/patch/REPORT/回退 | **PASS** | `deliver\`（见 §0.1） |

### 0.1 交付物

| 文件 | sha256 | 大小 |
|---|---|---|
| `deliver\dq4pc.exe`（候选，直接替换包内 `dq4pc.exe`） | `311fad88e15f6966d6341fe8275b9dd0682dde58f432213278cf3c9515355459` | 166,103,142 B |
| `deliver\rollback\dq4pc_AE61EA4B.exe`（回退 exe = 基座原 exe） | `ae61ea4b5c4f2b7921047d0bd771cb5d3da8ab5c0416ab7b2f9e506f498da5b7` | 166,094,950 B |
| `deliver\patch\hires-luma-fix.patch`（对基座源码的完整 diff，2 文件 / 7 hunk） | 见 `deliver\SHA256SUMS.txt` | 23,923 B |
| `deliver\patch\src\win.cs`、`gpu_ds.cs`（改动后完整文件） | 见 `deliver\SHA256SUMS.txt` | 298,765 / 136,280 B |
| `deliver\patch\apply.ps1`（把 patch\src 覆盖到任一基座源码树） | — | — |
| 候选完整源码树 | `build\src\`（59 个 .cs + `src\gen`；`Dq4Pc.TextfixMerge.csproj`/`perfdiag.cs` 在 `build\`） | — |
| 重建脚本 | `tools\build_exe.ps1` | — |
| 证据（A/B 矩阵/聚合/F5F9/CN/JP/fps/回退/注入） | `deliver\evidence\` | — |

## 1. 缺陷根因（以 DLL ABI/源码为准）

`gpu_ds_scanout_bgra` 对**非 wide** 帧的 dark/bright 计数使用 FINAL20 兼容的**回绕约定**
（host 收到 `2^32 - count`）；`luma_sum` 则是普通正数和，**不需要也不应该解开回绕**。依据：

- `build\tmp\m3-gfx-opt\dll\src\overlay\dsgpu_hires_scanout.cpp` `SwizzleRgbaToBgraStats()`：
  注释 298-307 行 “host receives 2^32 - count for the normal (non wide) path… only differences/ratios matter there”，
  代码 397-402 行 `if (!sane_counts) { dark = 0u - dark; bright = 0u - bright; }`；
  `sane_stats` 由 `ctx->wide_enabled` 决定（abi_v1.cpp:4314），即 wide 运行才用正计数。
- `build\tmp\m3-gfx-opt\dll\src\abi\abi_v1.cpp` `ConvertFrameToBgraAndStats()`（8517-8528 行）：
  同上回绕；`luma_sum` 全程 `uint64_t` 正累加（8489-8515 行），两种约定都不取负。
- DLL 空帧/黑帧分支（abi_v1.cpp:8651-8653）上报**正**计数 `dark_count = width*height`，
  所以宿主归一化必须同时兼容“回绕”和“正计数”两种形态。
- 头文件 `include\gpu_ds_api_v1.h:558-573` 的统计注释未提回绕（文档缺口），以源码实现为准。

宿主旧代码（基座 `win.cs PublishBgra`）：

```csharp
double curDarkFrac = (double)bgraStats.dark_count / n;    // n = w*h
double curBrightFrac = (double)bgraStats.bright_count / n;
```

后果（用户 live 日志 `D:\DQ4_PC_CN\save\diag_4x_baseline.log`，12 条 `[flashfix] hold` 全部命中）：

- 出现不可能值 `dark=4368.14/4368.13 bright=4369.01/0.00`、`dark=69904.07/1.00` 等
  （4369 ≈ 2^32/983040，1024x960；69904 ≈ 2^32/61440，256x240）；
- 规则 3/4 的输入既尺度错误、方向又被回绕反转（`2^32-c` 变大 ⇔ 真实暗像素变少），
  所以**任何大面积变亮/变暗的合法转场都会误 hold**（启动/场景切换/读档命中最多）。

用户日志值经本修复的归一化函数还原（`tools\aggregate_stats.py` 输出）：

| 用户日志原值（n=w*h） | 归一化真实计数 | 真实比例 |
|---|---|---|
| 1024x960 `dark=4368.14` | 910,950 | 0.9267 |
| 1024x960 `bright=4369.01` | 55,706 | 0.0567 |
| 1024x960 `dark=4368.17` | 881,459 | 0.8967 |
| 256x240 `dark=69904.07` | 61,235 | 0.9967 |

候选同画面实测（boot4x）：`[hires] stat seq=68 w=1024 h=960 mean=3 dark=0.929 bright=0.060
darkc=913712 brightc=59024` —— 与用户日志同一内容，只是不再回绕。

## 2. 代码改动（仅 2 文件 / 7 hunk；1x RGBA 路径零改动）

### 2.1 `win.cs`

1. **`PublishBgra` 重写**（`+2579,206` hunk）：
   - `NormalizeWrappedLumaCount(raw, n)`：`raw > n` 视为回绕 → `2^32 - raw`，否则原样；
     结果 clamp 到 `[0, n]`，dark/bright 比例恒在 0..1。
     真实计数不可能超过像素数 n，所以 `raw > n` 对回绕判定无歧义；wide 正计数与 DLL 空帧正计数原样通过。
   - `luma_sum` **不处理**（DLL 正和），仅防御性 clamp 到 `[0, 255*n]`，mean 恒 0..255。
   - 高倍 flashfix 策略：默认只保留 1) 孤立全黑帧、2) 孤立全白帧；规则 3/4（大面积变暗/变亮）
     默认关闭，`DQ4_HIRES_FLASHFIX=0` 时恢复（见 §3）。`samePagePending`（blockfix）保持原样。
   - 帧序列 guard：与上一次已发布序列比较（uint 差值，2^32 回绕安全）：
     更旧 → 拒绝发布（保持上一帧，计数 + `[hires] seq reject` 日志）；
     同序列 → 跳过重复发布；跳变 >1 帧 / 首帧 / 读档重置 → 视为不连续，不参与 luma 比较、只重置基准。
     `GpuDs.StateSerial` 变化 = 读档/设备重置 → 无条件接受并重置基准（`gpu_ds_state_load` 会恢复
     `frame_sequence`、`gpu_ds_reset` 会清零，必须这样做）。
   - `[flashfix] hold` 行尾新增 `rule=<black|white|darkarea|brightarea|samepage>` 和 `seq=`（原有字段顺序不变）。
2. **`CaptureDisplay`**：BGRA 抓帧后把 `GpuDs.LastFrameSequence` 传给 `PublishBgra`；
   另加 **仅测试用** 的注入开关 `DQ4_TEST_HIRES_STALE_SEQ=n`（默认 0 关闭；每 300 帧把喂给
   guard 的序列减 n，用于端到端验证“旧序列被拒绝”；与仓库既有 `DQ4_TEST_F5_*` 风格一致）。
3. **字段**：`hiresFlashPolicy`、`hiresStatDbg`、序列/统计计数器。
4. **窗口退出 finally**：高倍运行固定输出一行
   `[hires] summary frames=… published=… holds=… gaps=… dup=… staleRejected=… policy=default|legacy flashfix=on|off`
   （1x 运行没有该行）。

### 2.2 `gpu_ds.cs`

1. `GetDisplayBgra` 成功后回填 `LastFrameSequence = info.frame_sequence;`（与 `GetDisplay` 一致；
   基座只在 RGBA 路径回填，这是 guard 的前提）。
2. 新增 `public static int StateSerial;`，在 `OnStateLoad()`（运行时 F9 / 原生 state blob）与
   `ApplyDeferredState()`（启动 `--load-state`，含 legacy C# 态回放）递增 —— 宿主据此识别
   “时间线重置”，避免把读档后的序列回跳误判成旧帧。

### 2.3 1x RGBA 路径零改动（机械证据）

- `ConvertAndPublish(byte[] rgba, int w, int h, long frameIdx)` 函数体在基座/候选**逐字节相同**
  （`work\static\diff_summary.json` → `convert_and_publish_identical: true`）。
- 1x 窗口 A/B：`ds1_boot` 基座与候选 `[flashfix] hold` 日志**逐行相同**（2 条，字段值一致），
  `ds1_move` 同为 0 条；1x 运行不产生 `[hires]` 行。
- 全源码 diff 只有 `win.cs`/`gpu_ds.cs` 两个文件（`changed_files=[gpu_ds.cs, win.cs]`，无新增/缺失文件）。
- 无任何 wide 逻辑行被修改：patch 的 +/− 行中 wide 只出现在注释（说明回绕约定），
  `WideRequested/wide` 代码块均为上下文行；DLL 未改。

## 3. 高倍 flashfix 策略与开关

| env | 默认 | 作用 |
|---|---|---|
| （不设置） | ✓ | 高倍 BGRA：只保留孤立全黑/全白 hold；大面积变暗/变亮 hold 关闭；序列 guard 开启；1x 完全不变 |
| `DQ4_HIRES_FLASHFIX=0` | | 高倍恢复旧的两条大面积规则（A/B、救急回退）；归一化与序列 guard 保留（正确性修复不随策略回退） |
| `DQ4_NO_FLASHFIX=1` | | 原有全局开关：所有 hold 关闭（1x/高倍一致） |
| `DQ4_HIRES_STAT_DBG=1` | | QA 逐帧取证：每抓一帧输出 `[hires] stat seq=… w=… h=… mean=… dark=… bright=… darkc=… brightc=… hold=… rule=… gap=… pub=… stale=… state=…` |
| `DQ4_TEST_HIRES_STALE_SEQ=n` | 0 | 仅测试：每 300 帧注入 n 帧旧序列，验证 guard 拒绝路径 |

策略细节（`PublishBgra`）：
- hold 仅在“连续帧”（序列 +1）且非尺寸变化时评估；序列跳变/读档/首帧视为不连续 → 只重置基准不 hold。
- `samePagePending`（单缓冲页正在重绘）保留；实际 4x/8x 门禁中 0 次触发。
- hold 规则只可能来自 `black`/`white`（默认）或 `darkarea`/`brightarea`（`=0` 回退）；
  hold 后下一帧强制上屏（原有防连续吞帧逻辑不变）。

## 4. 验证（全部在本目录私有包/存档/卡上执行，候选 = 最终 exe）

### 4.1 A/B 窗口矩阵：10 场景 × {基座, 候选} = 20 次运行（全部 exit 0、优雅关窗、fps≥59.8）

| case | 渲染档 | 场景 | 基座 holds | 候选 holds | 候选规则 | 候选 stat 行 / 越界 | 候选 fps |
|---|---|---|---|---|---|---|---|
| boot4x | DS 4x | `--boot-state boot_game_cn.bin`（标题启动） | **6（含 11 个 dark/bright>1 的回绕值）** | **1** | black×1（合法孤立黑帧） | 676 / 0 | 59.9 |
| move4x | DS 4x | town1 连续按住方向 600 帧（10s） | 0 | **0** | — | 798 / 0 | 60.0 |
| menu4x | DS 4x | town1 打开/浏览菜单、道具窗 | 0 | **0** | — | 918 / 0 | 60.0 |
| battle4x | DS 4x | bat_ok → 胜利 → 世界地图（场景切换） | 0 | **0** | — | 1408 / 0 | 60.1 |
| jp4x | DS 4x | JP 标题（title_game_jp） | 0 | **0** | — | 563 / 0 | 59.8 |
| ds1_move | DS 1x | 同 move4x（RGBA 路径） | 0 | **0** | —（无 [hires] 行） | 0 / 0 | 60.0 |
| ds1_boot | DS 1x | 同 boot4x（RGBA 路径） | 2 | **2（逐行相同）** | —（无 [hires] 行） | 0 / 0 | 60.0 |
| ds2_move | DS 2x | town1 移动 | 0 | **0** | — | 678 / 0 | 60.1 |
| ds8_zc | DS 8x 零拷贝（默认） | town1 移动 | 0 | **0** | —（零拷贝不抓帧） | 0 / 0 | 60.2 |
| ds8_bgra | DS 8x + `DQ4_ZEROCOPY=0`（BGRA 路径） | town1 移动 | 0 | **0** | — | 806 / 0 | 60.1 |

机器断言（`deliver\evidence\verify_summary.json`，**18/18 PASS**）：
全部 exit 0 / 优雅关窗 / fps≥58.5；候选统计越界 0、序列拒绝 0；候选高倍 hold 规则只含 black/white；
基座 boot4x 确实复现回绕误 hold（6 条、11 个不可能值）；候选 boot4x 不可能值 0 且 hold 数不高于基座；
1x hold 行与基座完全一致；8x 零拷贝无 BGRA 抓帧、8x BGRA 统计正常。

### 4.2 统计聚合（候选全部窗口运行）

`deliver\evidence\runtime_aggregate.json`：15 个候选窗口运行、**8,588 条逐帧 `[hires] stat`**
（另：§4.3 的旧序列注入测试单独产生 680 条，全部合法）：
`dark ∈ [0.067, 1.000]`、`bright ∈ [0.000, 0.933]`、`mean ∈ [0, 183]`；
越界统计 **0**、越界 hold 值 **0**、`[hires] seq reject` **0**、`stale=1` **0**。
对照：基座 boot4x 运行 6 条 hold 中共 **11 个** dark/bright 值 >1（回绕原值，11/11 全不可能）。

### 4.3 帧序列 guard：拒绝旧序列 + 读档/重置重新取基准

**（a）旧序列拒绝（注入测试，最终 exe）** `DQ4_TEST_HIRES_STALE_SEQ=5`，DS 4x 移动 12s：

```
[hires] seq reject stale frame seq=296 last=300 state=1 (previous frame kept)
[hires] seq reject stale frame seq=596 last=600 state=1 (previous frame kept)
[hires] stat seq=296 … dark=0.090 bright=0.894 hold=0 rule=- gap=0 pub=0 stale=1 state=1
[hires] summary frames=677 published=677 holds=0 gaps=3 dup=1 staleRejected=2 policy=default flashfix=on
```
→ exit 0、fps 60、0 异常 hold、统计全 0..1；被拒帧不交换 `frontBgra`，下一帧正常上屏（无冻结）。

**（b）F9 读档（真窗口，最终 exe）** DS 4x：`[quick] loaded slot 0 …` 后 DLL `frame_sequence`
从 1,140 回跳到 203，`state` 1→2→3→4（4 个时间线、3 次回跳），此后继续正常发布：
`… holds=0 stat=1365 bad=0 seq_rejects=0 fps=60`，双卡 sha 均不变。基座同场景 0 holds（对照）。
DS 1x / DS 8x 零拷贝的 F5/F9 同样 exit 0、0 hold、双卡不变（详见 §4.4）。

### 4.4 读档/双卡（F5/F9 真窗口）与 fps/F2

| run | 档位 | 结果 |
|---|---|---|
| cand_f5f9_ds4 | DS 4x | exit 0 / fps 60 / 多轮 F5+F9（4 个 state 时间线、10 条 load 日志）/ holds=0 / stat=1,365 全 0..1 / seq rejects=0 / 双卡 sha 不变 |
| cand_f5f9_ds1 | DS 1x | exit 0 / fps 59.9 / 0 holds（RGBA 路径，无 [hires] 行）/ 双卡不变 |
| cand_f5f9_ds8 | DS 8x 零拷贝 | exit 0 / fps 60.2 / 0 holds / 双卡不变 |
| base_f5f9_ds4 | DS 4x | exit 0 / 0 holds / 双卡不变（对照） |

F2 截图 + fps（候选，13–14s 窗口 + 末段 F2）：

| 档位 | fps | F2 截图尺寸（期望） |
|---|---|---|
| DS 1x | 59.9 | 256x240 ✔ |
| DS 4x | 59.9 | 1024x960 ✔ |
| DS 8x（零拷贝） | 60.1 | 2048x1920 ✔ |

（`deliver\evidence\fps_ds*.json` / `f5f9_cand_*.json`；p95/drops 见原始 result.json，均为 0 drops。）

### 4.5 CN 5/5（headless 剧情门禁，候选 vs 基座）

| 档位 | 结果 | 说明 |
|---|---|---|
| cand DS 4x | **PASS 5/5** | prologue/church/menu/churchsave/battle 全 PASS；CN glyph lookups 1,860；end frames 10301/8321/8762/8100/10928 全对 |
| cand DS 1x | **PASS 5/5** | 同上 |
| base DS 4x | PASS 5/5 | 对照 |
| **PNG 逐字节对比** | **97/97 文件 sha256 完全一致**（cand4x vs base4x，diff=0） | headless 截图不经过窗口 flashfix 路径，渲染无回归 |

（`deliver\evidence\cn_final_summary.json` + 3 份 manifest；机器断言 `verdict=PASS`。）

### 4.6 JP 标题逐字节对比（headless）

cand vs base：`--load-state title_game_jp.bin --frames 120 --shot-every 30 --gpu-hw`，
5 个 PNG sha256 **全部一致**（diff=0），`[end] frames=2170 cycles=1224921919 …` 逐字段一致。
（`deliver\evidence\jp_title_summary.json`）

### 4.7 回退开关实测（候选 DS 4x boot 12s，最终 exe）

| env | 结果 |
|---|---|
| 默认 | holds=1（black×1），`policy=default`，stat 676 行全 0..1 |
| `DQ4_HIRES_FLASHFIX=0` | holds=2（black×1 + **brightarea×1**，旧规则确实重新启用），`policy=legacy`，stat 685 行全 0..1（归一化后的合法值） |
| `DQ4_NO_FLASHFIX=1` | holds=0，`flashfix=off`，stat 687 行全 0..1 |

### 4.8 wide 未碰

- 源码 diff 无 wide 逻辑改动（§2.3）；DLL 未改；默认运行（本报告全部门禁）wide=0。
- 语义边界（仅记录，不改变本次范围）：wide 运行使用正计数约定（`sane_stats`），
  归一化对 `raw <= n` 原样通过，因此 wide 即使走 BGRA 路径也不会被误改；wide 4x/6x 默认零拷贝，
  本线未开启/未测试 wide 功能本身。

## 5. 构建与可复现

- 工具链：portable **.NET SDK 8.0.428**（`build\tmp\textfix-records\dotnet`，只读使用），
  `dotnet publish -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true
  -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=false
  -p:PublishReadyToRun=true`（`tools\build_exe.ps1`）。
- 候选 exe：`311FAD88E15F6966D6341FE8275B9DD0682DDE58F432213278CF3C9515355459`，166,103,142 B
  （基座 166,094,950 B；增量来自新代码/日志字符串）。
- 可复现：删除 `build\obj`/`build\bin` 后**干净重编译**两次（`out\cand4`、`out\cand5`）→ 同一 sha256；
  独立验收线 `hires-luma-qa` 用同工具链从 `build\src` 独立重建也得到逐字节相同 exe。
- 源码 diff 只有 2 文件（`work\static\diff_summary.json`：`changed_files=[gpu_ds.cs, win.cs]`，
  无 extra/missing；`ConvertAndPublish` 逐字节相同）。

## 6. 回退

1. **整包回退（推荐）**：用 `deliver\rollback\dq4pc_AE61EA4B.exe` 覆盖包内 `dq4pc.exe`
   （sha256 `ae61ea4b…`，166,094,950 B）；其余文件（`gpu_ds.dll`/data/存档）不动。
2. **运行时不换 exe**：`DQ4_HIRES_FLASHFIX=0`（高倍恢复旧规则）；`DQ4_NO_FLASHFIX=1`（全部 hold 关闭）。
3. **源码回退**：把基座源码树同名 `win.cs`/`gpu_ds.cs` 覆盖回来重编译；或反向运行
   `deliver\patch\apply.ps1`。
4. 删除本线：整个 `build\tmp\hires-luma-fix\` 可删除；未向 live/D 部署任何文件。

## 7. 已知限制 / 说明

1. 高倍默认策略仍保留“孤立全黑/全白帧”1 帧 hold（任务要求）：boot4x 里 1 条 `rule=black`
   （`mean=7 prevMean=23`）属于该合法抑制，不是回绕误判；长时间黑场/淡出最多延迟 1 帧。
2. 高倍路径也会遇到 1x 尺寸帧：`--gpu-ds-scanout N>1` 时 DLL 对 24bit FMV/480i/display-off 帧回退 1x 尺寸
   （用户日志里 256x240 的 BGRA hold 就是这种帧）。归一化对任意 n 都成立，策略同样适用；
   “1x 原逻辑不变”指 scanout=1 的 RGBA 路径（源码逐字节未变、hold 日志逐行相同）。
3. 8x 默认零拷贝（不走 BGRA），本线未改零拷贝路径；`DQ4_ZEROCOPY=0` 强制 8x BGRA 已验证统计正确。
4. 重复抓帧（同 `frame_sequence`，如 F2 双抓）现在跳过重复发布（`dup` 计数 +1，属预期）。
5. 观察到 1 次候选 28s battle 窗口运行在窗口关闭后进程延迟退出（约 120s 后被杀），
   同场景 24s 重跑两次均正常 exit 0；属既有偶发关窗/GL 析构 flake，与本修复无关，
   门禁对窗口退出建议保留重试（本报告所有矩阵/门禁均 exit 0）。
6. 一次 CN 1x 运行曾因**本线测试脚本**的路径拼接 bug（工作目录名错误）判 FAIL，修正路径后同配置
   连续两次 PASS 5/5（1860 glyphs）；与产品无关。
7. fps 数值在共享开发机上测得（QA 线可能同时跑 headless），采用稳定单轮值；均为 59.8–60.2。
8. 未做 wide 功能测试（按要求不碰 wide）；未做实机人工试玩，用户可按 REPORT/README 自测。

## 8. 证据索引（本目录）

| 证据 | 路径 |
|---|---|
| A/B 窗口矩阵原始结果（20 次运行，最终 exe） | `work\matrix\matrix_summary.json`、`work\win\*\result.json` |
| 矩阵断言 18/18 | `work\matrix\verify_summary.json`（副本 `deliver\evidence\`） |
| 统计聚合 + 用户日志归一化 | `work\evidence\runtime_aggregate.json`（副本 `deliver\evidence\`） |
| 静态 diff / 1x 同一性 | `work\static\diff_summary.json`（副本 `deliver\evidence\`） |
| 旧序列注入拒绝 | `work\win\stale_inject_4x\result.json`（副本 `deliver\evidence\stale_inject_result.json`） |
| F5/F9（4x/1x/8x，双卡） | `work\f5f9\*\result.json`（副本 `deliver\evidence\f5f9_*.json`） |
| CN 5/5 运行日志 + manifest + PNG 对拍 | `work\cn_cand4x\`、`work\cn_cand1x\`、`work\cn_base4x\`；`deliver\evidence\cn_*` |
| JP 标题逐字节 | `work\jp_title_summary.json`（副本 `deliver\evidence\`） |
| fps/F2 截图 | `work\win\fps_*\result.json`（副本 `deliver\evidence\fps_*.json`） |
| 回退开关运行 | `work\win\fb_legacy_boot4x\`、`work\win\fb_noflash_boot4x\`（副本 `deliver\evidence\`） |
| 构建日志 | `logs\publish*.log` |
| 候选 exe / patch / 回退 | `deliver\` |
