# FINAL19 合并与验收证据（工作目录内，全部只读复现）

工作根：`build\tmp\final19merge\`
- 合并源码：`src\`（FINAL18 冻结树 + CD/BREAK 修复 + 5 候选合并）
- DLL 源码：`dll\`（perfp0 DLL 基座 + nearest + 真高倍回读）
- 合并/构建脚本：`tools\`
- 证据/日志：`work\`、`logs\`
- 交付：`bin\final19\`，补丁：`patch\`

## 0. 合并过程证据

| 项 | 文件 | 结果 |
|---|---|---|
| 候选补丁自校验（patch 能否从其源码树复现） | `work\verify_patches.txt` | windowstale/perfp0/fmvdecode/texpostcli 全文件 MATCH；battlecrash core 仅 diag 差异；widefov 有注释级编码差异（见 REPORT §2） |
| 三方合并（16 文件 / 5 新文件） | `work\merge_report.txt`、`work\conflicts.json` | 仅 gpu_ds.cs 1 处注释级冲突；全部文件 clean，无静默丢功能 |
| 基础修复落地 | `work\base_fix_report.txt` | cdrom.cs 与 CD 修复树逐字节一致；settings.cs 差异仅 texpost 面板行；core.cs BREAK 语义一致 |
| 功能清单核对 | `work\inventory.txt` | 78 个功能标记 + 5 新文件全部 OK，MISSING=0 |
| DLL 合并 | `work\dll_merge_report.txt`、`work\dll_build2.log` | perfp0 基座 + nearest hunk + menubgup hunk 编译通过；`abi_v1_test` 48/48+18/18 PASS；smoke PASS |
| C# 构建 | `logs\publish_sc.log`、`work\` | SC/R2R `dq4pc.exe` 165,455,981 B `A5CC986B…`；FDD `bin\fdd` 同步构建 |
| 候选基线一致性 | 见 REPORT §1 | 各候选默认 1x 逐字节结论在合并树复现（97/97） |

## 1. 逐门禁证据

### G1 默认 1x legacy/native 0 回归
- native（默认 SPU，GL 1x）：`work\cn\final_shots_1x_native`（FINAL19）vs `work\cn\shots_ref_1x_native`（FINAL18 原 exe）→ **97/97 PNG sha256 相同**（manifest 仅路径/时间差）。
- legacy（`--spu-compat`）：`work\cn\shots_1x_legacy` vs `work\cn\shots_ref_1x_legacy` → **97/97 相同**。
- 1x DS 路径：`work\mbd\f19u_ds1x_menu` vs `f19u_ds1x_menu_b`（box）→ **31/31 帧逐字节相同**。

### G2 CN 5/5
- `work\cn\final_logs_1x_native`：PASS 5/5，end 10301/8321/8762/8100/10928。
- `work\cn\final_logs_4x`：PASS 5/5（final DLL，真高倍回读 on）；shots 1024×960×92 + 首帧 256×240×5。
- `work\cn\final_logs_wide4x`：PASS 5/5；shots 90×1024×960 + 5×256 + 2×1704（过渡帧，与 FINAL18 行为一致）。

### G3 JP title
- `work\jptitle\f19` vs `work\jptitle\ref` → **5/5 PNG 逐字节相同**，exit 0。

### G4 4x/8x 尺寸 / 4x 60Hz / 8x 性能
- 尺寸：`work\final_smoke\wide1x`（426×240）、`s8x`（2048×1920）、`fmv4x`（1280×960）；4x 1024×960 见 G2。
- wide8x clamp：`work\wide\s8x`（2556×1440）。
- 窗口节拍（真实窗口、DQ4 autoclose 15s）：
  - 4x：`work\perf\win4x.stdout.txt` → `fps 60.6 avg 16.99ms p95 25.20ms drops 31`（含启动/状态载入；另一次窗口压力含 resize 探测 `fps 59.9 avg 16.80ms`）。
  - 8x：`work\perf\win8x.stdout.txt` → `fps 46.2 avg 20.77ms`（FINAL18 基线 24.3 fps）。

### G5 windowstale 0 残留
- `work\windowstale\probe_result.txt`：staleprobe2 ×6 → `magenta:0` 全部（表面污染 300×200 后只失效远处小矩形）。
- 同文件：窗口 resize 1024×768 / 1600×1000 / 1280×720 / 最大化 / 还原均执行成功；F2 截图 1024×960（`screenshots\dq4_20261207_002655_138.png`）。

### G6 FMV（真高倍解码）
- `work\final_smoke\fmv.txt`：`frames=35 hiresFrames=35 uploadMatches=280 composited=8`。
- 尺寸：24bit 4x 1280×960、2x 640×480、15bit 4x 1024×960（`work\fmv\*`、`work\final_smoke\fmv4x`）。
- 默认关：`work\cn\final_*` 各默认档未加 `--fmv-hires`，逐字节回归见 G1。

### G7 texpost（纹理替换/postfx/F12）
- `work\final_smoke\texpost.log`：`[texpost] enabled … postfx_display=sharpen`，`info(applied) applies=… cn_skips=54 failures=0`。
- 面板：`work\final_selftests\panel.txt` → `PASS=126 FAIL=0`（含 7 个 dstexturepost 行）。
- 默认 0 回归：无新开关时 G1 的 97/97 已覆盖。
- F12 内容重载：texpostcli 候选证据 `build\tmp\texpostcli\work\reload\`（777 px 内容变化），合并树代码路径一致（`ReloadTexturePostFx("F12")`）。

### G8 wide（真 16:9 FOV）
- 426 帧黑像素：FINAL18 `work\wide\wide1x_ref\frame_00020.png` = 14116 → FINAL19 `work\final_smoke\wide1x\frame_00020.png` = 8825（**−37.5%**）。
- 非 field 自动 4:3：wide4x CN 验收中 prologue/church/menu/battle 帧均为 1024×960（church/churchsave 各 1 张 1704 过渡帧）。
- wide1x 尺寸 426×240、wide4x 1704×960、wide8x clamp 2556×1440。

### G9 F5/F9、双卡、nameflow、存档热修
- `--quickstate-test 0`：`work\final_selftests\quickstate.txt` → `[quickstate-test] FAILS=0`（退出码 0xC0000005 为 FINAL18 既有 `gpu_ds_destroy` 退出期 AV，见 texpostcli REPORT §5）。
- 双卡：`work\final_selftests\mc.txt` → `checks=71 FAILS=0`；CN churchsave 双卡保存 PASS（G2 日志）。
- nameflow：`work\final_selftests\nameui.txt` → `PASS=122 FAIL=0`；`work\nameflow\D_empty_female`、`D_typed_female` → hero 记录 `EB86ECB5E0950000`/`E5E0E0C5E7CAE2DE`、genderByte 0x81、defaultFollow 1/0 与预期一致。
- F5 转场安全闸门（battlefreeze2 修复）：`settings.cs IsUnstable` + CD busy 判定在场（`work\inventory.txt`），拒绝转场中存档。

### G10 battle CD / BREAK smoke（final DLL）
- `work\battle\cd_slot0_ds4x`：用户 slot0 死锁档 → `endFrames=9013 mapId=0x6C`（进战斗→胜利→世界地图），0 break / 0 SystemError。
- `work\battle\break_resume_ds4x`：崩溃恢复档 → 7 次 `[break] guest BREAK` 软跳过、0 SystemError、帧继续到 4920。
- `work\battle\battle_regress_ds4x`：正常战斗 1800 帧 → 0 break / 0 SystemError / mapId=0x6C。

### G11 菜单/对话背景（nearest + 真高倍回读）
- 1x 不变：`f19u_ds1x_menu` vs `_b`（box）→ 31/31 逐字节。
- 4x 菜单真高倍：`f19u_ds4x_menu`（UR auto on）vs `f19u_ds4x_menu_ur0`（回退）：
  - 块均匀率（4×4）整帧 **0.2418 vs 0.8609**；unique colors 31,889 vs 7,853。
  - 8x：块均匀率 **0.2169 vs 0.8564**；unique 35,203 vs 8,488。
  - 菜单背景 vs 开菜单前实时 4x 野场（bg_mid 区）：**mean|d|=0.000，exact_eq=1.0000**（帧 4/8/12/16）。
  - UI 文字区：29/30 帧 **100% 逐像素相同**（仅开菜单过渡帧因半透明窗口不同）；church 对话文字带 95.4%（差异集中在半透明字形/高倍背景混合边缘）。
  - 野场/战斗 4x UR on/off：**16/16 帧逐字节相同**（无回读路径→零影响）。
- DLL 日志：`work\ur\ur.log` → `captured 256x225 @ (0,8) x4 -> 1024x900 texture`、`matched upload to capture …`。
- 4x/8x/wide4x CN 5/5 见 G2；4x 60Hz 见 G4。

### G12 启动器 / 包布局
- 包内 9 根 + 11 advanced 启动器全部 `-dry-run -nopause` 实测只打印命令（含 quality/8x/pgxp 的 live dry-run 回归已在包里修复：`play_cn_quality.cmd`/`play_cn_8x.cmd`/`advanced\play_cn_pgxp.cmd` 的 `:dryrun` 次行补回 `echo [dry-run] `）。
- 从包根 cwd 实跑（`work\pkgtest`，与发布包同目录结构）：默认 GL 1x 60 帧 → 256×240 PNG、exit 0；DS 4x 30 帧 → 1024×960 PNG、exit 0；`data\cntext`/`data\fontdb`/`gpu_ds.dll` 包相对路径全部解析正常（日志 `[fontdb] loaded …\data\fontdb\fontdb_font2.bin`、`[gpu-ds] … vram_read=nearest res_scale=4`）。
- 包 `SHA256SUMS.txt` 52 项复算 **0 错**。

## 2. 复跑命令（节选）

```powershell
$b = 'D:\dq4-kit\dq4-port\pcport\build\tmp\final19merge'
# 重建 exe（第 1 步产出 src\ 后）
powershell -File "$b\build_cs.ps1" -SelfContained -R2R          # -> bin\sc\dq4pc_final19.exe
# 重建 dll（第 1/5 步产出 dll\ 源树后）
powershell -File "$b\dll\build.ps1" -Test                       # -> dll\bin\gpu_ds.dll + abi tests
# 打包
powershell -File "$b\tools\stage_final19.ps1"                   # -> bin\final19\ + SHA256SUMS.txt
# 门禁（各 harness 见 tools\）
powershell -File "$b\tools\run_cn_accept.ps1" -Exe "$b\work\pkg\dq4pc.exe" -CnFlags "<flags>" ^
  -WorkDir "$b\work\cn\x" -ShotRoot "$b\work\cn\xs" -LogRoot "$b\work\cn\xl"
powershell -File "$b\tools\run_battle_smoke.ps1"
powershell -File "$b\tools\run_windowstale.ps1"
powershell -File "$b\tools\run_perf.ps1"
$py = 'C:\Users\fengg\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe'
& $py "$b\tools\menubgup_matrix.py" --run
```

## 3. 未完成 / 待办（如实披露）

1. **片尾 FMV 实机触发未验证**（无结局存档）；已用真实片尾 STR 数据全链路验证（G6）。
2. **室内/战斗/世界地图真宽屏**未做（需 DLL 帧缓冲页重映射）；当前自动 4:3 是正确回退。
3. **窗口 nameflow 全流程**未在 FINAL19 重跑（headless + 组件自测通过；窗口流程沿用 FINAL16/18 验证）。
4. **8x 常驻 4x + F2 临时切 8x** 未接线（perfp0 §6 设计已给出）。
5. 低端 iGPU 不保证 4x 锁 60（本机 avg≈17ms 达标；p95 受其它进程影响）。
