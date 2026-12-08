# D 包集成步骤（.NET 8 self-contained 候选）

状态：本文件只是**集成说明 + 启动器样例**，放在 `build\tmp\perfdotnet\deploy\`；
没有改动 D 包/live。实际合入时按下面步骤由 lead 操作。

## 1. 文件放置

以 D 包根目录（含 `play.cmd` / `play_cn.cmd` 的那一层）为 `<pkg>`：

```
<pkg>\
  play.cmd                          # 保持不动（Framework 回退入口）
  play_cn.cmd                       # 保持不动（Framework 回退入口）
  play_cn_dotnet8.cmd               # 新增：.NET 8 CN（GL 默认）
  play_dotnet8.cmd                  # 新增：.NET 8 JP
  play_cn_dotnet8_ds2.cmd           # 新增（可选）：CN + GPU-DS + 2x scanout
  build\dq4pc.exe                   # 保持不动（Framework 回退）
  build\dotnet8\dq4pc_int8.exe      # 新增：self-contained single-file（推荐 R2R 版，157 MB）
  build\dotnet8\gpu_ds.dll          # 新增：DLL 副本（放 exe 同目录，--gpu-ds 默认查找）
  build\cntext\cntext_inject.bin    # 原样
  build\fontdb\fontdb_font2.bin     # 原样
  build\fontdb\font1_8x14.bin       # 原样（可选）
  build\nameinput\...               # 原样（可选取名数据）
  emulator\pSX_1_13\bios\...        # 原样
  emulator\pSX_1_13\cdimages\...    # 原样
  save\                             # 原样（CN/JP 记忆卡仍分开）
```

要点：
- **不替换** `build\dq4pc.exe`；两个启动器都按“新 exe 存在则用 .NET 8，否则回退 Framework”。
- 单文件 self-contained **不需要目标机安装 .NET 8**；首次运行会把 native 运行时解压到
  `%TEMP%\.net\<hash>\`（约 0.1 s，之后复用）。
- `gpu_ds.dll` 必须复制到 `build\dotnet8\`（`AppDomain.BaseDirectory` 默认查找）；
  分发时保持与 DLL ABI 配套（默认 1x 用现有 FINAL12 DLL；2x scanout 用 perfgpu 候选 DLL）。
- 侧车/字库/镜像/记忆卡全部复用，不需要任何格式改动；savestate 与 Framework 版
  **逐字节兼容**（同源码实测 sha 相同，且双向可加载）。

## 2. 启动器

样例已给出：`play_cn_dotnet8.cmd` / `play_dotnet8.cmd` / `play_cn_dotnet8_ds2.cmd`（ASCII）。
核心差异只有一行：

```bat
set "EXE=%~dp0build\dotnet8\dq4pc_int8.exe"
if not exist "%EXE%" set "EXE=%~dp0build\dq4pc.exe"
```

其余参数与现有 `play_cn.cmd` 完全一致（`--bios --image --memcard --cn --fontdb
--cntext --gpu-hw --window`）。如要默认 DuckStation GPU：把 `--gpu-hw` 换成
`--gpu-ds --gpu-ds-dll "%DLL%"`；如要 2x 画质：再加 `--gpu-ds-res 2 --gpu-ds-scanout 2`
（需要支持该扩展的 DLL，见 `play_cn_dotnet8_ds2.cmd`）。

## 3. 集成后验证闸门（必须全绿）

1. `accept_matrix.ps1`（CN 5/5 × soft/GL/DS）全 PASS；
2. 与**当前 live Framework exe（同一 live src）**对比：97/97 截图 sha 相同、
   2MB RAM dump 相同、savestate 文件 sha 相同（本目录 `compare` 系列脚本/报告有实测）；
3. 窗口冒烟：`window_hotkeys.ps1`（F2 截图、F5/F9 即时存档、开关窗、60fps 限帧）；
4. 面板/取名：`panel_name_check.ps1`（面板自测 118/0、面板/取名 PNG sha 与基线相同）；
5. 可选 2x：`--gpu-ds --gpu-ds-scanout 2` 冒烟（F2 输出 512x480、F5/F9 正常）；
6. 人工 QA：F1 缩放、F3 快进、F4 暂停、F11 全屏、F10 面板、XInput、IME、多显示器 DPI。

注意：**不要用 FINAL12 截图作为当前源码的验收基线**——live 在 FINAL12 之后合入了
状态读档 recomp 引擎修复（10:29/10:41），相同状态文件读档后现在继续走重编译块而不是解释器，
固定帧号画面会与 FINAL12 不同（详见 REPORT.md §11.4）。验收基线应使用“同一 live src
构建的 Framework exe”；本目录实测 .NET 8 候选与该基线逐字节一致。

## 4. 回滚

1. 删除 `build\dotnet8\` 和三个 `play_*_dotnet8*.cmd`；
2. 原有 `play.cmd` / `play_cn.cmd` / `build\dq4pc.exe` 未改动，立即恢复原行为；
3. 存档/记忆卡/侧车两版共用，无需迁移。

## 5. 已测限制/风险

- 单文件 157 MB（R2R）或 140 MB（无 R2R）；首次运行有一次性解压，杀软首次扫描大文件可能慢 1~2 s。
- 窗口模式在单文件下已验证（F2/F5/F9/60fps）；仍建议 125%/150% DPI 缩放人工看一遍。
- 进程峰值 WS 比 Framework 高 9~12 MB，但私有提交内存低 9~11 MB；GC 次数相同。
- 性能预期（同 live src，本轮实测）：固定场景平均 1.42×；town 11.51→7.75 ms/帧、
  battle 8.44→5.74、CN 序章 12.25→8.58、GL 11.25→7.81、DS 13.63→10.50；
  启动 CPU 0.307→0.214 s（single-file R2R 0.131 s）。

---

## 6. 最终集成候选（2026-12-06 11:05，含性能补丁）

- 推荐文件：`build\dotnet8\dq4pc_final8.exe` = `bin\sc-final-r2r\dq4pc_final8.exe`
  （164,931,686 B，sha256 `C2B6F9714DD2404B7E6F6A7AF22AE5031A30E7A9183C3E0715D6E744459595AF`）。
- 配套：`build\dotnet8\gpu_ds.dll`（1x 用 live `3C0A1318…`；lazy 实验用 perfpresent `04AF9D12…`，建议命名 `gpu_ds_lazy.dll`）。
- 启动器样例已更新为 `dq4pc_final8.exe`；默认 pipeline ON，回退 `set DQ4_PIPE_LEGACY=1`；
  DS lazy：`set DQ4_DS_LAZYVRAM=1`。2x scanout 不在本候选内（后续 perfgpu 单独评估）。
- 验收：CN 5/5 × {soft 默认/soft LEGACY/GL/DS 1x/DS lazy} 全 PASS；与同源 Framework 基线 97/97 截图/RAM/savestate/WAV
  逐字节一致（lazy 另证明 97/97 与 1x 相同、VRAM 读回 −92%）；窗口 F2/F5/F9、面板/取名通过。
- 性能：runtime-only 1.41×（补丁相同）；端到端 vs 当前 live Framework 约 1.53×；单文件 R2R 启动 0.135 s（Framework 0.25 s）。
- 已知 pending（不阻塞）：perfpresent `win.cs` 8 hunk（窗口呈现诊断）；perfmemory font_service/gpu 各 1 hunk；详见 REPORT §12.5。