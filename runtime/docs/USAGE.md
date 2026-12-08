# DQ4 PC 汉化重译版 · 使用说明（FINAL P0）

**版本：FINAL P0 候选**（基线 = FINAL M2+M3+M4 + textfix-merge 文本修复）·
日版原盘 SLPM-86916 · 运行期中文注入（不使用中文镜像）· 2026-12-07

> 当前 exe 基线：`5E7305820AC7DCADAC13CF20268A9321236C6E34EAFFC54FDFC9BBC4245C2BE3`
> （166,008,934 B，textfix-merge）。P0 合并后的最终哈希见 `docs/P0_RELEASE_NOTES.md`
> 的 `VERSION_HASH` 块与包内 `docs/SHA256SUMS.txt`。本文档所有行为描述均以当前
> 运行包内 `dq4pc.exe` 实测为准（2026-12-07，`--settings-info --no-config` +
> `--panel-selftest` + `--name-input-shot` 复验）。

把 PS1 版《ドラゴンクエストIV 導かれし者たち》（日版 SLPM-86916）静态重编译成原生
Windows 可执行程序，配套自研 PS1 运行时（CPU 重编译 + 解释器、GPU 软件/OpenGL/
DuckStation 三后端、GTE、CD-ROM、SPU、手柄、双记忆卡、定时器、DMA、中断、MDEC）。
**不需要模拟器。**

---

## 0. 三个概念先说清

1. **日版原盘 + 运行期中文注入**：`--cn` 时把译文注入游戏文本读取路径，未命中走日文；
   日文模式零影响。全包只有一个 `dq4pc.exe`，CN/JP 只差启动参数与 F8 切换。
2. **两组存档互不替代**：记忆卡 `.mcr`（游戏内教会/冒险之书）与即时存档
   `save\states\slotN.bin`（F5/F9 整机快照）；后者与镜像/模式绑定，禁止混用。
3. **F10 默认开**：本版起按 F10 直接打开设置面板（`[ui] panel_key_f10=1` 是默认值）；
   原生菜单入口同时保留。旧版文档中「F10 默认关」的说法已过时。

---

## 1. 快速开始

### 1.1 运行条件

- Windows 10/11 x64；自带 .NET 8 运行时（单文件 exe，无需安装 .NET）。
- 必需文件：`dq4pc.exe`、`game\Scph1001.bin`（512KB PS1 BIOS）、
  `game\DQ4_JP.img`（日版原盘镜像，SLPM-86916）、`data\fontdb\fontdb_font2.bin`、
  `data\cntext\cntext_inject.bin`。
- 强烈建议保留：`gpu_ds.dll`、`spu_ds.dll`、`System.Text.Encoding.CodePages.dll`
  （与 exe 同目录）、`data\fontdb\font1_8x14.bin`、`data\nameinput\`、`textures\`、
  `save\states\title_game_{cn,jp}.bin`、`save\states\boot_game_{cn,jp}.bin`。

### 1.2 启动

双击 `play_cn.cmd`（默认 GL 渲染 1x + CN 模式 + 双卡）。
`-dry-run` 只打印命令行，`-nopause` 退出前不暂停（脚本用）。

首次启动：
- 有 `save\states\boot_game_cn.bin` 时走快速启动（约 40 秒内进标题）；
- 没有则走完整真 BIOS 引导（SONY/PS → 版权 → 标题，约 1 分钟）。
- 退出请点窗口 X（ESC 在游戏内不再退出；见 §3）。

### 1.3 包布局（相对根目录）

```
dq4pc.exe / gpu_ds.dll / spu_ds.dll / System.Text.Encoding.CodePages.dll
_dq4env.cmd                 共用环境（BIOS/镜像/双卡/单实例探测）
play_cn*.cmd                根启动器（见 §2）
advanced\                   进阶/对照启动器
game\Scph1001.bin, DQ4_JP.img
data\cntext\                中文文本侧车（cntext_inject.bin）+ 历史备份
data\fontdb\                fontdb_font2.bin / font1_8x14.bin / fontdb_extras.bin
data\nameinput\             中文取名数据（拼音表/禁用名/字模）
textures\SLPM-86916\        纹理替换包目录（默认空）
save\                       记忆卡 / 即时存档 / 设置（升级不覆盖）
docs\                       说明与报告
screenshots\                F2 截图输出（首次截图自动创建）
```

---

## 2. 启动器一览

### 2.1 根目录（推荐）

| 启动器 | 渲染/输出 | 说明 |
|---|---|---|
| `play_cn.cmd` | GL(OpenGL) 1x | **默认推荐**：原生 256×240/320×240 输出，60fps，双卡，CN |
| `play_cn_ds.cmd` | DuckStation 1x | DS 核心 1x 原生输出（与 GL 观感略有差异） |
| `play_cn_quality.cmd` | DuckStation 真 4x | 1024×960 / 1280×960；F2 保存 4x PNG |
| `play_cn_8x.cmd` | DuckStation 真 8x | 2048×1920 / 2560×1920；零拷贝直呈（失败自动回退） |

`_dq4env.cmd` 统一解析：根目录 `game\` 优先，其次开发树路径；支持环境变量覆盖：
`DQ4_ROOT` / `DQ4_BIOS` / `DQ4_IMAGE` / `DQ4_CARD` / `DQ4_CARD2` / `DQ4_SPU_DLL` /
`DQ4_SPU_COMPAT`。带单实例保护（再双击会激活已有窗口；`DQ4_ALLOW_MULTI=1` 可跳过）。

### 2.2 advanced\（进阶/对照；按需使用）

| 启动器 | 用途 |
|---|---|
| `play_cn_soft.cmd` | 软件渲染（最高兼容性，不需要 GPU/DLL） |
| `play_cn_legacy_spu.cmd` | GL 1x + legacy C# SPU（回 FINAL17 音色） |
| `play_cn_pgxp.cmd` | DS 4x + PGXP（模拟器观感 A/B；默认关） |
| `play_cn_fmv.cmd` / `play_cn_fmv8x.cmd` | 24bit FMV/480i 显示层放大（4x/8x） |
| `play_cn_fmv_hires2.cmd` / `play_cn_fmv_hires4.cmd` | FMV 真 2x/4x MDEC 解码（opt-in） |
| `play_cn_textures.cmd` / `play_cn_texpost.cmd` | 纹理替换 / 纹理+锐化+2x present（opt-in，默认关） |
| `play_cn_postfx_sharpen.cmd` | 显示链锐化后处理（opt-in） |
| `play_cn_lowend.cmd` | 低端自适应：4x 起步，4x→2x→1x 自动降档 |
| `play_cn_8x_async.cmd` / `play_cn_8x_cpu.cmd` | 8x 零拷贝不可用时的 CPU 回读 fallback |
| `play_cn_quality_ab_box.cmd` / `play_cn_quality_ur_off.cmd` | 4x 回读路径 A/B 对照 |
| `play_cn_framework.cmd` | 旧 .NET Framework 版 `dq4pc_framework.exe` fallback（功能较少） |
| `play_cn_43control.cmd` | 4:3 对照/回退（不启用 wide） |
| `play_cn_wide1x/4x/6x.cmd`、`play_cn_wide4x_zc/wide6x_zc.cmd`、`play_cn_widebattle_1x/4x.cmd` | **宽屏 16:9 实验启动器；按用户指令暂停（保留、不推荐、不验收）** |

> wide/16:9 暂停说明见 §8.4。`play_cn_43control.cmd` 用于从 wide 对照回 4:3。

---

## 3. 热键与手柄

### 3.1 PC 热键（窗口模式）

| 键 | 功能 |
|---|---|
| **F2** | 截图 PNG → `screenshots\dq4_<yyyyMMdd_HHmmss_fff>.png`（取名覆盖层打开时保存合成帧） |
| **F3** | 快进开关（默认 x4；`ff_hold=1` 时改为按住生效；面板「游戏→快进方式」可改） |
| **F4** | 暂停 / 继续 |
| **F5** | 即时存档到当前槽 → `save\states\slotN.bin`（转场/读盘中拒绝并提示） |
| **F6** | 恢复正常速度（解除快进/暂停，兜底用） |
| **F7** | 切换即时存档槽 0→1→…→9（写回 INI） |
| **F8** | 运行期中日文切换（CN 资源已加载时；当前消息保持原语言，下一句起生效） |
| **Ctrl+F8** | 旧 displayfx 预设循环（输出过滤/画面放置方式，不裁游戏内容） |
| **F9** | 从当前槽读取即时存档（坏档自动回退 `.prev`） |
| **F10** | 打开设置面板 —— **默认开**（`[ui] panel_key_f10=0` 显式关闭时无效） |
| **F11 / Alt+Enter** | 全屏切换（无边框窗口，非独占） |
| **F12** | 重载纹理替换包 + 后处理（启用纹理替换/后处理时） |
| **ESC** | 面板/取名覆盖层内逐层返回；**游戏内不再退出**（退出点窗口 X） |

注意：
- **F1 窗口缩放在本版已移除**（用户要求）；窗口大小请用设置面板「显示→窗口缩放」。
- HUD 底部常驻提示：`F2 Shot F3 Fast F4 Pause F5 Save F7 Slot F9 Load F11 Full` /
  `F10 Settings / game menu (close with X)`。
- F8 只在 CN 资源已加载（启动带 `--cn`）时可用；纯 JP 启动会提示资源未加载。
- 取名覆盖层打开时 F2 保存合成帧，其余游戏热键按覆盖层状态机处理。

### 3.2 手柄（XInput）

十字/左摇杆 = 方向；A = ×（取消/调查）、B = ○（确认/对话/指令菜单）、X = □、Y = △；
LB/RB = L1/R1；LT/RT = L2/R2；Start = Start、Back = Select（左摇杆死区 8000）。
手柄未连接时静默降级键盘。
设置面板内：十字/左摇杆 = 方向、A/Start = 决定、B/Select = 返回（ESC）。

---

## 4. 设置面板

### 4.1 入口

- **F10（默认可用）**：本版起默认开启，直接呼出；旧 INI 里 `panel_key_f10=0` 时仍关。
- **原生菜单入口**：游戏内菜单「さくせん」→ 子菜单第 5 项
  （JP 显示「せっていをかえる」/ CN 显示「更改设定」）→ 按 ○。

面板打开时游戏暂停、按键不传给游戏。面板 = DQ 原生菜单风格：左侧分类窗（12×13）
+ 右侧选项窗（8×14）；↑↓ 选择、←→ 调整（分类窗 ←→ 切页）、Enter 决定、
ESC 逐层返回；手柄十字/左摇杆 + A/B 同样可用。

### 4.2 六个分类页

| 页 | 内容 |
|---|---|
| **显示** | 窗口缩放 (x1–x4)、全屏 (开/关)、帧率上限 (60/120/不限)、HUD 显示、FPS 显示 |
| **画面** | 渲染器 (软件/GPU/自动)、GPU 过滤 (最近邻/双线性)、GPU 抖动、宽屏 16:9、PGXP (关/开/开+裁剪) |
| **声音** | 主音量 (0–100%)、静音 |
| **操作** | 14 项键位重映射（页内滚动）：↑↓←→、○×△□、Start、Select、L1/R1/L2/R2；Enter 进入捕获，ESC 取消；F1–F12/ESC 等系统热键保留不可绑；冲突提示并拒绝 |
| **游戏** | 快进倍率 (x1/x2/x4/x8)、快进方式 (切换/按住)、即时存档槽 (0–9)、立即存档 (F5)、读取存档 (F9)、退出自动存档 (开/关)、语言 (中文/日文)、恢复默认 |
| **作弊** | 金钱 (关闭/MAX/x2/x4/x8)、经验 (同)、不遇敌、掉落 100%、全部关闭 |

### 4.3 改动确认

- 打开面板时取一次设置快照；改动先即时预览生效、标记 dirty、**不立即写盘**。
- 关闭面板时若有改动：弹「保存更改？」是 / 否 / 取消。
  是 = 提交写盘；否 = 回滚到打开面板时快照（含键位/缩放/全屏/音量/画面/作弊）；
  取消 = 留在面板。
- 动作项（立即存档、读取存档、恢复默认、全部关闭作弊、重载纹理）各有独立确认框。
- 设置大多即时生效；渲染器 / SPU 后端 / 音频输出 / 缓冲深度等少数项重启生效。

### 4.4 配置文件 `save\dq4pc.ini`

- 手写 INI（UTF-8，无第三方依赖），`[general] version=1` 为必需。
- 缺失 = 全部默认；损坏 = 自动备份 `dq4pc.ini.bak` 后回退默认；删除 = 恢复默认。
- 加载：窗口模式默认读；headless 默认不读（`--config <file>` 强制读，
  `--no-config` 强制默认且不读不写）。
- 写回：关闭设置面板提交 / 关闭窗口时原子写（先 `.tmp` 再替换）。
- 查看当前生效值：`dq4pc.exe --settings-info`（打印配置路径 + 生成的 INI 文本）。
- 设置面板字模已内嵌 exe，`[ui] font=` 为兼容保留字段，当前不参与渲染。

---

## 5. INI 字段表（当前默认值）

`;` 或 `#` 开头为注释，键名大小写不敏感。以下为 `--settings-info --no-config`
实测生成的默认文件（2026-12-07）：

```ini
; dq4pc settings (auto-generated; delete to reset defaults)
[general]
version=1
language=jp

[display]
scale=3
fullscreen=0
fps_limit=60

[audio]
master=100
mute=0
buffer_ms=100
output=thread
buffers=3
spu=native

[ui]
hud=1
fps=1
panel_key_f10=1
font=assets\zpix.ttf

[control]
select=Back,Space
start=Enter
up=Up,W
right=Right,D
down=Down,S
left=Left,A
l2=LShiftKey,D1,NumPad1
r2=RShiftKey,D2,NumPad2
l1=Q,U
r1=E,O
triangle=V,I
circle=X,K
cross=Z,J
square=C,L

[game]
ff_multiplier=4
ff_hold=0
quick_slot=0
autosave_exit=0
fast_boot=1
skip_logo=1

[cheats]
money=off
exp=off
no_encounter=0
drop_100=0

[graphics]
renderer=auto
gpu_filter=nearest
gpu_dither=1
wide16x9=0
pgxp=off
out_filter=nearest
sharpen=0.0
gamma=1.0
scanlines=0
integer_scale=0
aspect=fit
hud_renderer=0
bt_capfix=1
zerocopy=1
```

| 段 | 键 | 取值 / 默认 | 说明 |
|---|---|---|---|
| `[general]` | `version` | `1`（必需） | 配置版本；缺失/不为 1 = 损坏 → 备份 `.bak` + 回退默认 |
| | `language` | `jp` / `cn`（默认 `jp`） | **用户语言偏好（生效）**：启动优先级 `--lang`（本次运行）> 本项 > 无偏好时 `--cn`=中文。F8/设置面板「游戏」页「语言」切换后写回本项；`--cn` 不再覆盖本项（p0-lang-persist） |
| `[display]` | `scale` | 1–4（默认 3） | 窗口整数倍缩放（F1 已移除，用面板调整） |
| | `fullscreen` | 0/1（默认 0） | 全屏（F11 / Alt+Enter 同源；无边框窗口） |
| | `fps_limit` | 60 / 120 / 0（默认 60） | 帧率上限；0 = 不限；其它值忽略 |
| `[audio]` | `master` | 0–100（默认 100） | 主音量（窗口实时输出；`--wav` 导出电平不受影响） |
| | `mute` | 0/1（默认 0） | 静音 |
| | `buffer_ms` | 20–500（默认 100） | 音频缓冲高水位（真生效：`[audio] buffer_ms=… -> ringMs=…`） |
| | `output` | `thread` / `legacy`（默认 `thread`） | 音频输出路径；legacy = 旧输出级（重启生效） |
| | `buffers` | 1–4（默认 3） | 设备队列深度 ×2048 帧；默认 3 ≈139ms（重启生效） |
| | `spu` | `native` / `legacy`（默认 `native`） | SPU 后端；legacy = C# SPU / FINAL17 音色（重启生效） |
| `[ui]` | `hud` | 0/1（默认 1） | 状态行 HUD 开关（半即时，无需重启） |
| | `fps` | 0/1（默认 1） | HUD 中 FPS 显示开关 |
| | `panel_key_f10` | 0/1（**默认 1 = 开**） | 允许 F10 打开设置面板；旧文档写默认 0 是过时信息 |
| | `font` | 路径（默认 `assets\zpix.ttf`） | 兼容保留：面板字模已内嵌，此项不参与渲染（写回仍生成该行） |
| `[control]` | `select` `start` `up` `right` `down` `left` `l2` `r2` `l1` `r1` `triangle` `circle` `cross` `square` | 逗号分隔 .NET Keys 名 | 每动作可多键；空值 = 取消绑定；与其它动作冲突时本行该键被忽略（先到先得；面板重映射遇冲突提示并拒绝） |
| `[game]` | `ff_multiplier` | 1/2/4/8（默认 4） | 快进倍率 |
| | `ff_hold` | 0/1（默认 0） | 0 = F3 切换式；1 = 按住 F3 才快进 |
| | `quick_slot` | 0–9（默认 0） | F5/F9 使用的即时存档槽（F7 循环切换） |
| | `autosave_exit` | 0/1（默认 0） | 关窗时自动整机存档到 `save\states\autosave.bin`（不碰记忆卡；转场窗口跳过） |
| | `fast_boot` | 0/1（默认 1） | 窗口模式快速启动（优先加载启动快照） |
| | `skip_logo` | 0/1（默认 = fast_boot） | 兼容旧键，与 `fast_boot` 同值 |
| `[cheats]` | `money` / `exp` | off/MAX/x2/x4/x8（默认 off） | 金手指（headless 不读配置） |
| | `no_encounter` / `drop_100` | 0/1（默认 0） | 不遇敌 / 掉落 100% |
| `[graphics]` | `renderer` | auto/soft/gpu/ds（默认 auto） | 启动渲染器偏好；CLI 优先；重启生效 |
| | `gpu_filter` | nearest/linear（默认 nearest） | GPU 输出过滤 |
| | `gpu_dither` | 0/1（默认 1） | GPU 抖动（默认开 = 原版观感） |
| | `wide16x9` | 0/1（默认 0） | 宽屏 16:9 实验项；仅软件路径；**本轮暂停，默认关** |
| | `pgxp` | off/on/smooth/cull（默认 off） | PGXP 预设；另有 `pgxp_*` 细项（显式配置时才写回） |
| | `out_filter` | nearest/linear/bicubic（默认 nearest） | 输出层过滤 |
| | `sharpen` / `gamma` / `scanlines` / `integer_scale` / `aspect` | 默认 0.0 / 1.0 / 0 / 0 / fit | 显示增强（默认 = 原版观感） |
| | `hud_renderer` | 0/1（默认 0） | HUD 小字渲染器标识 |
| | `bt_capfix` | 0/1（默认 1） | 战斗转场 look-ahead cap 修复（重启生效） |
| | `zerocopy` | 0/1（默认 1） | 8x/wide 零拷贝直呈（重启生效；4x 默认不走） |
| `[texpost]` | `tex_*` / `postfx_*` | 默认全关（`tex_cn_guard=1`） | 纹理替换/后处理；显式配置过才写回；F12 重载 |

---

## 6. 即时存档与记忆卡


### 语言（中文 / 日文）

- 启动语言优先级：`--lang cn|jp`（只覆盖本次运行、不写回 INI） > INI `[general] language=`
  （用户偏好） > 无偏好时沿用旧语义（`--cn` = 中文，否则日文）。
- 启动器 `play_cn*.cmd` 的默认中文不受影响：首次运行（无 INI / INI 无 `language=`）仍是中文。
- 运行时 F8 切换（或设置面板「游戏」页「语言」行）；这是显式用户选择，关闭面板/退出时会把
  最终语言写回 INI `language=`，下次启动按它进入。
- `--lang` 是一次性覆盖：本次运行生效、不写回 INI；若本次又用 F8/面板切换过，以最后一次切换为准。
- F9 / `--load-state` 读档按存档 meta 中的语言临时切换运行模式，但不会改写 INI 偏好；
  下次启动仍按 INI 偏好。
- 非法 `language=` 值（非 cn/jp）会被忽略并告警，启动退回默认/`--cn` 语义。
### 6.1 记忆卡（游戏内正式存档）

- 双卡：1 号 `save\dq4_cn.mcr`、2 号 `save\dq4_cn2.mcr`（首次运行自动创建空白格式化卡）。
- 标准 PS1 `.mcr`，可与模拟器互换；游戏内教会/冒险之书存档写这里。
- 记录卡文件请自行备份；升级/回退不覆盖 `save\`。

### 6.2 即时存档（F5 / F9 / F7）

- **F5** = 立即存档到当前槽；**F9** = 从当前槽读档；**F7** = 槽位 0→…→9 循环
  （也可在面板「游戏」页选）。当前槽写回 INI。
- 文件：`save\states\slot0.bin … slot9.bin`（含 RAM/寄存器，约 4.4–6 MB，秒级存读）；
  **不碰记忆卡**。槽空读档会提示。
- 保护（p0-f5guard）：转场/读盘/画面切换/换图窗口拒绝保存（`[quick] save slot N refused`）；
  写入先 `.tmp` 校验，旧档轮换成 `.prev`；F9 读到损坏槽自动回退 `.prev`。
- 可选退出自动存档：`[game] autosave_exit=1` 时关窗写 `save\states\autosave.bin`
  （同一保护判定；转场窗口静默跳过，日志 `[state] autosave on exit skipped`）。
- 命令行整机存档：`--save-state <文件>` / `--load-state <文件>` /
  `--save-state-frame N` / `--state-info <文件>`（与 F5/F9 同格式）。
- **不要跨镜像/跨 CN-JP 模式加载即时存档**（内含镜像路径与整机 RAM，会画面错乱）。

### 6.3 标题/启动快照（必须随包）

- `save\states\title_game_cn.bin` / `title_game_jp.bin`：取名字取消/空名时同进程读入
  回标题菜单（不重启、不写卡、不建冒险书）。缺失时降级为 boot 快照（重放开场）。
- `save\states\boot_game_cn.bin` / `boot_game_jp.bin`：快速启动快照（约 f3501 标题首帧）。
  缺失时优雅降级为完整 BIOS 引导（约 1 分钟）。
- 这两个快照与包内数据一起校验；升级时不要删除。

---

## 7. 中文、字形与取名

### 7.1 文本注入

- `data\cntext\cntext_inject.bin`：17,981 条 / 950 块（v160 + 文本修复；cmap 2,867）。
- 根目录 `uitranslate.bin`：18 条直印静态串（战斗速度窗「快/慢」「消息速度」等）。
- 运行时 hook 游戏文本读取路径；未命中/未翻译记录走日文——日文模式零影响。
- 战斗 miss 12 次（非日文，测试字符表相关）；未接入 0x0482 块仍有 2 行日文
  （可达性未验证）；其余场景 miss=0。

### 7.2 字形分工

| 位置 | 字形 |
|---|---|
| 宽窗对话/消息 | 原生 13px（font2 12×13 数据） |
| 一级指令菜单 | 12×13（font1 图集，`DQ4_F2MENU12=0` 可退回 8×14） |
| 列表类窗口（道具/装备/冒险之书等） | 8×14 |
| 战斗消息/菜单小字 | 8×14（优先 `font1_8x14.bin` 优化字模，缺失逐字回退旧压字） |
| 设置面板 | 分类 12×13、选项 8×14（字模内嵌） |

### 7.3 中文取名（CN 模式）

- CN 模式下游戏内取名默认使用**中文拼音覆盖层**（`--name-input-native auto`）：
  键盘/手柄自动切换；26 字母网格 + 候选行；4 字主角名、8 字城镇名；官方名/禁用名/重名校验。
- Tab 或 F7 切语言（覆盖层内）；ESC 关闭覆盖层回原生假名输入；空名/取消走
  「同进程回标题」；名字以端口中文码写入。
- `--name-input-native off` 全局关闭覆盖层（回原生假名）。
- JP 模式为原生假名输入；CN 写的名字在 JP 模式下可能显示异常，建议 CN/JP 分卡。
- 离线调试入口（不进游戏）：`--name-input-shot <dir>`（36 状态截图 + 自检 PASS=177）、
  `--name-input-test`（窗口交互预览）。

---

## 8. 画面、渲染与宽屏

### 8.1 渲染器

- 默认 `renderer=auto`：检测到 OpenGL 3.3 用 GPU，否则软件。
- CLI：`--renderer auto|soft|gpu|ds`、`--gpu-hw`（=GL）、`--gpu-soft`、
  `--gpu-ds`（DuckStation `gpu_ds.dll`，加载失败自动回退）。
- 面板「画面→渲染器」切换（重启生效）；CLI 指定的渲染器在面板中只读灰显。

### 8.2 分辨率与输出

- GL/软件路径 1x 原生（256×240 / 320×240）；GL 4x/8x 为 1x 最近邻放大（架构既有）。
- DS 路径支持真 Nx 扫描输出：`--gpu-ds-res N`、`--gpu-ds-scanout N`（1–8；
  cap 2560×1920）。4x = 1024×960 / 1280×960；8x = 2048×1920 / 2560×1920。
- F2 截图保存当前输出尺寸 PNG。
- 游戏内画面设置：`--gpu-ds-filter/--gpu-ds-sprite-filter/--gpu-ds-dither`
  （默认 = 原行为；非 wide 启动器统一 `--gpu-ds-dither psx`）。

### 8.3 displayfx（输出层）

默认全关（原版观感）。Ctrl+F8 循环预设（过滤/画面放置方式）；CLI：
`--scale-filter nearest|linear|bicubic`、`--aspect fit|stretch`、`--crop`、
`--scale-integer`、`--sharpen N`、`--gamma N`、`--scanlines`。
这是「画面怎么放进窗口」，不是宽屏扩屏，也不裁游戏内容。

### 8.4 宽屏 / 16:9：暂停（用户指令）★

- **自 M2+M3 起，wide/16:9 全部暂停：不新增、不修、不测试、不作为验收门禁。**
- 现有 wide 启动器（`advanced\play_cn_wide*.cmd`、`play_cn_widebattle_*.cmd`）
  保留原样（原 `truecolor` 设置未动），但**不属于推荐路径**，本轮不保证行为。
- 设置面板「宽屏 16:9」仅软件渲染路径可用，默认关；非软件路径灰显。
- 已知边界：户外 field 可横向扩展；室内/战斗/教会/标题/FMV 自动回退 4:3；
  真宽屏需要帧缓冲页重映射（未做）；wide 帧仍走 CPU 回读回退（日志可查）。
- P0 合并不含任何 wide 代码/数据/启动器改动；需要 4:3 对照用
  `advanced\play_cn_43control.cmd`。

---

## 9. 音频

- SPU 默认 native（`spu_ds.dll`；DuckStation 派生，音色更接近真机）。
  `--spu-compat` / `DQ4_SPU_COMPAT=1` / `advanced\play_cn_legacy_spu.cmd` → legacy C# SPU。
- 输出默认 thread（独立输出线程 + 3×2048 预填 ≈139ms；总量 EMA 重采样反馈）。
  `DQ4_AUDIO_OUTPUT=legacy` 回旧输出级；`DQ4_AUDIO_BUFFERS=1..4` 调队列深度。
- 诊断：关闭窗口时 `save\audio_diag.txt` 的 `output:` 行与日志 `[audio] audiofix stats:`；
  设备断开自动重开（watchdog），`deviceIdle=0ms` 为健康。
- 无 CD-DA/XA 音轨（本作无 CD 音轨）；混响未运算（干声）。
- 已知：F9 读档后 1 次瞬态 click（与 M2 基线相同）；USB/蓝牙/声卡热切换未真机覆盖。

---

## 10. 命令行（常用）

```
dq4pc.exe [参数]

运行：
  --bios <bios.bin>         真 BIOS（512KB）
  --image <image>           光盘镜像（.bin/.img；2352 raw 或 2048 均可）
  --window                  窗口交互模式（默认无头跑 N 帧后退出）
  --frames N / --cycles N   运行帧/周期数
  --memcard <card.mcr>      1 号记忆卡（不存在则创建空白卡）
  --memcard2 <card.mcr>     2 号记忆卡
  --spu-compat / --spu-native   强制 legacy / native SPU
  --renderer auto|soft|gpu|ds   渲染器
  --gpu-hw / --gpu-soft      OpenGL / 软件
  --gpu-ds [--gpu-ds-dll <dll>]  DuckStation GPU 核心
  --gpu-ds-res N / --gpu-ds-scanout N      DS 内部分辨率/真 Nx 输出（1–8）
  --gpu-ds-filter / --gpu-ds-sprite-filter / --gpu-ds-dither    DS 纹理过滤/抖动
  --spu-* / --audio-device / --audio-devices / --audio-test     音频

中文：
  --cn                      中文模式（文本注入 + 扩展字库 + 窄窗补丁）
  --cntext <file>           文本侧车；--fontdb <file> 扩展字库；
  --cnfont / --cnfont-styles / --fontdb-extras / --fontdb-info

配置 / 自检：
  --config <file> / --no-config / --settings-info
  --panel-selftest          设置/面板自检（期望 PASS=172 FAIL=0）
  --panel-open / --panel-shot / --panel-shot-all / --panel-page 等（测试用）
  --quickstate-test <槽>    F5/F9 往返自检（期望 FAILS=0）
  --name-input-shot <dir>   取名原型离屏自检（期望 PASS=177 FAIL=0）
  --name-input-test         取名原型窗口交互预览
  --name-input-native auto|on|off   游戏内中文取名覆盖层

存档 / 调试：
  --save-state <f> / --load-state <f> / --save-state-frame N / --state-info <f>
  --fast-boot / --no-fast-boot / --boot-state <f> / --make-boot-state <f>
  --wide16x9（实验，暂停）  --fmv-hires  --pgxp  --tex-*  --postfx-*
  --trace / --trace-range / --watch / --cd-trace / --probe / --ring / --dump-ram
```

常用环境变量：`DQ4_BIOS` `DQ4_IMAGE` `DQ4_CARD` `DQ4_CARD2` `DQ4_SPU_COMPAT`
`DQ4_SPU_DLL` `DQ4_AUDIO_OUTPUT` `DQ4_AUDIO_BUFFERS` `DQ4_F2MENU12` `DQ4_F5GUARD`
`DQ4_ZEROCOPY` `DQ4_M4_UITRANSLATE_FAST` `DQ4_NAMEINT_ESC_NATIVE` `DQ4_PERF_STATS` 等
（其余 `DQ4_*` 为开发/诊断开关）。

---

## 11. 自检与基线复现

```powershell
# 设置面板自检（离线，无需镜像）
.\dq4pc.exe --panel-selftest
# 期望最后一行：[panel-selftest] PASS=172 FAIL=0
# （基线 textfix 实测；P0 合并若调整自检项，以 FAIL=0 为门禁判据，PASS 数按实际输出）

# 取名原型自检（36 状态截图 + 校验）
.\dq4pc.exe --name-input-shot build\tmp\nameui_check --name-input-data data\nameinput
# 期望最后一行：[nameui] checks: PASS=177 FAIL=0

# 当前设置与默认 INI（应看到 [ui] panel_key_f10=1）
.\dq4pc.exe --settings-info
.\dq4pc.exe --settings-info --no-config

# F5/F9 往返自检（GL 期望 exit=0；DS 退出码见已知问题）
.\dq4pc.exe --quickstate-test 3

# 字库检查
.\dq4pc.exe --fontdb-info data\fontdb\fontdb_font2.bin
# 期望 glyphs=21791 cell=12x13
```

门禁口径（历史基线，供复核）：CN 验收 5 场景 × 4 档（DS1x/DS4x/DS8x/soft1x）
388/388 PNG 逐字节一致；JP 标题逐字节；F5/F9 双卡 FAILS=0；文本修复按
`docs/TEXTFIX_MERGE_REPORT.md`。

---

## 12. 排错 / FAQ

**Q1：启动黑屏或停在 SONY 标志很久？**
A：完整 BIOS 引导约 1 分钟属正常；按 F3 快进。若 `save\states\boot_game_cn.bin`
缺失会走完整引导。长时间无响应先检查 BIOS 是否 512KB 的正确镜像、镜像是否日版原盘。

**Q2：CN 启动提示缺文件？**
A：按提示缺哪个：侧车 `data\cntext\cntext_inject.bin`、字库 `data\fontdb\fontdb_font2.bin`、
BIOS/镜像路径（`game\` 或 `DQ4_*` 环境变量）。缺 `font1_8x14.bin`/`fontdb_extras.bin`
只会回退旧字模，不报错。

**Q3：F10 按了没反应？**
A：检查 `save\dq4pc.ini` 是否显式写了 `[ui] panel_key_f10=0`（改成 1 或删除 INI），
再重启窗口模式。默认是 1（开）。也可用游戏内「さくせん→更改设定」入口。

**Q4：改 INI 不生效？**
A：无头模式默认不读配置；窗口模式启动时读。文件损坏会备份 `.bak` 回退默认。
`--settings-info` 可查看当前生效值。

**Q5：F5 提示无法存档？**
A：F5 在转场/读盘/画面切换/换图窗口会拒绝（保护设计），等画面稳定再按；
正常保存会轮换 `.prev` 备份。槽损坏时 F9 会自动回退 `.prev`。

**Q6：F9 读档后画面短暂不完整/有 click？**
A：DS 读档后 f1–f2 有 1–2 帧瞬态（f0 已完整，f3/f4 起正常）；F9 后音频有 1 次瞬态
click。均为既有问题（见 KNOWN_ISSUES），不坏档。

**Q7：中文版有日文/乱码？**
A：战斗仍有 12 次非日文 miss；未接入的 0x0482 块 2 行日文（可达性未验证）。
CN/JP 名字/即时存档不要混用（端口中文码在 JP 字体无映射）。

**Q8：手柄没反应？**
A：需要 XInput 手柄（xinput1_4/1_3/9_1_0）；未连接静默降级键盘。
面板内 A/Start=决定、B/Select=返回；取名覆盖层另有 26 字母网格。

**Q9：全屏不是独占？**
A：全屏是无边框窗口（F11 / Alt+Enter），不是独占模式；游戏/驱动切换用 Alt+Tab。

**Q10：宽屏 16:9 为什么不好用/不再维护？**
A：按用户指令宽屏暂停（§8.4），仅保留既有实验实现，不作为推荐/验收项。
默认请用 4:3 的 `play_cn.cmd`/`play_cn_ds.cmd`/`play_cn_quality.cmd`。

**Q11：退出游戏怎么退？**
A：点窗口右上角 X（会写配置；`autosave_exit=1` 时写自动存档）。ESC 在游戏内不再退出。

---

## 13. 文件与校验 / 回退

- 版本与当前哈希：`docs/P0_RELEASE_NOTES.md` 的 `VERSION_HASH` 块；
  完整逐文件清单：包根 `docs/SHA256SUMS.txt`。
- 部署与回退：`docs/DEPLOY_ROLLBACK.md`（文件级 + 运行期开关 + 多级回退表）。
- 已知问题：`docs/KNOWN_ISSUES.md`；当前文本数据来源：`docs/TEXTFIX_MERGE_REPORT.md`；
  当前 exe 基线来源：`docs/FINAL_M2M3M4_MERGE_REPORT.md`。
- 本包为个人本地自用；`gpu_ds.dll` 为 DuckStation 派生（CC BY-NC-ND），不对外发布。
