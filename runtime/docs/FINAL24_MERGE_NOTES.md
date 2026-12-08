# FINAL24 合并说明（P0+P1 基座 + P2 + P0-F5 + P4 + P3 + P5）

- 生成：2026-12-07 12:30–（Asia/Shanghai），agent `final24merge`（delegated by lead）
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\final24merge\`
  （未改 live `pcport\src\`、`pcport\build\dq4pc.exe`、`D:\DQ4_PC_CN\`、镜像/存档、其它 agent 目录；
  所有 state / 记忆卡 / BIOS / 镜像 / 参考包均只读引用，测试卡全部是本目录私有副本。）
- 基座：**P0+P1 合并候选**（`p0p1-merge`，FINAL23 + P0 bit26 + P1 glyph replay + CAP 删除），
  exe `D5DBDB45…` / DLL `505DC66D…`；C# 源 `build\tmp\p0p1-merge\src`（56 文件），
  DLL 源 `build\tmp\p0p1-merge\dll`（final22merge + `abi_v1.cpp` P0 补丁）。
- 纳入的候选（均为 FINAL23 基座的独立补丁）：

| 候选 | 交付 | 相对 FINAL23 的改动文件 |
|---|---|---|
| P2 wide | `p2-wide\deliver` exe `616DEA39…` / DLL `16841012…` | C# `gpu_ds.cs`、`wfpatch.cs`；DLL `src\abi\abi_v1.cpp`（战斗/世界地图 426 宽页对重映射 + 真 16:9 FOV 状态位） |
| P0 F5 guard | `p0-f5guard\deliver` exe `EB7DB6E2…` | C# `saveguard.cs`(新)、`hangwatch.cs`(新)、`settings.cs`、`win.cs`、`savestate.cs`、`cdrom.cs`、`gpu.cs`、`gpu_ds.cs`、`gpu_hw.cs`、`program.cs` |
| P4 perf | `p4-perf\bin\p4full` exe `24DFDCA9…` / DLL `E3DD77AD…` | C# `gpu_ds.cs`、`win.cs`；DLL `src\abi\abi_v1.cpp`（wide 默认零拷贝 + 低端自适应 + F2 加固 + present CPU 回退逻辑尺寸） |
| P3 audio | `p3-audio\deliver` exe `88A0CC1F…` | C# `audio.cs`、`audio_wasapi.cs`(新)、`program.cs`（WASAPI shared/exclusive、设备热切换、sinc 重采样、waveOut 增强） |
| P5 engineering | `p5-engineering\deliver` exe `6FD1D7CA…` | C# `settings.cs`、`program.cs`（设置面板 5 项 + INI 持久化 + ApplyLaunchEnv + `--spu-native` + 面板 140 项自测） |

- 合成产物：`bin\sc\dq4pc_final24.exe`（= 包内 `dq4pc.exe`）、`dll\bin\gpu_ds.dll`、
  `bin\final24\`（FINAL23 包骨架 + FINAL24 exe/DLL + 新启动器 + 根级 `uitranslate.bin` + docs + SHA256SUMS）。
- 输入补丁副本与逐 hunk 审计：`patch\`、`work\merge_hunks.md`、`work\merge_hunks.json`。

---

## 1. 合并方法

1. `tools\merge_hunks.py` 每次从**已验收的 P0+P1 树**重建 `src\` / `dll\`，再按
   P2 → P0F5 → P4 → P3 → P5 顺序应用各候选的 unified diff（补丁均为相对 FINAL23 / FINAL22 DLL 生成）。
   Applier 要求**整段上下文逐字节匹配**，允许 header 偏移，记录每个 hunk 的 offset / ctx / +/−；
   同一脚本幂等，可随时重跑复现。
2. **124 个 hunk 全部 OK（0 rejected / 0 ambiguous）**：
   - P2：C# 2 文件 2 hunk + DLL 1 文件（含新布局代码）；
   - P0F5：10 文件 31 hunk（含 2 个新文件）；
   - P4：2 文件 16 hunk + DLL 1 hunk；
   - P3：3 文件 22 hunk（含新文件 `audio_wasapi.cs` 1755 行）；
   - P5：2 文件 26 hunk（`settings.cs` 含两张 base64 面板字形表）。
   （逐条见 `work\merge_hunks.md`，分文件统计见 `work\merge_stats.md`。）
3. 交叉校验（`work\merge_verify.txt`）：
   - 42 个未被任何候选改动的文件 == P0+P1 树逐字节；
   - 8 个“只有单一候选改动、且 P0+P1 未改”的文件 == 该候选树逐字节；
   - 每个候选**新增的每一行**都出现在合并结果中，**删除的每一行**都没有被复活；
   - DLL 66 文件中只有 `src/abi/abi_v1.cpp` 与 FINAL22 基座不同，P2/P4 新增行全部在、删除行未复活；
   - 合并树 = P0+P1 的 56 文件 + `saveguard.cs`/`hangwatch.cs`/`audio_wasapi.cs` = **59 文件**。
4. 冲突面（4 个文件被多个候选触碰，全部按 hunk 精确合并、无内容冲突）：
   `gpu_ds.cs`（P0 删 CAP + P2 WideStateBits + P0F5 HangWatch + P4 ShouldUseZeroCopy/SetRuntimeScanoutScale）、
   `gpu.cs`（P0/P1 + P0F5 DisplayDisabled）、
   `win.cs`（P0F5 F5 guard/hangwatch + P4 zero-copy/自适应/F2）、
   `program.cs`（P0F5 SaveGuard.OnFrame + P3 `--audio-devices` + P5 `--spu-native`/ApplyLaunchEnv）、
   `settings.cs`（P0F5 QuickState 保存/读取硬化 + P5 面板/INI/ApplyLaunchEnv）。
5. 逐文件“新增行都在、删除行未复活”由脚本断言（见 `work\merge_verify.txt`）；
   语义交叉点逐项人工核对，见 §2。

## 2. 语义交叉点与合并决策（不静默丢功能）

| 交叉点 | 处理 |
|---|---|
| **P0 删除了 `DQ4_DS_TIMING_CAP=200000` 覆盖（CAP 补丁退役），P5 面板仍暴露“转场修复”开关** | 保留 P5 开关；`Settings.ApplyLaunchEnv()` 在“关闭”位置同时写 `DQ4_BT_DS_CAPFIX=0`（兼容旧脚本）**和 `DQ4_DS_BIT26=0`**（P0 之后真正控制旧转场行为的开关：旧“整条 GPU 流水线空闲”bit26 语义 = 慢速碎片化转场，等价于旧 capfix 关闭时的行为）。默认“开”不写任何 env，即 P0 新语义。改动 11 行，附注释；`--panel-selftest` 仍 140/0。 |
| **P5 `零拷贝` 开关 vs P4 wide 默认零拷贝** | 兼容：P5“开”（默认）= 不写 env = P4 默认（wide4x/6x 与 8x 默认 GPU 直呈，非 wide 4x/6x 仍 BGRA worker）；“关”= `DQ4_ZEROCOPY=0` → P4 `ShouldUseZeroCopy()` 先判 env 返回 false，wide 也回 CPU 路径。 |
| **P5 音频输出/缓冲/SPU 三项 vs P3 新音频后端** | 兼容：P5 只写 `DQ4_AUDIO_OUTPUT=legacy` / `DQ4_AUDIO_BUFFERS` / `SpuDsAbi.ForcedCompat`，P3 的 `audio.cs` 仍优先读这些 env（`legacy` 完全回 FINAL23 waveOut 提交路径）；P3 新增的 `DQ4_AUDIO_BACKEND`（auto→WASAPI shared→waveOut）不受 P5 影响。 |
| **P3 `--audio-devices` + P5 `--spu-native` + P0F5 headless SaveGuard.OnFrame 同处 `program.cs`** | 三处改动分布在 L142/L276/L790/L995/L1666，互不重叠；编译与 5 档 CN 门禁验证无回归。 |
| **P0F5 F5 判定用到 `Gpu.DisplayDisabled`（P0F5 新增只读属性）+ P0 bit26 新语义** | 保留 P0F5 属性；判定只看 GP1(03h).0，不依赖 GPU 执行模型，P0 的 bit26 改动不影响 F5 判定信号。 |
| **P2 战斗宽屏 + P4 wide 零拷贝** | 同时保留：wide 4x/6x 默认零拷贝由 P4 决定，画面对拍（`DQ4_DS_PRESENT_PROBE`）在战斗宽屏帧与 4:3 帧混合运行下 mismatch=0（见验证报告）。 |
| **P0F5 `settings.cs` QuickState 段 vs P5 面板/INI 段** | 两段相隔数百行，逐 hunk 应用；`--quickstate-test` / F5/F9 / 双卡门禁复核（见验证报告）。 |
| **包级：根级 `uitranslate.bin`、启动器 CRLF、缺失的 5 个启动器** | 包内补 `uitranslate.bin`（376 B，`7E22C1CB…`，与 `data\cntext\uitranslate.bin` 及 D 根同哈希）；全部 29 个 `.cmd` 规范化为 CRLF；包骨架取 FINAL23 官方包（含 D 缺失的 `play_cn_fmv/framework/soft/wide4x/wide6x.cmd`），另加 FINAL24 启动器 `play_cn_lowend/widebattle_1x/widebattle_4x/43control.cmd`。 |

## 3. 回退开关（运行时，不改文件）

- P0/P1：`DQ4_GLYPH_REPLAY=0`、`DQ4_GPU_LEGACY=1`、`DQ4_DS_BIT26=0`（旧 bit26）。
- P2：不传 `--gpu-ds-wide expand` 即完全 4:3；`DQ4_WF_FOV=0` 关真 16:9 GTE 投影（1:1 像素宽屏）。
- P0F5：`DQ4_F5GUARD=0`（旧判定）、`DQ4_HANGWATCH=1/2`（诊断）。
- P4：`DQ4_ZEROCOPY=0`（wide 回 CPU worker）、`DQ4_ADAPTIVE=0`（关自适应）。
- P3：`DQ4_AUDIO_BACKEND=waveout|wasapi|wasapi-exclusive`、`DQ4_AUDIO_OUTPUT=legacy`。
- P5：面板各项均写 INI（重启生效）；INI 键 `bt_capfix=0` 现在等价于 `DQ4_DS_BIT26=0`（见 §2）。

完整部署/回退步骤见 `FINAL24_DEPLOY_ROLLBACK.md`。
