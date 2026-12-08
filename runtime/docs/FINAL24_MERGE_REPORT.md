# FINAL24 合并报告（P0+P1 基座 + P2 + P0-F5 + P4 + P3 + P5）

- 角色：`final24merge`（delegated by `lead`）
- 日期：2026-12-07 12:30–13:2x（Asia/Shanghai）
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\final24merge\`（本目录）。
  未改 live `pcport\src\`、`pcport\build\dq4pc.exe`、`D:\DQ4_PC_CN\`、镜像/存档、其它 agent 目录；
  所有 state / 记忆卡 / BIOS / 镜像 / 参考包均只读引用，测试卡全部为本目录私有副本。
- **交付**：`bin\final24\`（FINAL23 包骨架 + FINAL24 exe/DLL + spu + v160/uitranslate + 启动器 +
  README/docs + SHA256SUMS）、`src\`（59 文件）、`dll\`（合并 DLL 源，可重编）、`patch\`（输入补丁副本）、
  `tools\`（全部门禁/复跑脚本）、`work\`（逐 hunk 审计 + 全部证据）、`docs\`（合并/部署/验证文档）。

---

## 0. 结论（先看这里）

| 目标 | 结果 | 判定 |
|---|---|---|
| **合并** | 以**已验收 P0+P1 树**为基，P2 → P0F5 → P4 → P3 → P5 顺序逐 hunk 应用；**124/124 hunk 全上下文精确匹配，0 rejected / 0 ambiguous / 0 fuzz**；14 文件 +3882/−218 行 | ✅ |
| **冲突核对** | 4 个跨候选文件（`gpu_ds.cs` `gpu.cs` `win.cs` `program.cs` `settings.cs` 中的重叠组）全部按 hunk 精确合并；offset 全部可解释（+15/+25/+35/+55/+57/+151/+368 等）；交叉校验：42 个未改文件 == P0+P1、8 个单候选文件 == 该候选树、所有候选新增行在/删除行未复活、DLL 仅 `abi_v1.cpp` 变化且 P2/P4 改动全在 | ✅ |
| **构建** | SC/R2R exe **`085D4B5F…`（165,828,717 B）**，0 warning/0 error；DLL **`EC627534…`（2,267,648 B）**，98/98 编译单元 + 链接成功（0 error；8 条 DuckStation 参考源既有 `-Winvalid-offsetof` 警告，基线同款）；spu `EF7DBC31…`（FINAL23 原样） | ✅ |
| **CN 5/5** | **7 档全 PASS 5/5**：1x / 1x_soft / 4x / 8x / wide4x / wide6x / 1x+DQ4_DS_BIT26=0；结束帧 10301/8321/8762/8100/10928 逐值 = FINAL23；halt=0、unimpl=0、cnfont active=1 | ✅ |
| **1x 像素** | `1x_soft` **97/97**；`DQ4_DS_BIT26=0` **97/97**；默认 1x 93/97、4x 92/97、8x 92/97 —— 差异**全部**在 churchsave 的已知 P0 bit26 1 帧光标相位（4–5 帧），按任务书判为可接受 | ✅ |
| **JP title** | 5/5 截图逐字节相同；`[end] frames=4321 cycles=2439118402` 全同 | ✅ |
| **转场** | slot0 DS **98 f/1.63 s**、GL **100 f/1.67 s**；新鲜遇敌 DS **122 f/2.03 s**、GL **126 f/2.10 s**（目标 1.6–2.1 s）；legacy 240 f/4.00 s、b26off 104 条碎片 CD 均可回退；CAP 源码/日志 0 命中 | ✅ |
| **战斗胜利字形** | soft/GL/DS1x/DS4x 四后端 **325/325 帧逐字节 == P1 已验收修复参考**（合计 1300/1300）；关键帧 sha == fix 图、≠ bug 图 | ✅ |
| **战斗宽屏 / 自动 4:3** | wide4x battle 帧 **1704×960**（12 帧）+ 自动 4:3 1024×960（12 帧）；wide6x **2556×1440**（12）+ 1536×1440（12）；非战斗场景与 FINAL23 宽屏参考 100% 逐字节一致 | ✅ |
| **F5 转场保护** | 战斗转场注入：**84 拒绝 + 16 落盘**（exit 0）；地图转场：**48 拒绝 + 26 落盘**（exit 0）；判定原因含 `cd_busy/display_off/cd_cooldown/transition_quiet` | ✅ |
| **坏档回退** | 截断 200 B 档：拒绝读取 → 自动回退 `.prev` → 存活探针通过（exit 0） | ✅ |
| **F5/F9 双卡 / nameflow** | GL/DS `--quickstate-test 3` **FAILS=0**、双卡分别恢复、卡文件 hash 不变（DS 退出 AV 为基线既有）；nameflow **6/6 PASS** | ✅ |
| **P4 wide 零拷贝** | 逐像素对拍 **578 帧 / 945,515,520 px / mismatch 0**；F2 尺寸 1704×960 / 2556×1440 全对 | ✅ |
| **P4 自适应** | 模拟低端：down 4x→2x→1x、窗口恒定 1704×960；恢复 up 1x→2x→4x；59.9 fps / p95 17.54 / drops 0 | ✅ |
| **P3 音频** | WASAPI shared / waveOut / exclusive 均 exit 0、周期采样 underrun=0、deviceIdle≤16 ms；切设备/丢失重开（switches/losses=1 reopens=1）；**60 s soak 稳态 underrun=0**、59.9 fps/drops 0；`--audio-devices` 正常 | ✅ |
| **性能 4x/8x/wide** | 1x/4x/8x/wide4x/wide6x **59.8–60.1 fps**（10–13 s 窗口短测），drops 3–12（同机有其它负载） | ✅ |
| **P5 设置面板** | `--panel-selftest` **PASS=140 FAIL=0**；INI 键（spu/output/buffers/bt_capfix/zerocopy）读写出现在 `--settings-info` | ✅ |
| **包级修复** | 根级 `uitranslate.bin`（`7E22C1CB…` 376 B）已加入；29 个 `.cmd` 全部 CRLF；补齐 D 缺的 5 个启动器（包骨架含 FINAL23 全量）+ 4 个新启动器；data 与 FINAL23 逐字节相同；SHA256SUMS 全量校验 | ✅ |

**总判定：FINAL24 合并完成、门禁全绿（21 项检查 0 FAIL），可作为 D 的部署候选。**
唯一非逐字节项为 P0 已披露且可一键回退的 DS bit26 光标相位；未发现静默丢失任何候选功能。

---

## 1. 合并（逐 hunk）

### 1.1 方法

工具 `tools\merge_hunks.py`（幂等）：每次从 **P0+P1 树**重建 `src\`/`dll\`，再依次应用：
P2（`p2wide_host_src_vs_final23.diff` + `p2wide_gpu_ds_native_vs_final22.diff`）→
P0F5（`p0-f5guard_vs_final23_src.patch`）→
P4（`p4_src_vs_final23.patch` + `p4_dll_vs_final23.patch`）→
P3（`p3_audio_vs_final23.patch`）→
P5（`p5_src_vs_final23.patch`）。
Applier 要求整段上下文逐字节匹配、允许 header 偏移，记录每 hunk 的 offset/ctx/+/−。
**结果：124 hunk 全 OK**（逐条见 `work\merge_hunks.md`，统计见 `work\merge_stats.md`）。

### 1.2 分文件统计

| 文件 | hunk | + | − | 来源 |
|---|---:|---:|---:|---|
| `src/gpu_ds.cs` | 6 | 66 | 3 | P2 WideStateBits / P0F5 HangWatch / P4 ShouldUseZeroCopy+SetRuntimeScanoutScale |
| `src/gpu.cs` | 1 | 3 | 0 | P0F5 `DisplayDisabled` 只读属性 |
| `src/win.cs` | 27 | 504 | 42 | P0F5 F5 guard/hangwatch + P4 零拷贝/自适应/F2 加固 |
| `src/program.cs` | 5 | 26 | 1 | P0F5 SaveGuard.OnFrame + P3 `--audio-devices` + P5 `--spu-native`/ApplyLaunchEnv |
| `src/settings.cs` | 30 | 476 | 124 | P0F5 QuickState 保存/读取硬化 + P5 面板/INI/ApplyLaunchEnv + FINAL24 交叉映射 |
| `src/audio.cs` | 21 | 122 | 15 | P3 |
| `src/audio_wasapi.cs` | 1 | 1754 | 0 | P3 新文件 |
| `src/wfpatch.cs` | 2 | 19 | 7 | P2 |
| `src/cdrom.cs` | 1 | 54 | 0 | P0F5 |
| `src/gpu_hw.cs` | 2 | 3 | 1 | P0F5 |
| `src/savestate.cs` | 3 | 8 | 0 | P0F5 |
| `src/saveguard.cs` | 1 | 255 | 0 | P0F5 新文件 |
| `src/hangwatch.cs` | 1 | 137 | 0 | P0F5 新文件 |
| `dll/src/abi/abi_v1.cpp` | 23 | 455 | 25 | P2 战斗宽屏 + P4 CPU 回退逻辑尺寸 |

合并树 = P0+P1 的 56 文件 + 3 个新文件 = **59 文件**；DLL 树 66 文件仅 `abi_v1.cpp` 变化。

### 1.3 语义交叉点（详见 `docs\FINAL24_MERGE_NOTES.md` §2）

- P5“转场修复”开关 → P0 已把 CAP 覆盖退役，FINAL24 在“关”位置额外写 `DQ4_DS_BIT26=0`
  （旧 bit26 语义 = 旧转场行为），保留开关语义；默认“开”不写 env。
- P5 零拷贝开关 → 与 P4 wide 默认零拷贝兼容（关 = `DQ4_ZEROCOPY=0`，wide 也回 CPU）。
- P5 音频三项 → 与 P3 后端兼容（P3 优先读 `DQ4_AUDIO_OUTPUT`/`DQ4_AUDIO_BUFFERS`）。
- P2 战斗宽屏 + P4 wide 零拷贝同时保留，对拍 0 mismatch。
- P0F5 `DisplayDisabled` 判定不依赖 P0 的 GPU 执行模型。

---

## 2. 构建

- C#：`build_cs.ps1 -SelfContained -R2R -ProjName Dq4Pc.Final24.csproj`（便携 dotnet 8.0.428，
  `NUGET_PACKAGES`/`DOTNET_CLI_HOME`/`TEMP` 全在本目录）→ `bin\sc\dq4pc_final24.exe`，
  **`085D4B5F059720065AEDB0B9D9F54DCA75F15F9940ECAA30E8B9490720D22FF3`，165,828,717 B**；
  构建日志 `logs\publish_sc.log`（0 warning / 0 error）。
- DLL：合并后的 `dll\` 树用 `dll\build.ps1`（便携 clang/CMake/Ninja，Release，98 编译单元）→
  `dll\bin\gpu_ds.dll`，**`EC62753439237D2B82E121D0AD7CE781E033B7726BA943D85816B6AB5D75F4B3`，2,267,648 B**；
  日志 `dll\logs\build.log`。
- 包内交付上述两个产物（全部由本合并目录源码构建，无外部二进制）。

## 3. 打包（`bin\final24\`）

- 骨架 = FINAL23 官方包（58 文件）→ 替换 exe/DLL + 显式复制 spu/v160 侧车 → 加根级 `uitranslate.bin` →
  加 docs（FINAL24 合并/验证/部署文档，FINAL23 原有 docs 保留）→ README.txt（FINAL24 头 + FINAL23 原文）→
  29 个 `.cmd` 统一 CRLF → 生成 SHA256SUMS。
- 新增启动器：`play_cn_lowend.cmd`（低端自适应）、`play_cn_widebattle_1x.cmd`、
  `play_cn_widebattle_4x.cmd`、`play_cn_43control.cmd`。
- 包自检（`tools\pkg_smoke.ps1`，结果 `work\pkg_smoke_summary.json`）：payload 指纹、data 逐字节 == FINAL23、
  根级 uitranslate、CRLF、启动器 dry-run、包根 headless 运行、SHA256SUMS 全量校验 —— **0 fail**。

## 4. 门禁明细（全部证据在 `work\`/`logs\`/`runs\`/`work\cn\`/`work\win24\`）

见 `docs\FINAL24_VERIFICATION.md`（完整表格）与 `work\RESULTS_SUMMARY.md`（自动汇总）。
要点：
- CN 7 档 × 5 场景 = 35 场景全 PASS；像素 97×7 帧级比对。
- JP/战斗字形/转场/F5/F9/双卡/nameflow 全 PASS（数值见 §0）。
- 真窗口：F2 五档尺寸、60 fps、零拷贝对拍、自适应降级/恢复、音频三后端+切换/丢失+60 s soak、F5 转场压力。

## 5. 已知差异 / 风险（如实披露）

1. DS 1x/4x/8x churchsave 4–5 帧光标相位差（P0 bit26 预期语义；`DQ4_DS_BIT26=0` 完全回退为 97/97）。
2. P5“转场修复=关”映射为旧 bit26 语义（P0 根因修复取代旧 CAP；见合并说明 §2）。
3. 音频合成 WAV 相对 FINAL23 有确定性差异（P0 执行模型的采样对齐；P0+P1 基座 == FINAL24；
   `DQ4_GPU_LEGACY=1` 逐字节回 FINAL23）。
4. DS `--quickstate-test` 退出 AV 为 FINAL21-23 基线既有（检查本身 FAILS=0）。
5. 性能为 10–13 s 短测（同机有其它 agent 负载；fps 59.8–60.1，drops 3–12）；未做 60 s 性能长稳。
6. 未覆盖：FMV hires 8x、PGXP+wide 组合、真实 USB/蓝牙热插拔（仅仿真）、全流程通关长测。
7. 未在 live `D:\DQ4_PC_CN\` 替换实测（纪律：不改 D/live）；真机确认由 lead/用户执行。

## 6. 部署 / 回退（摘要；完整见 `docs\FINAL24_DEPLOY_ROLLBACK.md`）

- 部署：备份 D 的 `dq4pc.exe`+`gpu_ds.dll`（当前 P0+P1 `D5DBDB45…`/`505DC66D…`）→ 用
  `bin\final24\dq4pc.exe`（`085D4B5F…`）与 `bin\final24\gpu_ds.dll`（`EC627534…`）**成对**覆盖 →
  补根级 `uitranslate.bin`；save/data/textures/spu 不动。
- 回退：恢复备份两文件；或运行时 `DQ4_DS_BIT26=0` / `DQ4_GPU_LEGACY=1` / `DQ4_ZEROCOPY=0` /
  `DQ4_ADAPTIVE=0` / `DQ4_AUDIO_BACKEND=waveout` / `DQ4_F5GUARD=0` / `DQ4_GLYPH_REPLAY=0`。

## 7. 复跑命令

```powershell
$W='D:\dq4-kit\dq4-port\pcport\build\tmp\final24merge'
# 合并（从 P0+P1 树重建 + 124 hunk 精确应用 + 交叉校验）
python "$W\tools\merge_hunks.py"
# 构建
powershell -File "$W\build_cs.ps1" -SelfContained -R2R -ProjName Dq4Pc.Final24.csproj -ExeName dq4pc_final24.exe
powershell -File "$W\dll\build.ps1"
# 打包 + 自检
powershell -File "$W\tools\pack_final24.ps1"
powershell -File "$W\tools\pkg_smoke.ps1"
# CN 七档 + 像素
powershell -File "$W\tools\run_cn_all2.ps1"
powershell -File "$W\tools\gate_1x_pixel.ps1"
# headless（JP/战斗字形/转场/F5F9/nameflow）
powershell -File "$W\tools\run_headless_gates.ps1"
powershell -File "$W\tools\gate_trans.ps1"      # 需 bundled python（转场度量 numpy/PIL）
python "$W\tools\nameflow.py"
# 真窗口（F2/性能/零拷贝、自适应/音频、F5 guard）
powershell -File "$W\tools\gate_win_f2perf.ps1"
powershell -File "$W\tools\gate_win_adaptive_audio.ps1"
powershell -File "$W\tools\gate_f5guard.ps1"
# 汇总
python "$W\tools\collect_results.py"
```

## 8. 交付物清单

```
build\tmp\final24merge\
├─ REPORT.md                        # 本报告
├─ bin\final24\                     # ★ FINAL24 包（68 文件：exe 085D4B5F / dll EC627534 / spu EF7DBC31 /
│                                   #   根级 uitranslate.bin / data(v160 cnfnt) / 29 个 CRLF 启动器 /
│                                   #   README + docs + SHA256SUMS）
├─ bin\sc\dq4pc_final24.exe         # SC/R2R 构建原件（= 包内 dq4pc.exe）
├─ dll\                             # 合并 DLL 源树 + 独立构建产物（bin\gpu_ds.dll）
├─ src\                             # 合并 C# 源（59 文件）
├─ patch\                           # 7 个输入补丁副本（P2/P0F5/P4/P3/P5 + DLL）
├─ tools\                           # merge_hunks / 构建 / 打包 / 全部门禁 / 度量 / 汇总
├─ work\                            # merge_hunks.md/json、merge_stats.md、merge_verify.txt、
│                                   # RESULTS_SUMMARY.md、pkg_smoke_summary.json、cn/pixel/jp/
│                                   # battlemsg/trans/qsave/audio/win24/f5guard 证据
├─ logs\ runs\ states\              # 各门禁控制台日志、headless run、只读 state 副本
└─ docs\                            # FINAL24_MERGE_NOTES / FINAL24_VERIFICATION /
                                    # FINAL24_DEPLOY_ROLLBACK / FINAL24_README_HEAD
```
