# M4 性能优化回退手册（m4-perf-opt）

- 候选 exe：`build\tmp\m4-perf-opt\bin\pkg\dq4pc.exe`
  sha256 **`770E606411BC41EF64330BBFC631458804F94E9B0510917E81A7A4EF55D4F8E0`**（165,996,646 B，
  SC/R2R .NET 8 单文件，0 warning / 0 error）
- 基线 exe：**`A4739735377CD2F217CD521F0DD1C63FE0470733833CD1C2B5B9F6F7E0E48821`**
  （165,976,166 B，即用户 live `D:\DQ4_PC_CN\dq4pc.exe`；本目录 `bin\pkg\dq4pc_base.exe` 为同 sha 副本）
- 源码补丁：`patch\m4_perf_opt_vs_A4739735.patch`（4 文件：新增 `src\m4perf.cs`；改
  `src\uitranslate.cs` / `src\win.cs` / `src\program.cs`；20 hunks）
- 数据/侧车/字库/镜像/存档：**未改动**，候选与基线完全共用。

## 回退级别（由轻到重）

### L0 · 单优化环境变量开关（同一个 exe，无需重编译/换包）

| 优化 | 默认 | 回退开关 | 回退后行为 |
|---|---|---|---|
| M4-1 uitranslate 周期全 RAM 扫描 → SIMD 候选过滤 | 开 | `DQ4_M4_UITRANSLATE_FAST=0` | 恢复旧的全量逐字节扫描（语义/像素完全相同，性能回到基线） |
| M4-2 UI 合成单次拷贝 | 开 | `DQ4_M4_PAINT_FAST=0` | 恢复 `frontBgra → paintScratch → gameDib` 双拷贝合成路径（1x/4x CPU 合成档；8x 零拷贝不经过该路径） |
| M4-3 逐帧帧时间 dump 埋点 | 关 | 不设置 `DQ4_M4_FT_DUMP`（或删除该 env） | 埋点完全关闭，每帧仅剩 1 个 static bool 判断 |
| 二者同时回退 | — | `DQ4_M4_UITRANSLATE_FAST=0` + `DQ4_M4_PAINT_FAST=0` | 游戏行为与像素等价基线 A4739735（已用 CN 97/97 PNG sha256 验证）；性能按基线 |

启动器/INI 无需改动；这三个都是进程环境变量（`set DQ4_M4_...=0` 后再启动，或在 `_dq4env.cmd`
里临时加一行均可）。

### L1 · 整候选回退（换 exe）

1. 用基线 exe 覆盖：把 `dq4pc_base.exe`（sha A4739735…）改名/复制为 `dq4pc.exe`；
2. 或直接使用用户现有 `D:\DQ4_PC_CN\dq4pc.exe`（同 sha）；
3. 无需回退数据文件（本轮未改任何数据/侧车/字库/镜像/存档）。

### L2 · 源码级回退

- 用 `patch\apply_patch.py` 的基线树重建：基线源码树 = `build\tmp\final-name-menu-merge\src`
  （构建出 A4739735 的同一棵树，见该目录 `candidate.json`）；补丁只新增 1 文件 + 改 3 文件，
  在干净基线上 `python patch\apply_patch.py <src_dir> patch\m4_perf_opt_vs_A4739735.patch --check`
  应先 `OK`。
- 反向回退（去掉补丁）：
  ```
  copy /y <base_tree>\src\uitranslate.cs <target>\src\uitranslate.cs
  copy /y <base_tree>\src\win.cs         <target>\src\win.cs
  copy /y <base_tree>\src\program.cs     <target>\src\program.cs
  del   <target>\src\m4perf.cs
  ```
  重建命令（与基线/候选完全相同的构建链）：
  `powershell -NoProfile -File build_cs.ps1 -SelfContained -R2R -OutDir bin\rebuild`

## 回退后快速自检（本目录内）

```powershell
# 1) uitranslate 快/慢开关等价性（快=默认，慢=回退；两边 PNG/patch sha 必须相同）
powershell -NoProfile -File tools\m4_scan_ab.ps1 -Frames 900 -Repeat 2
# 2) 窗口 A/B（基线 / 候选 / 双回退），4:3 1x/4x/8x
powershell -NoProfile -File tools\m4_win_ab.ps1
# 3) CN 5/5 x 1x/1x_soft/4x/8x + 基线逐字节对比
powershell -NoProfile -File tools\m4_cn_ab.ps1 -Tag <tag> -Exe <exe>
python tools\m4_cmp_manifest.py work\cn\base\<tier>\shots\manifest.txt work\cn\<tag>\<tier>\shots\manifest.txt
```

## 已实测的回退有效性

- `DQ4_M4_UITRANSLATE_FAST=0`：`[dev] uitranslate ... fast=0`，per-scan 回到 9.4–13.1 ms，
  headless 1200 帧墙钟回到 7.84 s（候选默认 5.43 s）。
- `DQ4_M4_PAINT_FAST=0`：`[paint]` 平均耗时回到双拷贝基线水平（见 REPORT §5 窗口 A/B）。
- 双回退：窗口 fps/interval 与基线 A4739735 同级（见 REPORT §5，`candleg` 组）。
