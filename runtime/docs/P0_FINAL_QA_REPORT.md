# P0 统一合并 · 独立终验报告（p0-qa-merge）

- 执行：subagent `p0-qa-merge`（delegated by `lead`），2026-12-07 23:47 起（Asia/Shanghai），终验完成 2026-12-08 01:23:37
- 工作目录 / **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\p0-qa-merge\`
  （全程未写 live `D:\DQ4_PC_CN`、未写 `pcport\src`、未改镜像/BIOS/记忆卡/存档、未写其它 agent 目录；
  测试包/state/card/INI/截图均为本目录私有副本）
- 基座：textfix-merge 最终包（= 部署前 live），`dq4pc.exe` sha256 `5e7305820ac7dcadac13cf20268a9321236c6e34eaffc54fdfc9bbc4245c2be3`（166,008,934 B），源码 `build\tmp\textfix-merge\merged\src`
- 文档口径：`docs\P0_FINAL_QA_REPORT.md`（同本文件）；机器可读汇总：`work\verification_summary.json`

## 0. 总判定：**PASS**

| # | 门禁 | 结果 | 检查数 | 备注/证据 |
|---|---|---|---|---|
| 1 | 静态审计（包/合并溯源/数据不变/live 未动） | **PASS** | 10/10 | `static` |
| 2 | P0 文档一致性（F10/热键/面板/INI/版本哈希） | **PASS** | 17/17 | `docs` |
| 3 | 文本四项回归（速度窗/战绩/游字/JP title） | **PASS** | 26/26 | `text4` |
| 4 | CN 5 场景 × 四档（1x/4x/8x/1x_soft） | **PASS** | 27/27 | `cn` |
| 5 | nameflow20 / name8 25 / 回标题 62 | **PASS** | - | `names` |
| 6 | F5/F9 真窗口 + 双卡 + 音频 state-load | **PASS** | 6/6 | `f5f9` |
| 7 | 继承 M2/M3/M4（synth/switch/loss/buffer、f0 Nx/dither、fast A/B） | **PASS** | 24/24 | `m234` |
| 8 | P0-2 GL 4x 窗口 AV 修复 | **PASS** | 15/15 | `gl4x` |
| 9 | P0-3 语言 INI 持久化 | **PASS** | 11/11 | `lang` |
| 10 | P0-5 组合键改键 | **PASS** | 17/17 | `keybind` |
| 11 | P0-4 退出自动存档（转场等待/原子落盘/超时提示） | **PASS** | 17/17 | `autosave` |
| 12 | P0-7 exclusive 音频停转自愈 | **PASS** | 24/24 | `audioexcl` |
| 13 | P0-1 DS 读档帧完整 | **PASS** | 6/6 | `dsframes` |
| 14 | 1x/4x/8x/GL1x 窗口 fps 与帧尺寸 | **PASS** | 15/15 | `fps` |
| 15 | 回退（候选包 → 基线运行时） | **PASS** | 6/6 | `rollback` |
| 16 | wide 未动 / 写入纪律 / live 未改 | **PASS** | 8/8 | `discipline` |

- 门禁检查合计：229 项，失败 0 项。
- 合并：6 条源码线（p0-ds-frames/gl4x-av/audio-exclusive/lang-persist/autosave/keybind）
  + p0-docs 文档包；12 个源文件 / 164/164 hunks 应用 / 冲突 0 / verify-missing 0。
- 交付溯源：每条线的 `deliver\src` 对基座独立重编译，与各线交付 exe **逐字节一致**（是）。

## 1. 统一候选包

| 文件 | sha256 | 大小 |
|---|---|---|
| `dq4pc.exe`（统一重编译） | `ae61ea4b5c4f2b7921047d0bd771cb5d3da8ab5c0416ab7b2f9e506f498da5b7` | 166094950 B |

统一 exe = 基座源码 + 各 P0 线源改动，经逐 hunk 精确 3-way 合并后由 .NET 8.0.428 重编译
（`dotnet publish -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true `
`-p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=false -p:PublishReadyToRun=true`）。
基座源码用同一工具链重建 == 5E730582（逐字节），说明构建可复现。

## 2. P0 七条线验收矩阵

| 线 | 任务 | 终验 | 检查 | 说明 |
|---|---|---|---|---|
| `p0-ds-frames` | DS 读档帧完整 | **PASS** | 6/6 | DS1x/4x/8x legacy 读档瞬态帧 |
| `p0-gl4x-av` | GL 4x 窗口 0xC0000005 修复 | **PASS** | 15/15 | 窗口 GL4x exit0/1024x960/F2/60fps；基座复现 AV |
| `p0-lang-persist` | 语言 INI 持久化 | **PASS** | 11/11 | 启动优先级 INI>--cn；F8 持久化；--lang 一次性 |
| `p0-autosave` | 退出自动存档（转场等待/原子落盘/提示） | **PASS** | 17/17 | 稳定/转场/超时/legacy/默认关/prev 轮换/F5 guard 不变 |
| `p0-keybind` | 组合键改键 | **PASS** | 17/17 | keybind-selftest 72/72；INI 组合键；真窗口组合键触发 |
| `p0-audio-exclusive` | WASAPI exclusive 停转自愈 | **PASS** | 24/24 | SIM 停转→watchdog 重开→降级 shared；strict/关闭开关 |
| `p0-docs` | 文档修正（F10 默认开/哈希/回退/已知问题） | **PASS** | 17/17 | 文档与运行时事实一致 |

## 3. 合并与溯源明细

| 文件 | 修改线 |
|---|---|
| `audio.cs` | p0-audio-exclusive |
| `audio_wasapi.cs` | p0-audio-exclusive |
| `gpu.cs` | p0-gl4x-av, p0-ds-frames |
| `gpu_ds.cs` | p0-ds-frames |
| `gpu_hw.cs` | p0-gl4x-av |
| `langtoggle.cs` | p0-lang-persist |
| `program.cs` | p0-lang-persist, p0-keybind |
| `saveguard.cs` | p0-autosave |
| `savestate.cs` | p0-ds-frames |
| `settings.cs` | p0-lang-persist, p0-autosave, p0-keybind |
| `win.cs` | p0-gl4x-av, p0-autosave, p0-keybind |
| `ws.cs` | p0-gl4x-av |

| 线 | 交付 exe sha256 | 独立重编译 sha256 | 一致 |
|---|---|---|---|
| `p0-gl4x-av` | `1C67DDFA1D92272F` | `1C67DDFA1D92272F` | ✔ |
| `p0-lang-persist` | `68897236811FD597` | `68897236811FD597` | ✔ |
| `p0-autosave` | `D005AE7755A94D14` | `D005AE7755A94D14` | ✔ |
| `p0-keybind` | `2454826F9F31879F` | `2454826F9F31879F` | ✔ |
| `p0-audio-exclusive` | `1C7627B8704DB389` | `1C7627B8704DB389` | ✔ |
| `p0-ds-frames` | `0336E5062E04A432` | `0336E5062E04A432` | ✔ |

## 4. 证据索引（本目录）

- `logs/stage_*.log` — 各门禁完整控制台输出
- `work/*_summary.json` — 各门禁机器可读结果
- `work/merge/merge_report.json` — 3-way 合并逐线/hunk 明细
- `work/line_rebuild.json` — 各线交付 exe 独立重编译一致性
- `work/cand_manifest.json` — 候选包文件哈希
- `bin/final/docs/SHA256SUMS.txt` — 最终交付包逐文件校验
- `bin/final/docs/P0_FINAL_QA_REPORT.md` — 本报告（随包发布）
- `bin/final/evidence/` — 关键截图（CN 4x/8x、GL4x 窗口、速度窗、战绩、JP title）

## 5. 限制与说明

- 帧率/性能类门禁在共享开发机上进行，采用"最佳一轮 + 静默窗口"策略；数值见对应 summary JSON。
- 未做实机人工试玩；用户可自行按 `README.txt` 启动并复核。
- wide/16:9 按用户指令未开启/未修改（见 discipline 门禁）。
- 包内 `patch\src\` 含 18 个完整源文件：12 个是 P0 线的逻辑改动，另 6 个（discimg/font1atlas/
  p3pipe/perfdbg/spu/spu_native）仅因统一树的 UTF-8/行尾规范化而字节不同、语义未变；
  由 `patch\PATCH_MANIFEST.json` + `patch\merged_vs_base.patch` 可逐文件复核。

