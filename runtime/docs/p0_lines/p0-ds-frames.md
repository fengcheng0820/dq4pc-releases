# P0 DS-frames —— DS 读档 / F9 后 f1–f2 画面残缺修复

- 线：`p0-ds-frames`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\p0-ds-frames\`
  未改 live `D:\DQ4_PC_CN`、未改 `pcport\src` / `pcport\build\dq4pc.exe`、未改镜像/BIOS/用户存档/译文/字库/wide/其它 agent 目录。
- 日期：2026-12-07 23:47 – 2026-12-08（Asia/Shanghai）

## 0. 交付物 / 校验

| 文件 | sha256 | 说明 |
|---|---|---|
| `dq4pc.exe` | `0336E5062E04A43209825511BE73BEECEF67F940224F1AFD14E85AABC002F446` | 166,008,934 B，.NET 8.0.428 自包含单文件，flags 同 `textfix-merge\build_exe.ps1 -R2R` |
| `src/gpu.cs` | `BC781ABAC929DA0B71F6361C88838EE59E6CE3D0D950A7D0AC153C674883A4E2` | 相对基座源码改动 |
| `src/gpu_ds.cs` | `8A23EFD5924740F0AEFCE742DA30D42AE22A6EE79BEB360530B96B36FDE2322C` | 相对基座源码改动 |
| `src/savestate.cs` | `ADBB4F682CE02E96265AC4D64D85D9C802F6D0164DC7E103AB8F1CF6776AFE13` | 相对基座源码改动（F9 stale-blob 修复） |
| `patch/p0_ds_frames_legacy_replay.patch` | `10D997A8F650E641990F88E440C359EB3EBE740B2460F1CA9708112128CEC345` | 8,117 B，3 文件 unified diff（a/src b/src，`-p1`），`tools/applypatch.py` 已验可精确复现 `src/` 三文件 |

- 基座（合并基线，只读引用，**本线未改**）：
  - exe：`build\tmp\textfix-merge\bin\final\dq4pc.exe`
    sha256 `5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3`（166,008,934 B）
  - 源码树：`build\tmp\textfix-merge\merged\src`（基座 `gpu.cs` `2417FCB4…`、`gpu_ds.cs` `4324E509…`、`savestate.cs` `11EE6D27…`）
  - gpu_ds.dll：`BEF45B16EC0E5309A345BE1A9586A64206DB26EA5E3A8420DC885F35CDBD8D80`（2,268,672 B）— **未改**
- **部署最小集**：只替换 `dq4pc.exe`。`gpu_ds.dll`、`uitranslate.bin`、`data\cntext`、`data\fontdb` 全部不变。
  （候选 exe 需与原有 `uitranslate.bin` 同目录；exe 从自身目录加载该表。）
- 运行开关：`DQ4_DS_LEGACY_REPLAY=0` 关闭本修复（行为=基座，逐字节验证）。

---

## 1. 问题

`--gpu-ds` 下用 **legacy（软件/GL 渲染器生成的旧格式）存档** 读档（`--load-state`；窗口内 F9 走同一条
`GpuDs.OnStateLoad` legacy 分支，窗口启动 deferred 路径同理）：

- DS 1x：f0 正常（M3 修复后是"读档前最后一帧"快照），**f1、f2 画面残缺**，f3 起恢复；
- DS 4x / 8x：f0 为目标 Nx（M3 修复保持），**f1、f2 残缺**，f3 起恢复；
- soft / GL：无此瞬态。

"残缺"具体内容（`build\state_bat_ok.bin`，战斗场景，DS1x）：
f1/f2 只剩天空/山体背景 + HUD 面板 + 文本框白边，**地面纹理、怪物、窗口半透明填充全部缺失（黑）**；
f1 vs 稳定帧：MAE 45.28、diff 像素 39,950（1x）；4x 46.19 / 8x 46.20。soft 同位置 MAE 0.76（仅 30 fps 动画差）。

复现命令：

```powershell
$B='D:\dq4-kit\dq4-port\pcport\build\tmp\p0-ds-frames'
powershell -NoProfile -File "$B\tools\run.ps1" -Tag repro -State 'D:\dq4-kit\dq4-port\pcport\build\state_bat_ok.bin' `
  -Frames 8 -Every 1 -Backend ds -Res 1 -Scanout 1 -Cn -Exe "$B\pkg\dq4pc.exe"
python "$B\tools\transient.py" "$B\work\repro\shots" --stable 7 --thr 8     # base: bad_frames=1,2
```

## 2. 根因（实测定位）

读档后的 **第一帧（C# f0）在 native GPU 上画残**；DLL 的 M3 首帧 hold 让 f0 显示读档前 VRAM 快照（完整），
于是残缺帧出现在 f1/f2（该游戏 30 fps，一游戏帧占 2 vblank）。

1. `state_bat_ok.bin` 是 legacy 存档（无 `Gpu.dsState` native blob）。其中 C# GPU 状态显示 GP0 FIFO 还压着
   **16 个 word**（`fifoCount=16, fifoHead/Tail=269/285, cmdState=0`）且 DMA2 正在传输
   （`g2Active=True, g2Sync=2, g2ListEnd=False`）：软件/GL 渲染器按模拟时间执行 GP0，vblank 边界存档时
   "已由 DMA2 取回、尚未执行"的命令还在 FIFO 里。
2. DS legacy 分支只做 `gpu_ds_reset + 全 VRAM 上传 + GP1 显示寄存器重放`：
   - 这 16 个 word 被**丢弃** → native 解析器从命令中途开始解析后续 DMA 流；
   - native draw env（E1–E6）被 reset 成默认值，而续接命令属于"存档时刻那一帧的中途"。
3. 结果：续接的 DMA2 链表（该帧后半段：地面/怪物/窗口填充）画不出；下一游戏帧（f3）从干净边界重来后恢复。
   这解释了 M3 报告 §3.5：**只重放 E1–E6 无改善**（缺 FIFO 续接），`DQ4_DS_LAZYVRAM=0` 也无关。
4. 附带发现（真实 F9 必现）：F9 读档前会写 `recover.bin`（`QuickState.SaveRecover` → `OnStateSave` 填
   `Gpu.dsState`）；legacy 存档文件没有 `dsState` 字段，反射回填不会清空 live blob → `GpuDs.OnStateLoad` 把
   读档前的 native blob 误当该存档的 native 状态（C# 旧 RAM/VRAM + 旧 native GPU 混合态）。修复前窗口 F9 读
   legacy 槽不出现 legacy 路径日志，F9 后画面与目标场景不符（截图 vs headless 稳定帧 MAE=58.28）。

## 3. 修复（3 个源文件，最小增量）

### 3.1 `src/gpu.cs`
- 新增 `Gpu.ReplayDrawEnvToDs()`：按原始编码重放 E1 drawMode、E2 texWindow、E3/E4 draw area、E5 draw offset、
  E6 mask set/check 给 native（来自 C# 镜象字段）。
- 新增 `Gpu.ReplayPendingGp0ToDs()`：把 C# GP0 FIFO 中"已取回未执行"的 word 按 FIFO 顺序原样转发 native
  （纯参数等待中的命令先补发已收参数；上传/读回/折线中途无法续接时保守跳过 + 告警 + 清 FIFO，保证 native
  解析器不被污染），然后清空 C# FIFO，避免 DS 模式再次存档时写入陈旧命令。返回重放 word 数。
- 新增静态开关 `LegacyDsReplay`：`DQ4_DS_LEGACY_REPLAY=0` 关闭重放（默认开）。

### 3.2 `src/gpu_ds.cs`
- `OnStateLoad()` legacy 分支：在 `reset + PushVramShadow + ReplayDisplayToDs` 后追加
  `ReplayDrawEnvToDs()` + `ReplayPendingGp0ToDs()`；日志变为
  `legacy savestate -> device reset + shadow upload + display/draw-env replay + N pending GP0 words replayed`。
- `ApplyDeferredState()` legacy 分支（窗口模式设备晚于 `--load-state` 创建）同样追加。
- DS-era 存档（带 `dsState`，正常 F5→F9）完全未改，仍走 `gpu_ds_state_load`。

### 3.3 `src/savestate.cs`
- `Savestate.Load()` 在反射回填前 `psx.gpu.dsState = null`：legacy 文件无该字段 → 不会被旧 blob 污染；
  DS-era 存档由反射恢复自己的 blob（F5/F9 门禁已验证）。修复后窗口 F9 读 legacy 槽正确进入 legacy 路径
  （日志 `+16 pending GP0 words replayed`，F9 后截图 vs headless 稳定帧 MAE=1.81）。

## 4. 验收判据（可执行；QA 可独立复验）

### 4.1 主判据：load-state 逐帧（DS 1x / 4x / 8x）
对 `build\state_bat_ok.bin`（唯一稳定复现该瞬态的 legacy 存档）：

```powershell
$B='D:\dq4-kit\dq4-port\pcport\build\tmp\p0-ds-frames'
$S='D:\dq4-kit\dq4-port\pcport\build\state_bat_ok.bin'
# 每档：base=5E730582，cand=本交付 exe
powershell -NoProfile -File "$B\tools\run.ps1" -Tag v_base -State $S -Frames 8 -Every 1 -Backend ds -Res 4 -Scanout 4 -Cn -Exe "$B\pkg\dq4pc.exe"
powershell -NoProfile -File "$B\tools\run.ps1" -Tag v_cand -State $S -Frames 8 -Every 1 -Backend ds -Res 4 -Scanout 4 -Cn -Exe ".\dq4pc.exe"
python "$B\tools\transient.py" "$B\work\v_cand\shots" --stable 7 --thr 8
python "$B\tools\cmp_shots.py" "$B\work\v_base\shots" "$B\work\v_cand\shots" --label base-vs-cand
```

判据（1x/4x/8x 每档都必须满足）：
1. `frame_00000`（M3 首帧）与基座 **逐字节相同**（4x/8x 尺寸仍 1024×960 / 2048×1920）。
2. `frame_00001`、`frame_00002` 与 `frame_00007`（稳定帧）MAE < 8，进入动画量级
   （实测 1x 0.762 / 4x 1.094 / 8x 1.096；基座 45.28 / 46.19 / 46.20）。
3. `frame_00003` 及以后与基座 **逐字节相同**。
4. soft / GL base-vs-cand **全帧逐字节相同**。
5. `DQ4_DS_LEGACY_REPLAY=0` 时与基座 **全帧逐字节相同**。
6. DS-era 存档（任一 F5 生成的 state）base-vs-cand **全帧逐字节相同**。

### 4.2 回归门禁
- CN 5/5（prologue/church/menu/churchsave/battle）：退出码 0、`[end] frames`=10301/8321/8762/8100/10928、
  no-halt、unimpl=0、cnfont active、字形使用>0；churchsave `saves>=24`+新 `S02`+`0x800FF960=0xEB`；
  battle `0x800FF960=0x6C`；且 base-vs-cand 的 RAM dump sha / CN 统计 / end frames 完全一致。
- JP 标题（GL，`state_title_bootmenu.bin`，120 帧）：base-vs-cand 5 张截图逐字节相同、`[end]` 行相同。
- F5/F9 + 双卡（`--quickstate-test 3`，GL/DS1x/DS4x）：`FAILS=0`、无 FAIL、两卡 sha 不变
  （DS 退出码 0xC0000005 为 FINAL21-24 既有基线，base/cand 一致）。
- fps（DS 1x/4x/8x 真实窗口）：≥58.5 fps、F2 尺寸 256×240/1024×960/2048×1920、与基座差 ≤1.5。
- 42 个 legacy 存档扫描：唯一 DS 瞬态 `state_bat_ok` 修复；`state_9900` 的 f0/f1 差经 soft/GL 同帧对照确认是
  游戏自身演出（soft/GL 同样 MAE 9.3/20.0），非 DS 缺陷。

## 5. 自测结果（本线实测，2026-12-08；证据见 `docs\evidence\`）

| 项 | 基座 5E730582 | 候选 0336E506 | 结论 |
|---|---|---|---|
| DS1x f1/f2 vs 稳定帧 MAE | 45.28（残） | **0.762**（soft 0.761） | PASS |
| DS4x f1/f2 vs 稳定帧 MAE | 46.19 | **1.094** | PASS |
| DS8x f1/f2 vs 稳定帧 MAE | 46.20 | **1.096** | PASS |
| f0（M3 首帧）1x/4x/8x | — | 与基座逐字节相同；4x/8x 为 Nx | PASS |
| f3+ 1x/4x/8x | — | 与基座逐字节相同 | PASS |
| `DQ4_DS_LEGACY_REPLAY=0` | — | 与基座全帧逐字节相同 | PASS |
| soft / GL base-vs-cand | — | 全帧逐字节相同 | PASS |
| DS-era 存档 base-vs-cand | — | 全帧逐字节相同（路径未改） | PASS |
| 42 legacy 存档扫描 | 1 个 DS 瞬态（batok） | batok 修复；9900=游戏演出 | PASS |
| 窗口内 F9 读 legacy 槽 | 混合态，F9 后场景错（MAE 58.28） | legacy replay 路径，16 word，场景对（MAE 1.81） | PASS |
| CN 5/5（base vs cand） | 5/5 | 5/5，RAM/CN 统计/帧数全同 | PASS |
| JP 标题 GL（base vs cand） | — | 5/5 截图逐字节相同 | PASS |
| F5/F9+双卡（GL/DS1x/DS4x） | FAILS=0、卡不变 | FAILS=0、卡不变 | PASS |
| fps DS1x/4x/8x（base → cand） | 59.7/59.9/59.8 | 60.2/60.0/60.0；尺寸全对；差≤0.5 | PASS |

证据（`docs\evidence\`）：
- `ds1x_f1_base_vs_cand_vs_soft.png`：base f1（残缺，黑地面）/ cand f1（完整）/ soft f1 / base f3 / cand f3；
- `ds4x_f0_f1_base_vs_cand.png`：4x 下 base f0=cand f0（M3 Nx held 帧）/ base f1 残 / cand f1 完整 / cand f3；
- `ds8x_f1_base_vs_cand.png`：8x base f1（残）vs cand f1（完整）；
- `ds1x_base_f1_diff_vs_stable.png`（39,950 px diff）与 `ds1x_cand_f1_diff_vs_stable.png`（932 px，动画）；
- `ds1x_base_f1_broken.png` / `ds1x_cand_f1_complete.png`；
- `winF9_legacy_base_after_load.png`（场景错）/ `winF9_legacy_cand_after_load.png`（正确战斗画面）。

## 6. 构建（可复现）

```powershell
# 1) 基座源码 + patch（3 文件；也可直接用 src\ 下 3 个完整文件覆盖基座同名文件）
#    基座源码 = build\tmp\textfix-merge\merged\src
python tools\applypatch.py patch\p0_ds_frames_legacy_replay.patch 1 <复制后的基座源码根>
#    已验：应用后 gpu.cs/gpu_ds.cs/savestate.cs sha256 == src\ 下三文件
# 2) 与 textfix-merge\build_exe.ps1 相同 flags（.NET 8.0.428，自包含单文件，R2R）：
#    dotnet publish -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true
#      -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=false
#      -p:PublishReadyToRun=true
# 结果 exe：0336E506... / 166,008,934 B
```

说明：本线构建脚本 `build\tmp\p0-ds-frames\build.ps1`（csproj 见 `control\Dq4Pc.TextfixMerge.csproj`，与基座同名同内容），
与 `textfix-merge\build_exe.ps1` 参数一致。已做两项可复现性验证：
1. 用同一脚本/项目/**未修改的基座源码**重建 → 得到 `5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3`
   （与基座 exe 逐字节相同，166,008,934 B）；
2. 用同一脚本/项目重建 `deliver\src`（基座 + 3 文件）→ `0336E506...`（与 `deliver\dq4pc.exe` 逐字节相同）。
   因此 QA 用基座源码 + `deliver\src` 独立重编译应得到同一 exe。

## 7. 回退

1. **运行时开关**（不换文件）：`set DQ4_DS_LEGACY_REPLAY=0` → 修复关闭，行为=基座（逐字节已验证）。
2. **文件回退**：用基座 exe `5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3`
   （`build\tmp\textfix-merge\bin\final\dq4pc.exe`，或 `build\tmp\textfix-merge\bin\final\rollback\dq4pc_6F1330C0.exe`
   更早回退点）覆盖 `dq4pc.exe` 即可。本候选未改任何 DLL/数据文件。
3. 回退后建议冒烟：`tools\run.ps1 ... -Exe <基座exe>` 跑 `state_bat_ok` DS1x 应重新出现 f1/f2 残缺（预期行为）。

## 8. 风险 / 边界

1. 修复只在 **legacy 存档** 读档路径生效；DS-era 存档本来无此瞬态，未改其路径。
2. `ReplayPendingGp0ToDs` 对"存档瞬间正在上传/读回/折线中途"的极端存档保守跳过（清 FIFO + 告警），
   避免污染 native 解析器；实测 44 个 legacy 存档仅 `state_bat_ok`/`state_bat2` 有非空 FIFO，均 `cmdState=0`。
3. `savestate.cs` 清空 `dsState` 仅影响"legacy 文件覆盖 live blob"；DS-era 存档由反射恢复自身 blob（F5/F9 门禁已验）。
4. wide/16:9 未触碰；gpu_ds.dll、镜像、译文、字库、记忆卡、用户存档未改。
5. 性能：读档瞬间多 16 个 GP0 word 重放（<0.01 ms 级）；常规 fps 与基座无差异（≤0.5 fps）。

## 9. 复跑命令（本线目录）

```powershell
$B='D:\dq4-kit\dq4-port\pcport\build\tmp\p0-ds-frames'
powershell -NoProfile -File "$B\tools\scan_transients.ps1" -Tag scan -Frames 6 -Tiers 1x       # 44 legacy 存档扫描
powershell -NoProfile -File "$B\tools\matrix_ab.ps1" -Tag ab                                    # 5 状态×3 档 base/cand/off
powershell -NoProfile -File "$B\tools\gate_cn.ps1" -Tag cn                                      # CN 5/5 base vs cand
powershell -NoProfile -File "$B\tools\gate_jp.ps1" -Tag jp                                      # JP title GL
powershell -NoProfile -File "$B\tools\gate_qsave.ps1" -Tag qs                                   # F5/F9 + 双卡
powershell -NoProfile -File "$B\tools\gate_fps.ps1" -Tag fps                                    # DS 1x/4x/8x 窗口 fps
powershell -NoProfile -File "$B\tools\gate_win_f9_legacy.ps1" -Tag winf9                        # 窗口 F9 读 legacy 槽
```
