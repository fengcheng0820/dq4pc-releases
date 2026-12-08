# name-center-party：多人队伍 HUD / 战斗状态栏角色名居中修复 · 最终报告

- 角色：subagent `name-center-party`（delegated by `lead`），2026-12-08 10:59 起（Asia/Shanghai）
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\name-center-party\`
  （未改 live `D:\DQ4_PC_CN`、`pcport\src`、`pcport\build\dq4pc.exe`、镜像/BIOS/存档/字库/侧车、其它 agent 目录；
  结束时 live D exe 仍 `819DC04E…`，见 `evidence\source_audit.json`）
- 基座：`build\tmp\final-lite-merge`（源码 `build\src`；包 `bin\final`；exe `819DC04E`）
- **一句话结论**：PASS。多人（2/3/4 人）野外 HUD 与战斗状态栏的角色名按每个成员名字的实际字数居中，
  1/2/3/4 字名中心一致（实测 ≤0.5px，JP ≤1px）；单人 HUD/菜单/状态页/战斗指令窗等全部 0 像素回归；
  CN 5/5、F5/F9、1x/4x、`DQ4_NAMECENTER=0` 回退均通过。

## 0. 交付物

| 路径 | 内容 |
|---|---|
| `bin\cand\dq4pc.exe` | **候选 exe**，sha256 `E3A3BCB56E8DB0D0B71CCA80CF13A602997888B0B2CBF5B59A598A233651B3CD`，166,131,814 B（SC 单文件 .NET8 / R2R） |
| `patch\namecenter_party_vs_819DC04E.patch` | 源码补丁（仅 `src\namecenter.cs`；标准 unified diff，`git apply`/`patch -p1` 可用；本机无 git，已用脚本验证可精确还原候选源码） |
| `build-cand\src\` + `Dq4Pc.NameCenterParty.csproj` | 候选源码树（63 .cs，与基座仅 namecenter.cs 不同） |
| `build-cand\out\dq4pc_merged.exe` | 构建产物（= bin\cand\dq4pc.exe） |
| `build-cand\logs\publish.log` | 构建日志（.NET 8.0.428 portable SDK，SC+R2R） |
| `states\` | 2/3/4 人野外/战斗 savestate + 真实 2 人状态 + 说明（QA 可直接用） |
| `evidence\` | 测量 JSON/CSV/summary.md、A/B diff JSON、截图、source_audit、CN/F5F9 日志 |
| `shots\ev_*.png` | base/cand 对照图（HUD 名字行放大 4x，红框=名字区、绿线=区中心） |
| `tools\` | 全部取证/测量/复跑脚本（见 §7） |

## 1. 根因（多人窗口几何变化，旧判据未覆盖）

旧 namecenter（`name-center-fix`）只识别 **单人 48x64** 状态框（`w==48 && cursor_x==8`），
多人队伍时游戏把状态框改成 **横向多列**，窗口变宽、名字行 cursor x 按列偏移，旧判据不命中 → 名字保持左对齐：

| 队伍人数 n | 野外 HUD 窗口 | 战斗状态栏窗口 | 成员 i 的名字行 cursor x | 名字区宽 |
|---|---|---|---|---|
| 1 | 48x64 @(192,160) | 48x64 @(8,16) | 8 | 32px |
| 2 | **88**x64 @(**152**,160) | **88**x64 @(8,16)（结算阶段 h=**50**） | 8, 48 | 32px |
| 3 | **128**x64 @(**112**,160) | **128**x64 @(8,16)（结算阶段 h=**50**） | 8, 48, 88 | 32px |
| 4 | **168**x64 @(**72**,160) | **168**x64 @(8,16)（结算阶段 h=**50**） | 8, 48, 88, 128 | 32px |

规律：`w = 40n + 8`，野外 `x = 240 - w`（右对齐）、战斗 `x = 8`；常规 `h = 64`，
战斗结算/隐藏等级行阶段 `h = 50`（列位置、名字区不变，仅少显示 Lv 行）。
列 pitch 40 = 32（名字区）+ 8（间隔）。
游戏对每列名字一律左对齐，因此 2 字名比中心偏左 8px、3 字名偏左 4px、4 字名刚好填满 →
用户看到的“主角名长短导致 HUD/战斗栏看起来偏左/偏右”，且队伍人数增加（出现多列）后旧补丁完全失效。

**实测（1x，256x240 内部坐标）**（`evidence/summary.md` §1）：

| 场景 | 人数 | 列 slot | 字数 | base(819DC04E) 偏差 | cand 偏差 |
|---|---|---|---|---|---|
| field | 2 | 0 | 2 | -8.0 | +0.0 |
| field | 2 | 1 | 3 | -4.0 | +0.0 |
| field | 3/4 | 0..3 | 2/3/4/2 | -8/-4/0/-8.5 | 0/0/0/-0.5 |
| battle | 2/3/4 | 0..3 | 2/3/4/2 | -8/-4/0/-8.5 | 0/0/0/-0.5 |

偏差 = 实测 ink 中心 − 名字区中心（名字区中心 = wx + 8 + 40i + 16）。

## 2. 多人窗口 / 队伍数据的定位（取证链）

1. 旧补丁 trace 在 2 人真实状态（QA `cn2_church`）暴露：`[namec-skip] … w=88 h=64 wx=152 wy=160 cx=8`
   与 `cx=48` 两次名字打印（slot0 莱安、slot9 霍伊敏）→ 判据 `w==48` 漏掉。
2. 为了造 3/4 人状态并确认布局上限，用 **临时注入式读监视**（debug-only build，源码不放交付补丁）：
   在 `p.Rd8/16/32` + 解释器 load 快路径挂 `DQ4_READWATCH`，监视 `0x80010C60..0x80010C80`；
   在 2 人状态打开菜单时读到：
   ```
   [rw] pc=0x8007B69C addr=0x80010C70 val=0x2 width=4 ra=0x801104E0 ...
   ```
3. 对 JP 原始 EXE（从 `DQ4_JP.img` LBA24 提取，base 0x80017F00）反汇编：
   - `0x8007B608(context)` = 分发器（jump table `0x8002268C`，context 1..5）；
   - context 2 → `0x8007B690`：`a0 = [0x800C06B8]`（= **0x80010000**），
     读 `[a0+0xC74]`… 各 context 分别按 `[a0+0xC70]/[a0+0xC74]/[a0+0xC78]` 上限统计
     `[a0+0xC10 + i*4]` 非零成员指针数；
   - 野外 HUD 绘制在 **type44 overlay**（ram 指纹匹配 `type44_edf2c7fe…`，base 0x80102448）：
     `0x801104A8` 起循环 `for i<0x8007B608(2)`，`s1=8` 起每列 `+0x28`，用 `0x8007FAF8/0x8008DBFC`
     取成员数据后 `sw s1,0x800FFA3C(cursor x)` 再 `jal 0x8008879C` 打印名字/HP/MP/Lv。
4. 队伍数据结构（注入用，脚本 `tools\make_party_states.py`）：
   - `[0x800C06B8] = 0x80010000`（队伍数据基址）
   - `0x80010C10 + 4i`：成员结构指针（成员结构 = `0x80010598 + slot*0x48`；名字字段 = 结构+0x24 = `0x800105BC + slot*0x48`）
   - `0x80010C70 / C74 / C78`：u32 计数（野外 HUD / 战斗 / 状态 UI 分别读取）；三者同设即为 n 人。
   实测把 n 设 3/4 并填 `0x80010C10` 指针表后，引擎按预期生成 `w=128/168` 窗口与 3/4 列名字行
   （`evidence\states_validation.txt`），因此 3/4 人布局并非推测，而是**实际引擎渲染**。

## 3. 修复实现（`src\namecenter.cs`，唯一改动文件）

最小侵入、只改“名字行的起始 cursor x”，不接管字体/文本/字库/CN-JP 资源，不动其它像素：

1. 挂钩点保持：`0x800885E8`（%s 渲染入口）读 `a0`，命中 `0x800105BC + slot*0x48` 即角色名行；
   打印返回点 `0x80088794` 前恢复 cursor x（行尾/后续布局与基线一致，只移动名字墨迹）。
2. 新增多人窗口判据 `IsMultiMemberHud(w,h,wx,wy,cx)`：
   `h∈{64,50}`，`w∈{88,128,168}` 且 `(w-8)%40==0`，`cx=8+40i (0≤i<n)`，
   窗口原点为野外 `(240-w,160)` 或战斗 `(8,16)`（双门控，避免误伤其它窗口）。
   （h=50 是战斗结算/隐藏等级行阶段的同一状态栏变体：用 4 人队伍注入 `state_bat_ok` 实测得到
   `w=168 h=50 @(8,16) cx=8/48/88/128`，旧候选会 `[namec-skip]`；已纳入。）
3. 位移按**实际排版宽度**：名字区 32px（游戏 advance 8px/字），
   `dx = (32 - 8*chars)/2 = 4*(4-chars)`（1/2/3/4 字 → +12/+8/+4/0）。
   chars 从该成员名字字段（8B 大端 CN/SJIS 双字节，0 结尾）逐个数出 —— 每列、每个成员独立计算，
   没有任何“按人名/固定偏移”的硬编码；实测换 1/2/3/4 字名后 ink 中心不漂（见 §4）。
4. 单人 48x64（含战斗内 48x50 变体）与菜单/状态列表行（w=64/56）分支**原样保留**（行首/函数未改语义），
   战斗指令窗 S2 96x72、敌人列表 128x40、详情卡 88x72 不满足判据 → 零操作。
5. env：`DQ4_NAMECENTER=0` 关闭（与基线同 env 逐像素一致）；`DQ4_NAMECENTER_TRACE=1` 打印识别/位移。

## 4. 验证（1x soft 为主；4x DS 抽查；不做全矩阵）

### 4.1 多成员窗口名字居中（1x，逐帧像素测量）

- 2/3/4 人 × 野外/战斗 6 个合成状态 + 真实 2 人状态：cand ink 中心全部命中名字区中心，偏差 0～-0.5px；
  同场景 base 偏差 -8/-4/0/-8.5（= 缺陷复现）。逐帧 diff 只在名字行 band：
  野外 `y=164..175`、战斗 `y=20..31`；HP/MP/等级/数字列/边框 0 差（`evidence\ab_*.json`）。
- 主角 1/2/3/4 字名（4 人窗口列0）：field 区中心 96 → ink 95.5/96/96/96；battle 32 → 31.5/32/32/32。
- 每人不同字数混排（slot0..3 = 1/2/3/4 字）：每列独立居中，偏差 ≤0.5px。
- EN（全角拉丁 1..4 字）与 JP（4 人窗口，4/4/4/3 字）同样通过（偏差 ≤1px，glyph ink 固有偏差）。
- 真实 2 人存档（QA cn2：莱安 2 字 / 霍伊敏 3 字）：中心 176.0 / 216.0 精确命中。
- **战斗状态栏 h=50 变体**（结算/隐藏等级行阶段，同一窗口 64→50）：4 人队伍注入 `state_bat_ok` 实测
  `w=168 h=50 @(8,16)`，列 cursor 8/48/88/128 不变。base 偏差 -8/-4/0/-8.5 → cand 0/0/0/-0.5；
  2/3 人同样通过（`evidence\summary.md` §1b、`evidence\ab_batok50_p*.json`、`ev_battle_h50_p*.png`）。
  h=50/64 两种高度的战斗状态栏都覆盖。

### 4.2 单人/其它窗口回归（A/B 逐像素）

11 个单成员场景与基座**逐帧 0 像素差**：
`state_town1`（野外）、`townC`（野外菜单）、`qa_battlecmd`（战斗指令窗+48x64 状态栏）、
`state_bat_ok`（战斗 48x50 变体）、`state_s01b`（教会对话）、`title_game_cn`（标题）、
主角 1/2/3/4 字名单人状态 ×4、JP 模式单人 field。
菜单选人窗（64x40）与强度页左列表（56x56）用旧菜单状态 A/B：0 像素差（本候选未改该分支）。
4 人状态导航到强度页：状态页帧与基座 0 差，仅 HUD 名字行帧按预期变化。

### 4.3 4x（DS res4/scanout4）

4 人野外/战斗：差异 bbox 分别为 `[320,656,892,700]`、`[64,80,636,124]`（恰为 1x 名字行 band ×4）；
单人 4x `state_town1` 0 差；4x 测量 ink 中心 ÷4 得 96/136/176/215.5 与 32/72/112/151.5（与 1x 一致）。

### 4.4 CN 验收 / F5F9 / 回退

- **CN 5/5**：复用 p0-qa-merge `run_cn_accept.ps1`（拷入本目录 tools，输出全在本目录），
  候选 exe + final-lite 同款 CN flags：`RESULT: PASS (5/5 scenes passed)`；
  cnfont/cntext 统计与 final-lite 基线完全一致（lookupCn/decodeCn/cntext hits/misses 全同，1860 glyphs），
  97 张场景截图与 final-lite 基线**逐像素 0 差**（`evidence\cn_accept_console.txt`）。
- **F5/F9**：`--quickstate-test 3` → `[quickstate-test] FAILS=0`（base/cand 同；`evidence\f5f9_quickstate_test.txt`）。
- **`DQ4_NAMECENTER=0` 回退**：候选 env=0 vs 基座 env=0，在 4 人野外/4 人战斗/单人野外 3 例上逐帧 0 差。

### 4.5 源码/边界

- 63 个 .cs 中仅 `namecenter.cs` 修改（`evidence\source_audit.json`），其余逐字节相同；无数据文件改动。
- live `D:\DQ4_PC_CN\dq4pc.exe` 仍为 819DC04E（只读运行 live 的游戏数据/镜像，未写 live）。
- 未部署 D、未实机人工试玩、未跑 8x/FPS/全场景大矩阵。

## 5. 复现（命令样例）

```powershell
$W='D:\dq4-kit\dq4-port\pcport\build\tmp\name-center-party'
$PKG='D:\dq4-kit\dq4-port\pcport\build\tmp\final-lite-merge\bin\final'
$EXE="$W\bin\cand\dq4pc.exe"

# 4 人野外 HUD（按 ○ 开菜单触发 HUD 重绘）
& $W\tools\run.ps1 -Tag demo_field4 -State "$W\states\syn_p4_field.bin" -Frames 100 -Every 20 `
  -Presses '20:13:8' -Card "$W\states\card_blank.mcr" -Soft -TraceName -Exe $EXE
# 4 人战斗状态栏
& $W\tools\run.ps1 -Tag demo_battle4 -State "$W\states\syn_p4_battle.bin" -Frames 100 -Every 20 `
  -Card "$W\states\card_blank.mcr" -Soft -TraceName -Exe $EXE

# 测量（输出每列名字区中心 vs ink 中心）
python tools\analyze_multi.py out.json "$W\work\run\demo_field4" "$W\work\run\demo_battle4"

# A/B（基座 exe 为 run.ps1 默认 Exe）
& $W\tools\run.ps1 -Tag demo_base -State ...（同 state/按键，不传 -Exe）
python tools\compare_ab.py "$W\work\run\demo_base" "$W\work\run\demo_field4"

# 造 2/3/4 人状态
python tools\make_party_states.py --base "$W\states\base_p1_battlecmd.bin" `
  --out "$W\work\states\my_p4.bin" --n 4 --slots 0,1,2,3
```

CN 5/5：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_cn_accept.ps1 -Exe bin\cand\dq4pc.exe `
  -CnFlags '--cntext "<final包>\data\cntext\cntext_inject.bin" --cnfont-styles --fontdb "<final包>\data\fontdb\fontdb_font2.bin" --gpu-ds-filter nearest --gpu-ds-sprite-filter nearest --scale-filter nearest' `
  -WorkDir "$W\work\cn\1x_soft\run" -ShotRoot "$W\work\cn\1x_soft\shots" -LogRoot "$W\work\cn\1x_soft\logs"
```

## 6. 回退

| 方式 | 做法 |
|---|---|
| 运行期整体关闭 | 启动前 `set DQ4_NAMECENTER=0`（与基座同 env 逐像素一致） |
| 整包回退 | 用基座 exe `build\tmp\final-lite-merge\bin\final\dq4pc.exe`（819DC04E）覆盖；data/dll 无需动 |
| 源码回退 | 反向应用 `patch\namecenter_party_vs_819DC04E.patch`（`patch -R -p1` / 删除 namecenter 新分支） |

## 7. 证据 / 工具索引（本目录）

| 路径 | 说明 |
|---|---|
| `evidence\summary.md` / `summary.csv` | 全部测量（窗口几何、base/cand ink 偏差、1-4 字、EN/JP、混排、真实 2 人） |
| `evidence\analysis_*.json` | 每场景每列测量原始数据 |
| `evidence\ab_*.json` | base vs cand 逐帧 diff（多成员 6 例、战斗状态栏 h=50 变体、真实 2 人、单人回归 11 例、4x、状态页导航） |
| `evidence\source_audit.json` | 源码差异审计 + base/cand/live exe sha |
| `evidence\cn_accept_console.txt`、`f5f9_quickstate_test.txt`、`states_validation.txt` | 验收/自测日志 |
| `evidence\ev_*.png` | base/cand 对照（名字行 4x，红框名字区、绿线区中心；含 4 列野外/战斗、h=50 变体、真实 2 人、4x DS 图） |
| `tools\` | `run.ps1`、`analyze_multi.py`、`make_party_states.py`、`make_summary.py`、`compare_ab.py`、`compose_evidence.py`、`source_audit.py`、`run_cn_accept.ps1`、`extract_exe.py`、`mips_scan.py`、`state_patch.py` 等 |
| `work\` | 全部原始 run（log/shots/stdout）、中间 state、debug 构建（`build-instr`，仅取证用，不属交付） |

## 8. 限制

- 3/4 人状态是**注入队伍数据**得到（游戏上限 4 人），不是剧情自然多成员存档；真实 2 人存档已验证。
  注入方法、地址、脚本全部保留（§2、`tools\make_party_states.py`、`states\README.md`），QA 可复现。
- 未覆盖 5+ 人（游戏不存在）、未覆盖“客串/临时队员”特殊 UI（未发现不同窗口）。
- 名字按游戏实际排版宽度（8px/字 + 名字区 32px）居中；CN/EN/JP ink 中心残差 ≤1px 来自字形墨迹本身，
  非布局偏移（换字数不漂移）。
- 强度页左列表左对齐例外不在本候选范围（status-list-align 线），本候选未触碰其判据分支，最终合并正交。
- 未做 8x/FPS/长时/全场景矩阵；未实机人工验证。
