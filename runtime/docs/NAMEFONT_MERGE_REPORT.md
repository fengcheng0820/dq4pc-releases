# FINAL 合并候选报告：取名修复 + font1atlas v2 + font2 部分 12px

- 角色：`namefont-merge`（delegated by `lead`）
- 日期：2026-12-07 14:40–15:2x（Asia/Shanghai）
- 基线：**DQ4 PC FINAL24** 源码树 `build\tmp\final24merge\src`（exe `085D4B5F…` /
  gpu_ds `EC627534…` / spu `EF7DBC31…`）
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\namefont-merge\`（本目录）。
  未改 live `pcport\src\`、`pcport\build\dq4pc.exe`、`D:\DQ4_PC_CN\`、镜像/存档/记忆卡、其它 agent 目录；
  所有 state/卡/BIOS/镜像/参考包均只读引用，测试卡全部为本目录私有副本。未改译文/字库。

---

## 0. 结论（先看这里）

| 项 | 结果 |
|---|---|
| **最终候选 exe** | `bin\cand\dq4pc.exe` = `bin\sc\dq4pc_nfmerge.exe`，**sha256 `E03741EABE2F9E0411603302673459AC70D5B1D608548CE43C15AAA256DF1ED7`，165,869,677 B**，SC/R2R，0 warning / 0 error |
| **组成** | FINAL24 + **namefix**（取名 bug1/2/3，`nameinput.cs`+`win.cs`）+ **name8**（CN 8 字移民町，`nameinput.cs`）+ **font1atlas v2**（menu-stale 双 plane/回收/帧感知 LRU）+ **font2partial v3**（5 个安全窗口 12px，含 D1 修复） |
| **合并** | 4 个补丁 **72 hunk 全部逐上下文精确应用**（namefix 24 + name8 34 + font1atlas v2 6 + font2partial v3 8），0 rejected / 0 fuzz；`nameinput.cs` 为 FINAL24/namefix/name8 3-way 合并，4 处重叠冲突已按双方语义保留；共 8 文件变化、49 文件与 FINAL24 逐字节相同 |
| **构建确定性** | 同源 clean rebuild 字节一致（fallback 无-font2 候选 `8160D8F2…` 两次构建哈希相同）；候选 DLL/SPU/数据未重编（`EC627534…`/`EF7DBC31…`/data 与 FINAL24 相同） |
| **CN 5/5** | 4 档（1x / 1x_soft / 4x / 8x）**全部 PASS 5/5**（45.94 / 32.06 / 34.92 / 42.12 s）；end frames 10301/8321/8762/8100/10928 精确、halt=0、unimpl=0、cnfont active=1；1x_soft 场景截图 **97/97 与 font2partial v3 参考逐字节相同** |
| **JP title** | 5/5 截图与 FINAL24 **逐字节相同**，end frames=4321 / cycles=2439118402 全同 |
| **菜单串字（font1atlas v2）** | townC 强度窗区域 **321/321 帧与 v2 候选逐字节相同**（含首帧 f227）；全帧差异仅限 font2 12px 的 S1 主菜单矩形、区外 0；`DQ4_F2MENU12=0` 回退帧 **321/321 == v2**；font1 池 `slots=98 evict=0`（v2=168，stock=33/evict=11） |
| **font2 5 窗口** | 9 场景 ON/OFF **区外 0 变化**（0/1288 帧越界）；候选与 font2partial v3 **1288/1288 帧逐字节相同**；5 窗口行中心 Δ0.0px、行距 16、右余 14/14/30/22/15px；DS 4x（1024×960）S1/S10 正常 |
| **nameflow** | **20/20 PASS**（含默认名男/女、prefilled 男/女、typed EN/JP、mode8 真地址 suppress）；`--name-input-shot` **PASS=122 FAIL=0** |
| **name8** | **25/25 PASS**：主角 4 字 base vs cand 零回归（H_cn/H_empty_m/H_empty_f）；mode8 CN 8 字（nameMode=8 slots=8，16B 写入、无性别窗、事件退出）；7 字拒绝（0 写入） |
| **ESC** | **9/9 PASS**：CN 默认 ESC×2 被忽略、overlay 保持、流程继续且默认名随性别；`DQ4_NAMEINT_ESC_NATIVE=1` 恢复原生回退（A/B） |
| **F5/F9 + 双卡** | GL/DS `--quickstate-test 3`：**FAILS=0**、双卡文件 hash 不变（DS 退出 AV 为 FINAL21-24 基线既有） |
| **设置/取名自测** | `--panel-selftest` **140/0**；`--name-input-shot` **122/0** |
| **窗口** | F2 五档尺寸全对（256×240 / 1024×960 / 2048×1920 / 1704×960 / 2556×1440）、fps 60.0–60.2、零拷贝探针 mismatch_px=0 |
| **回退** | 运行期：`DQ4_F2MENU12=0`（回 menu-stale v2 像素）、`DQ4_NAMEINT_ESC_NATIVE=1`、`DQ4_NAMEINT_GENDER_BACKDROP=0`、`DQ4_NAMEINT_SUPPRESS_MODE8=1`（原生命名兜底）、`DQ4_FONT1ATLAS_DUAL/RECLAIM/FRAME_LRU=0`（回 FINAL24 font1atlas）、`DQ4_DS_BIT26=0` 等。整包回退：`bin\fallback_pkg\`（无 font2 的 8160D8F2 候选）或恢复原 exe |

**总判定：最终候选合并完成、门禁全绿；可作为 D 的部署候选（真机确认由 lead/用户执行）。**

---

## 1. 合并（逐 hunk）

### 1.1 方法与输入

以 FINAL24 源码为基，按依赖顺序应用（全部要求整段上下文逐字节匹配）：

| 补丁 | 文件 | hunk | 说明 |
|---|---|---|---|
| `namefix_vs_FINAL24.patch` | `nameinput.cs`(21) / `win.cs`(3) | 24 | 取名 bug1 默认名跟性别 / bug2 性别窗干净 CN 底图 / bug3 CN ESC 不回原生 / mode8 fail-safe |
| `patch_nameinput_mode8_cn.diff` | `nameinput.cs` | 34 | 移民町 8 字 CN 覆盖层（4/8 模式、8 槽 16B、无性别窗、事件退出） |
| `font1atlas_v2_reclaim_lru_dual.patch` | `font1atlas.cs` | 6 | 回收 rows 9/10 + 帧感知 LRU + 双 plane 打包（槽位 33→168） |
| `font2partial_on_menustale_v2.patch`（v3 冻结版） | `f2menu12.cs`(2)/`font1atlas.cs`(1)/`font_service.cs`(3)/`gpu_hw.cs`(1)/`interp.cs`(1) | 8 | 5 个安全窗口 12px（含 S2 名字行居中修正 D1） |

- 复跑：`tools\apply_patch.py`（严格上下文匹配）→ **72 hunk 全部 OK**，逐 hunk 记录在 `work\hunks_*.json`。
- `win.cs` = namefix 源逐字节一致；`font1atlas.cs` = menu-stale v2 文本 + font2partial 保留带（cell 起点 288→323）；
  `f2menu12.cs`/`font_service.cs`/`gpu_hw.cs`/`interp.cs` = font2partial v3 源逐字节一致。

### 1.2 `nameinput.cs` 3-way 合并（4 处冲突）

1. `GameFrame()` 开覆盖层：保留 name8 `OpenOverlay(p, ReadNameMode(p))` + namefix `TraceHandover`。
2. `SubmitTick()` 日志行：合并 name8 的 town/hero 判别与 namefix 的 prefilled 提示。
3. `OpenOverlay()` 状态行：name8 的 town/hero 文案与 `nameMode/slots/descLen` 日志 + namefix 的 `EscFallsBackToNative()` ESC 提示。
4. `FallBackToNative()`：name8 的 `NameSlots/TownMode` 复位 + namefix 的 bug1/bug2/mode8 辅助函数块。

### 1.3 语义口径（重要）

- **mode8 地址按 RE 更正为 `0x800E95E4`**（原 namefix 用 audit 笔误 `0x800F95E4`；name8 已用真地址）。
  新用例：注入 `[0x800E95E4]=8`（state `mode8_from_entry2.bin`）→ overlay 不弹、原生 8 字保留（PASS）。
- **namefix 的 mode8 fail-safe 改为 opt-in**（`DQ4_NAMEINT_SUPPRESS_MODE8=1`）：因为合并树已有 name8 的完整
  CN 8 字城镇流程，默认走 CN 覆盖层（`nameMode=8 slots=8`）；需要原生命名兜底时用 env 打开。
- **ESC 口径**：CN/EN 覆盖层 ESC 永不回原生假名（namefix bug3）；`DQ4_NAMEINT_ESC_NATIVE=1` 为 FINAL24 A/B；
  JP 覆盖层保留旧行为。town 状态行的 ESC 提示同样按 `EscFallsBackToNative()` 生成。
- **font2partial 保留带**：font1 池 84→49 cell（dual 98 slot）；依赖 menu-stale v2 的回收/帧感知 LRU
  保证无串字（复现状态 `slots=98 evict=0`）。

### 1.4 交叉校验

- `work\MERGE_AUDIT.md`：57 文件逐文件哈希矩阵（vs FINAL24 / namefix / name8 / menu-stale v2 / font2partial v3）。
- 只有 8 个文件与 FINAL24 不同：`nameinput.cs`、`win.cs`、`font1atlas.cs`、`f2menu12.cs`、
  `font_service.cs`、`gpu_hw.cs`、`interp.cs`（+ 说明：共 8 个，其余 49 个 same）。

---

## 2. 构建

- `build_cs.ps1 -SelfContained -R2R`（便携 dotnet 8.0.428；home/nuget/logs/tmp 均在本目录）。
- 产物：`bin\sc\dq4pc_nfmerge.exe`，**sha256 `E03741EA…DF1ED7`，165,869,677 B**；日志 `logs\publish_sc_final.log`（0 warning/0 error）。
- 无字体/侧车重编：gpu_ds `EC627534…`、spu `EF7DBC31…`、data 与 FINAL24 相同。
- 构建确定性：同源 clean rebuild 逐字节一致（无-font2 fallback 树 `8160D8F2…` 两次 clean build 相同）。
- 二进制包含四套特性串（校验 `DQ4_F2MENU12`/`headfix=`/`DQ4_NAMEINT_*`/`DQ4_FONT1ATLAS_*`/`nameMode=` 等全部存在）。

## 3. 打包（`bin\cand\`）

- 骨架 = FINAL24 官方包（69 文件）+ 候选 exe + 合并文档 + 4 个输入补丁副本 + 新 `SHA256SUMS.txt`。
- `bin\fallback_pkg\` = 无 font2 的 fallback 候选包（exe = `8160D8F2…`，门禁同样全绿），用于 font2 回退。
- 包自检：SHA256SUMS 全量校验 0 错误；包根 headless smoke exit=0、unimpl=0。

## 4. 门禁明细

完整表格见 `work\FINAL_GATES.md`；证据分布在 `work\cn\`、`work\f2\`、`work\menu\`、`work\jp_final\`、
`work\nameflow\`、`work\nameflow8\`、`work\esc\`、`work\qs_*\`、`work\win24\`、`logs\`、`runs\`。
复跑：`tools\run_gates.ps1 <group>`（组：cn / jp / menu / f2 / nameflow / nameflow8 / esc / qs / win），
以及 `tools\collect_final.py` 汇总。

## 5. 已知限制 / 风险（如实披露）

1. **移民町 8 字真实事件**未用真实存档到达：用 RAM 注入 `[0x800E95E4]=8` + desc+0x48=8 的合成现场验证
   （覆盖层 8 槽/16B 写入/无性别/事件退出 + 原生 8 字兜底），真机需在第 5/6 章事件实测一次。
2. **font2 只切 5 个安全窗口**（主指令/战斗指令/作战/冒险书·标题/教堂服务），道具/装备/咒文等保持 8px（按约定）。
   12px 槽 23 个，实测同帧最大 22 字（教堂）；若后续译文变长需重测。
3. **font1 池从 168→98 slot**（font2 保留带）：依赖 menu-stale 帧感知 LRU；复现场景 `evict=0`，
   CAP 压池 stress 在 font2partial 侧已验证 `evictConf=0`。
4. 窗口 fps 为 13 s 短测（60.0–60.2，drops 0–1，同机有其它 agent 负载）；未做 60 s 性能长稳。
5. DS `--quickstate-test` 退出 AV 为 FINAL21-24 基线既有（检查本身 FAILS=0）。
6. 未在 live `D:\DQ4_PC_CN\` 替换实测（纪律：不改 D/live）；真机确认由 lead/用户执行。

## 6. 部署 / 回退（摘要；完整见 `docs\NAMEFONT_DEPLOY_ROLLBACK.md`）

- 部署（由 lead/用户执行）：备份 D 的 `dq4pc.exe` → 用 `bin\cand\dq4pc.exe`（`E03741EA…`）覆盖；
  `gpu_ds.dll`/`spu_ds.dll`/data/save/textures 不动（若 D 不是 FINAL24 包，则整包 `bin\cand` 复制到新目录）。
- 回退：恢复备份 exe；或 `bin\fallback_pkg\`（无 font2）；运行期开关见 §0 表。

## 7. 交付物

```
build\tmp\namefont-merge\
├─ REPORT.md / docs\NAMEFONT_MERGE_REPORT.md / NAMEFONT_VERIFICATION.md / NAMEFONT_DEPLOY_ROLLBACK.md
├─ bin\cand\              ★ 最终候选包（dq4pc.exe E03741EA / DLL EC627534 / spu EF7DBC31 / data / 启动器 / docs / SHA256SUMS）
├─ bin\fallback_pkg\      ★ 无 font2 整包回退（dq4pc.exe 8160D8F2）
├─ bin\sc\dq4pc_nfmerge.exe  构建原件（= bin\cand\dq4pc.exe）
├─ bin\final\dq4pc.exe / bin\fallback\dq4pc.exe
├─ src\                   最终合并源（57 文件，8 文件变化）
├─ patch\                 4 个输入补丁（含 font2partial v3 冻结补丁）
├─ tools\                 合并/构建/打包/全部门禁/汇总脚本
├─ work\                  MERGE_AUDIT / FINAL_GATES / 全部门禁证据（cn/f2/menu/jp/nameflow/nameflow8/esc/qs/win）
└─ logs\ runs\ states\    控制台日志与私有 state 副本
```

## 8. 复跑命令

```powershell
$W='D:\dq4-kit\dq4-port\pcport\build\tmp\namefont-merge'
# 合并重放（严格 hunk 应用 → src\）
python "$W\tools\apply_patch.py" --patch "$W\patch\namefix_vs_FINAL24.patch" --base "$W\work\base_final24" --out "$W\work\replay_n1"
python "$W\tools\apply_patch.py" --patch "$W\patch\patch_nameinput_mode8_cn.diff" --base "$W\work\base_final24" --out "$W\work\replay_n8"
# 构建（先删 obj/bin\Release 强制 clean）
powershell -File "$W\build_cs.ps1" -SelfContained -R2R -ProjName Dq4Pc.NfMerge.csproj -ExeName dq4pc_nfmerge.exe
# 打包
powershell -File "$W\tools\pack_finalize.ps1" -Exe "$W\bin\sc\dq4pc_nfmerge.exe" -OutDir "$W\bin\cand" -DocsDir "$W\docs" -ReadmeHead "$W\docs\README_HEAD.txt" -Role final
# 门禁（各组）
powershell -File "$W\tools\run_gates.ps1" cn; powershell -File "$W\tools\run_gates.ps1" jp
powershell -File "$W\tools\run_gates.ps1" menu; powershell -File "$W\tools\run_gates.ps1" f2
powershell -File "$W\tools\run_gates.ps1" nameflow; powershell -File "$W\tools\run_gates.ps1" nameflow8
powershell -File "$W\tools\run_gates.ps1" esc; powershell -File "$W\tools\run_gates.ps1" qs
powershell -File "$W\tools\run_gates.ps1" win
python "$W\tools\collect_final.py"
```
