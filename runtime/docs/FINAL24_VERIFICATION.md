# FINAL24 验证报告（实测）

- 日期：2026-12-07 · agent `final24merge`
- 被测成品：`bin\final24\`（exe `085D4B5F…`，165,828,717 B；DLL `EC627534…`，2,267,648 B；
  spu `EF7DBC31…`；根级 `uitranslate.bin` `7E22C1CB…`）
- 环境：Windows 11 build 26300 / Core Ultra 7 155H / Arc iGPU / 唯一活动音频端点
  “扬声器 (Senary Audio)”（WASAPI 48k/2ch/32bit float，exclusive 支持 44.1k）。
  测试期间同机有其它 agent 负载；帧/像素类门禁为帧确定性，性能为真窗口短测（绝对值仅参考）。
- 原始证据：`work\`（JSON/日志/截图）、`runs\`、`work\cn\`、`work\win24\`；
  自动汇总：`work\RESULTS_SUMMARY.md`；复跑脚本：`tools\run_cn_all2.ps1`、
  `tools\run_headless_gates.ps1`、`tools\run_fixed_gates.ps1`、`tools\pkg_smoke.ps1`。

## 0. 结论

**FINAL24 合并成功、门禁全绿：下列 21 项检查全部 PASS（0 FAIL）。**
唯一“非逐字节”项是 P0 已披露的 DS bit26 1 帧光标相位差（仅 `churchsave` 场景，4–5 帧；
`DQ4_DS_BIT26=0` 时 97/97），按要求判为可接受。未发现静默丢功能。

| # | 门禁 | 结果 |
|---|---|---|
| 1 | 合并审计 | 124/124 hunk 全上下文精确匹配，0 rejected/0 ambiguous；14 文件 +3882/−218 行；交叉校验 8/8 PASS |
| 2 | C# 构建 | SC/R2R exe `085D4B5F…` 165,828,717 B，0 warning/0 error |
| 3 | DLL 构建 | `EC627534…` 2,267,648 B，98/98 编译单元 + 链接成功 |
| 4 | CN 5/5（1x） | PASS 5/5，结束帧 10301/8321/8762/8100/10928 |
| 5 | CN 5/5（1x_soft） | PASS 5/5，同结束帧 |
| 6 | CN 5/5（4x） | PASS 5/5，同结束帧 |
| 7 | CN 5/5（8x） | PASS 5/5，同结束帧 |
| 8 | CN 5/5（wide4x） | PASS 5/5，同结束帧 |
| 9 | CN 5/5（wide6x） | PASS 5/5，同结束帧 |
| 10 | CN 5/5（1x + DQ4_DS_BIT26=0 回退档） | PASS 5/5，同结束帧 |
| 11 | 1x 像素（97 帧） | 93/97（4 帧均在 churchsave，已知 bit26 光标相位）；`1x_soft` 97/97；b26off **97/97** |
| 12 | 4x / 8x 像素 | 92/97（5 帧均在 churchsave，同已知相位） |
| 13 | wide4x/wide6x 像素 | 非战斗场景 prologue/church/menu 100% 逐字节一致；battle 按 P2 设计为 1704x960（12 帧）/2556x1440（12 帧）+ 自动 4:3 帧（1024x960/1536x1440），与 FINAL23 的 4:3 战斗帧差异为预期 |
| 14 | JP title | 5/5 截图逐字节相同；`[end] frames=4321 cycles=2439118402` 全同 |
| 15 | 战斗胜利字形 | soft/GL/DS1x/DS4x 四后端 325/325 帧逐字节 == P1 已验收修复参考；关键帧 sha == fix 图且 ≠ bug 图 |
| 16 | 转场 | slot0 DS 98 f/1.63 s、GL 100 f/1.67 s；新鲜遇敌 DS 122 f/2.03 s、GL 126 f/2.10 s；`DQ4_GPU_LEGACY=1` 回 240 f/4.00 s；`DQ4_DS_BIT26=0` 回 104 条碎片 CD；CAP 源码/日志 0 命中 |
| 17 | F5/F9 + 双卡 | GL/DS `--quickstate-test 3`：FAILS=0，卡文件未被写（DS 退出 AV 为 FINAL21-23 基线既有） |
| 18 | F5 转场保护 | 战斗转场注入 F5：84 次拒绝（cd_cooldown 16 / cd_busy 12 / transition_quiet 56）+ 16 次稳定段落盘，exit 0；地图转场：48 次拒绝（cd_busy 20 / display_off 6 / cd_cooldown 22）+ 26 次落盘，exit 0 |
| 19 | 坏档回退 | 截断 slot3.bin（200 B）：拒绝读取 → 自动回退 `slot3.bin.prev` → 存活探针通过，exit 0 |
| 20 | nameflow | L_en / L_jp 6/6 PASS（hero/gender 字节精确） |
| 21 | 音频 / 性能 / 自适应 / 零拷贝 | 见 §4/§5：WASAPI shared/waveOut/exclusive 稳态 underrun 0、切设备/丢失重开正常、**60 s soak 稳态 underrun 0**；4x/8x/wide4x/wide6x 60 fps；自适应 down=2/up=2 且窗口恒定 1704x960；wide 零拷贝逐像素对拍 578 帧 945.5M px mismatch=0；F2 尺寸五档全对 |

## 1. 合并追溯（逐 hunk）

见 `work\merge_stats.md` 与 `work\merge_hunks.md`。要点：

- 基座 = 已验收的 P0+P1 树（exe `D5DBDB45…`/DLL `505DC66D…`），逐文件重建后应用候选补丁；
- 124 个 hunk 的 offset 全部可解释：
  - `gpu_ds.cs` 的 P0 hunk offset −27（P2 前无改动，P0 删除 27 行后 P2/P0F5/P4 各自 +N）；
  - DLL `abi_v1.cpp` P2 offset +15/+35（P0 先插入 15 行）、P4 offset +368；
  - `win.cs` P4 offset +25…+57（P0F5 先插入 25/26/27/55 行）；
  - `settings.cs` P5 offset +151（P0F5 先插入 151 行）；
  - 其余文件 offset 0。
- 交叉校验：42 个未改动文件 == P0+P1；8 个单候选文件 == 该候选树；所有候选新增行在、删除行未复活；
  DLL 66 文件仅 `abi_v1.cpp` 不同（P2 新增行全在、P4 修复行全在）。

## 2. CN 5/5（7 档，FINAL24 包）

每档 5 场景：prologue 400f / church 720f / menu 560f / churchsave 1500f / battle(→victory→world map) 1440f。
全部档位 `RESULT: PASS 5/5`，结束帧 **10301/8321/8762/8100/10928 逐值等于 FINAL23**，
`halt=0`、`unimpl=0`、`cnfont active=1`（lookupCn=1240/decodeCn=620 与 P1 验收一致）、
churchsave 新 S02、battle 结束 map=0x6C。宽屏档战斗帧输出为 1704x960 / 2556x1440 +
自动 4:3 帧，其余场景尺寸/结束帧与 4:3 档完全一致。

## 3. 像素逐字节（vs FINAL23 参考 97 帧/档）

| 档位 | 结果 | 差异定位 |
|---|---|---|
| 1x_soft | **97/97** | — |
| 1x | 93/97 | 仅 churchsave（4 帧，底部光标 1 帧相位） |
| 1x + `DQ4_DS_BIT26=0` | **97/97** | 证明差异只来自 P0 预期 bit26 语义 |
| 4x | 92/97 | 仅 churchsave（5 帧，同上） |
| 8x | 92/97 | 仅 churchsave（5 帧，同上） |
| wide4x | prologue/church/menu 全同；battle 12 帧 1704x960 + 12 帧 4:3（P2 特性）；churchsave 为已知相位差 | 预期 |
| wide6x | prologue/church/menu 全同；battle 12 帧 2556x1440 + 12 帧 4:3；churchsave 同上 | 预期 |

## 4. 声音（P3 并入后实测）

| 项 | 结果 |
|---|---|
| 合成 WAV（300 帧 soft）| FINAL24 == **P0+P1 基座**（`8021A862…`，两次运行确定性相同）；`DQ4_GPU_LEGACY=1` 时 == FINAL23（`43C95D2C…`）。说明音频合成/导出链未被 P2/P0F5/P4/P3/P5 改变；与 FINAL23 的差异来自 P0 GPU 执行模型的采样对齐（P0 已验收行为，可用 legacy 开关完全回退）。 |
| WASAPI shared（auto 默认） | 20 s：`wasapi-shared`，48k/2ch/32bit float，sinc 44.1→48k，周期采样 underrun **0**，deviceIdle 0 ms，60.0 fps |
| waveOut（强制） | 20 s：`waveout`，周期采样 underrun **0**，deviceIdle 0 ms，60.0 fps |
| WASAPI exclusive | 20 s：`wasapi-exclusive` 44.1k/16bit 直通，周期采样 underrun **0**，deviceIdle 16 ms(maxRun 16)，60.1 fps |
| 模拟切设备 | `switches=1 reopens=1`、周期采样 underrun 0、60.2 fps |
| 模拟设备丢失 | `losses=1 reopens=1`、周期采样 underrun 0、60.2 fps |
| **60 s soak** | 12 次周期采样（t=5.4…60.4 s）**underrun=0 全程**，deviceIdle 0 ms，59.9 fps，drops=0，exit 0 |
| `--audio-devices` | exit 0，列 waveOut + WASAPI 端点 + P3 env 提示 |

（说明：关闭窗口时的 `[audio-stat] close` 行会统计若干 teardown underrun，这是退出阶段的正常现象，不计入稳态。）

## 5. 画面性能 / 零拷贝 / 自适应（真窗口）

| 档位（state_town1，10 s + F2） | F2 尺寸 | fps | avg / p95 | drops |
|---|---|---|---|---|
| 1x | 256x240 | 59.9 | 16.70 / 17.68 ms | 5 |
| 4x | 1024x960 | 60.0 | 16.70 / 17.64 ms | 3 |
| 8x | 2048x1920 | 59.8 | 16.78 / 17.63 ms | 5 |
| wide4x | **1704x960** | 60.0 | 16.73 / 18.05 ms | 4 |
| wide6x | **2556x1440** | 60.1 | 16.79 / 18.19 ms | 12 |

- **P4 wide 零拷贝 present 逐像素对拍**（wide4x，`DQ4_DS_PRESENT_PROBE=1`）：
  **578 帧 / 945,515,520 px / mismatch_px=0**（pixel 数 = 578×1704×960，证明宽屏帧也在对拍范围内）。
- **低端自适应**（wide4x，模拟每帧 +22 ms 12 s 后解除）：`down 4x->2x`、`down 2x->1x`，
  窗口保持 **1704×960**（4 条 “window held” 日志），恢复 `up 1x->2x`、`up 2x->4x`，
  最终 59.9 fps / p95 17.54 ms / **drops=0**，exit 0。
- 所有窗口运行 exit 0、无双实例冲突、测试用私有记忆卡/存档目录。

## 6. F5 guard / 坏档（真窗口）

- **战斗转场**（slot0 转场档，每 13 帧注入 F5，帧 1..650）：84 次拒绝
  （`cd_cooldown` 16、`cd_busy` 12、`transition_quiet` 56）+ 16 次落盘（均在 450 帧静默后的稳定段），
  `[f5guard] checks=50 allow=8 refuse=42`，exit 0，`[end] window closed` 正常。
- **地图转场**（church→town，--press 真实行走 Down 200f + Circle）：48 次拒绝
  （`cd_busy` 20、`display_off` 6、`cd_cooldown` 22）+ 26 次落盘，exit 0。
- **坏档回退**：截断 200 B 的 `slot3.bin` + 有效 `.prev` → 日志
  `file is corrupt` → `fallback to previous good backup` → `loaded slot 3 <- …slot3.bin.prev [backup]`，
  存活探针正常，exit 0。
- 正常路径 `--quickstate-test 3`：GL/DS FAILS=0，双卡镜像分别恢复、卡文件 hash 不变。

## 7. 包自检

见 `work\pkg_smoke_summary.json`（由 `tools\pkg_smoke.ps1` 生成）：
payload 指纹、data 与 FINAL23 逐字节、根级 `uitranslate.bin`、29 个 `.cmd` 全 CRLF、
启动器 dry-run、包根 headless 运行、`SHA256SUMS.txt` 全量校验、README。

## 8. 已知差异 / 风险（如实披露）

1. **DS 1x/4x/8x churchsave 4–5 帧光标相位差**：P0 bit26 预期语义变化；`DQ4_DS_BIT26=0` 完全回退（1x 97/97）。
2. **P5“设置面板→转场修复=关”** 在 FINAL24 中映射为 `DQ4_DS_BIT26=0`（旧 CAP 覆盖已被 P0 根因修复取代），
   见 `FINAL24_MERGE_NOTES.md` §2；默认“开”不写 env。
3. **音频合成 WAV 与 FINAL23 有确定性差异**（起于 ~1.01 s 的采样对齐，非功能损坏）：来自 P0 GPU 执行模型；
   `DQ4_GPU_LEGACY=1` 逐字节回到 FINAL23，P0+P1 基座与 FINAL24 完全一致。
4. **DS `--quickstate-test` 退出 AV**：`0xC0000005`，FINAL21/23 基线既有；检查本身 FAILS=0。
5. **性能 drops**：1x/4x/8x/wide4x 3–5、wide6x 12（10–13 s 短测，同机有其它负载）；fps 均 ≥59.8。
   未做 60 s 性能长稳（只做 60 s 音频 soak）。
6. **8x/wide 以下未覆盖**：FMV hires 8x、PGXP+wide 组合、真实 USB/蓝牙热插拔（仅仿真切换/丢失）、
   全流程通关长测。P2 的世界地图仍 4:3（P2 已披露的设计限制）。
7. 本 agent 未改 live `D:\DQ4_PC_CN\`，真机替换与手感确认由 lead/用户按 `FINAL24_DEPLOY_ROLLBACK.md` 执行。
