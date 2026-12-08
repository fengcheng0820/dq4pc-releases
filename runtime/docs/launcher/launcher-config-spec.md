# DQ4 PC 启动器 · 配置格式与迁移/打包/部署规格（launcher-config spec v1）

- 日期：2026-12-08（Asia/Shanghai）
- 任务：`launcher-config`（delegated by `lead`）；唯一写入范围 `build\tmp\launcher-config\`
- 基准 exe：`D:\DQ4_PC_CN\dq4pc.exe` = `53B5833CA5BD3E0CE01812F86929B024E9E4CD4C2CC87732F95F66225B71A538`（166,164,582 B；= `build\tmp\final-ui-all-merge\bin\final\dq4pc.exe`，逐字节相同）
- 基准游戏配置：`D:\DQ4_PC_CN\save\dq4pc.ini`（866 B，`[general] version=1` …）
- 旧启动器基准：`D:\DQ4_PC_CN\advanced\` 下 32 个 `.cmd`（28 × `play_cn*.cmd` + 4 × `diag_4x_*.cmd`）+ 根 `_dq4env.cmd`
- 本目录产物：
  - `spec\launcher.ini`：默认配置模板（launcher 独占）
  - `spec\catalog-data.json` / `spec\catalog.json`：单一事实来源 / 归一化机器可读目录
  - `spec\mapping-profiles.csv`：34 行 profile → CLI/env 映射（含 32 个旧 CMD 逐一对照）
  - `spec\mapping-settings.csv`：67 行设置项矩阵（launcher.ini 键 ↔ 游戏 INI 键/CLI/env/默认/生效时机/归属/UI 位置）
  - `spec\mapping-args.csv`：160 行 `dq4pc.exe` CLI 参数全表（从基准 exe 的源码解析器逐条提取并标注）
  - `spec\profile-commands.txt`：每个 profile 的完整命令行模板
  - `tools\`：`gen-mapping.ps1` / `resolve-command.ps1` / `verify.ps1` / `package.ps1` / `deploy.ps1` / `make-shortcuts.ps1`
  - `dist\`：打包 staging（含 `MANIFEST.csv`/`SHA256SUMS.txt`/`VERSION.txt`）

> 本 spec 不写启动器 UI 代码，也不改动 live `D:\DQ4_PC_CN`、`src\`、其它 agent 目录。launcher UI/实现以本文件为契约；
> 设置项的机器可读权威表是 `spec\mapping-settings.csv`，profile 的权威表是 `spec\mapping-profiles.csv`。

---

## 0. 已确认的产品边界（本 spec 的前提）

| # | 决策 | 来源 | 对配置层的影响 |
|---|---|---|---|
| 1 | 游戏内设置面板**只保留 语言 / 开发菜单 / 作弊** 三类入口 | lead 任务书（已确认） | 显示/画面/声音/操作/游戏 页的设置**归启动器**；启动器写 `launcher.ini` + merge 白名单写入 `save\dq4pc.ini`。exe 侧删页是另一任务，当前 exe 仍是 6 页，但写 INI 的值会被游戏加载并原样写回，不冲突。 |
| 2 | 即时存档键位 **F5 存 / F9 读**（F7 切槽保留） | lead 任务书（已确认） | 启动器只管理默认槽位 `[game] quick_slot`、`[game] autosave_exit`；存档文件仍在游戏侧 `save\states\`。 |
| 3 | **记忆卡路径 / 即时存档目录进启动器** | lead 任务书（已确认） | 记忆卡经 `--memcard/--memcard2` CLI 传入（现 exe 已支持）；即时存档目录当前 exe **硬编码** `save\states`，需 exe 侧新增 `DQ4_STATE_DIR`（见 §11），在此之前启动器只读展示该路径。 |
| 4 | 旧 `play_cn*.cmd` 全部保留在 `advanced\` 作 fallback | lead 任务书（已确认） | 打包/部署**不得删除或改写** advanced\ 旧 CMD 的语义；启动器根目录化，旧 CMD 是“高级回退方案”。 |
| 5 | wide/16:9 实验暂停：不新增、不修、不验收 | live `docs\USAGE.md` §8.4 | 7 个 wide profile 标 `exposure=hidden`，不出现在启动器 UI；仅 advanced\ 旧 CMD 保留原样。 |
| 6 | 根目录不再放 `play_cn*.cmd`；启动器放包根 | lead 任务书 | 包根 = `DQ4Launcher.exe` + `launcher.ini` + `dq4pc.exe` + dll/data；`_dq4env.cmd` 留根给 advanced\ 旧 CMD 用。 |
| 7 | 不写启动器 UI 代码 | lead 任务书 | 本任务只交付配置契约/映射表/打包部署脚本与参考解析器。 |

---

## 1. 现状盘点（配置层相关）

### 1.1 旧启动器（32 个 .cmd，全部在 `advanced\`）

| 类别 | 数量 | 文件 | 对应 profile |
|---|---|---|---|
| 基础 | 6 | `play_cn.cmd` / `play_cn_ds.cmd` / `play_cn_quality.cmd` / `play_cn_8x.cmd` / `play_cn_soft.cmd` / `play_cn_lowend.cmd` | `default_gl1x` / `ds1x` / `quality_4x` / `quality_8x` / `compat_soft` / `lowend_auto` |
| 高级/回退 | 15 | `play_cn_pgxp.cmd`、`play_cn_fmv.cmd`、`play_cn_fmv8x.cmd`、`play_cn_fmv_hires2.cmd`、`play_cn_fmv_hires4.cmd`、`play_cn_textures.cmd`、`play_cn_texpost.cmd`、`play_cn_postfx_sharpen.cmd`、`play_cn_8x_async.cmd`、`play_cn_8x_cpu.cmd`、`play_cn_43control.cmd`、`play_cn_quality_ab_box.cmd`、`play_cn_quality_ur_off.cmd`、`play_cn_legacy_spu.cmd`、`play_cn_framework.cmd` | 同名 profile（`pgxp`/`fmv`/…/`framework`） |
| wide（暂停） | 7 | `play_cn_wide1x/4x/4x_zc/6x/6x_zc.cmd`、`play_cn_widebattle_1x/4x.cmd` | `wide1x`/…/`widebattle_4x`（`exposure=hidden`） |
| 诊断 | 4 | `diag_4x_baseline.cmd`、`diag_4x_noflash.cmd`、`diag_4x_noflash_nopaint.cmd`、`diag_4x_nopaintfast.cmd` | `diag_4x_*`（`exposure=hidden`） |

所有旧 CMD 的共同结构（`_dq4env.cmd` 提供）：`cd /d` 到包根 → 解析 `DQ4_ROOT`/`DQ4_BIOS`/`DQ4_IMAGE`/`DQ4_CARD`/`DQ4_CARD2`/`DQ4_FONTDB`/`DQ4_CNTEXT` → 单实例守卫 → 校验文件 → 调 `dq4pc.exe` 并 `pause`。差异化部分只有：**exe 选择、`--gpu-*` 参数组、`--fmv-hires`、`--pgxp`、`--tex-*/--postfx-*`、`DQ4_*` 环境变量**。
（逐行对照见 `mapping-profiles.csv` 的 `old_cmd`/`full_cli`/`env` 三列；验证脚本 `tools\verify.ps1` 会把旧 CMD 实际参数与映射表逐项比对。）

### 1.2 游戏 INI（`save\dq4pc.ini`，游戏独占）

- 加载：窗口模式默认读；`--config <file>` 强制；`--no-config` 不读不写；headless 默认不读。
- 写回：**关闭设置面板提交 / 关闭窗口 / F7 切槽** 时 `BuildIniText()` **整文件原子重写**（`save\dq4pc.ini.tmp` → `File.Replace`），缺 `[general] version=1` 视为损坏 → 备份 `.bak` + 回退默认。
- 因此：**launcher 私有键不能放进去**（游戏下次写回即丢失）；放进 `save\dq4pc.ini` 的只能是游戏解析器已知的键，并且要按“逐行 merge”写、保留未知键与注释（见 §2.3）。

### 1.3 基准 exe 的配置/CLI 能力（决定映射可行性）

| 能力 | 结论 | 依据 |
|---|---|---|
| 记忆卡路径 | `--memcard` / `--memcard2` 均支持；`[memcard] path` 仅 1 号卡 INI 键 | `program.cs` 解析器 + `settings.cs` §Load |
| 语言 | `--lang cn\|jp`（一次性，不写回）+ `[general] language=`（持久偏好）+ F8 运行期切换 + `--lang-lock` | `program.cs` 1155-1213 行；`langtoggle.cs` |
| 即时存档目录 | **无** CLI/INI/env 覆盖，`QuickState.Dir = save\states` 硬编码 | `settings.cs` 2155-2163 行 |
| 窗口缩放/全屏/帧率上限 | 无 CLI，仅 `[display] scale/fullscreen/fps_limit`（F11/Alt+Enter 运行期全屏） | `settings.cs` §Load；`win.cs` 热键 |
| 音量/静音/缓冲/输出/SPU | 无音量 CLI，仅 INI；SPU 有 `--spu-native/--spu-compat` 与 env | `settings.cs`；`program.cs` |
| 键位 | 无 CLI，仅 `[control]` INI；面板/F10 页内改键（本版仍存在） | `settings.cs` §Load/ParseBindings |
| 渲染器/DS 质量/FMV/PGXP/纹理/displayfx | CLI 完整（见 `mapping-args.csv`，共 160 个参数） | `program.cs` 解析器 |
| 配置查看/禁用 | `--settings-info` / `--config` / `--no-config` | `program.cs` |
| 安全/诊断 | `--panel-selftest`(172) / `--keybind-selftest`(72) / `--quickstate-test` / `--state-info` / `--audio-devices` 等 | live `docs\USAGE.md` §11 |

---

## 2. 配置架构（launcher.ini + save\dq4pc.ini 双文件）

### 2.1 文件与所有权

| 文件 | 位置 | 所有者 | 生命周期 | 写入者 |
|---|---|---|---|---|
| `launcher.ini` | **包根**（与 `DQ4Launcher.exe`/`dq4pc.exe` 同目录） | **launcher 独占** | 首次运行生成默认；升级/部署**不覆盖已存在** | 仅 launcher |
| `save\dq4pc.ini` | `save\` | **游戏独占** | 游戏关窗/关面板/F7 整文件重写 | 游戏（主）；launcher 仅在启动前按白名单 merge 一次 |
| `save\dq4_cn.mcr` / `dq4_cn2.mcr` | `save\` | 用户存档 | 游戏读写；launcher 只传路径 + 可选备份 | 游戏、launcher(备份副本) |
| `save\states\*.bin` | `save\states` | 游戏/用户 | F5/F9/F7、退出自动存档 | 游戏 |
| `game\*`、`data\*`、`textures\*` | 包根 | 发布数据 | 升级时按清单替换 | 打包/部署脚本 |
| `logs\`、`save\backup\cards\` | 包根 | launcher | 运行产物 | launcher |

为什么不是“继续写 dq4pc.ini 并保留未知键”：游戏写回是 `BuildIniText()` 全量生成，未知键/注释/未知段会被**整文件重写丢弃**（不是合并）。若把 launcher 私有键放进去，用户只要关一次窗口就丢失。因此采用双文件：
- launcher 私有：`launcher.ini`（profile、路径、UI 状态、安全/崩溃状态）；
- 游戏已知且**没有 CLI** 的键：launcher 启动前 merge 进 `save\dq4pc.ini`（§2.3）；
- 游戏已知且**有 CLI** 的键：launcher 用 CLI 传（优先级最高、不落盘、不污染用户配置）。

### 2.2 优先级（低 → 高）

1. 内置默认（游戏 `ResetDefaults()` / `launcher.ini` 模板默认）
2. `save\dq4pc.ini`（游戏持久偏好，含 F8/面板写回值）
3. `launcher.ini`（launcher 管理的当前值）
4. launcher 生成的 CLI 参数（仅对本进程生效；`--renderer`/`--gpu-*` 等显式 CLI 一律覆盖 INI）
5. `[advanced] env` 设置的进程环境变量（高于预设 env；部分 env 被 exe 用作回退开关）
6. `[advanced] extra_args`（原样追加到命令行末尾，最高优先；专家 A/B 用）

> 模式 `[language] mode=auto` 时不传 `--lang`，语言完全由第 2 层（INI 偏好）决定；`cn/jp` 模式在第 4 层强制一次性覆盖。safe 模式用 `--no-config` 跳过第 2 层，因此必须显式 `--lang`（launcher 从 INI 预读或 `[language] last_known` 解析，见 §7）。

### 2.3 `save\dq4pc.ini` 白名单 merge（仅启动前一次）

只更新这些**游戏解析器已知**的键（其余行、注释、未知键、未知段逐字节保留）：

```
[general] language                 （仅 [language] mode != auto 或用户在 launcher 改默认语言时）
[display] scale, fullscreen, fps_limit
[ui]      hud, fps, panel_key_f10
[audio]   master, mute, buffer_ms, output, buffers, spu
[control] up,down,left,right,cross,circle,triangle,square,l1,r1,l2,r2,start,select
[game]    quick_slot, autosave_exit, ff_multiplier, ff_hold, fast_boot
```

规则：
- 文件不存在 → 以 `[general] version=1` + 白名单键新建（不写其它段，保持最小）；
- 文件存在 → 逐行解析，命中白名单行则替换值，未命中原样输出；写 `save\dq4pc.ini.tmp` 后 `File.Replace`（失败退 Copy+Delete+Move），并保留 `dq4pc.ini.bak`（游戏自己也会写 `.bak`，launcher 覆盖前先复制为 `dq4pc.ini.launcher-bak` 以免互相踩）；
- 缺失 `[general] version` 或结构损坏 → **不重写**，告警并在 UI 提示“游戏设置损坏，将回退默认”；由游戏侧负责 `.bak` 行为；
- 游戏运行中 launcher 不写该文件（launcher 只负责启动前的一次性对齐）。

---

## 3. `launcher.ini` 格式规范

完整模板：`spec\launcher.ini`（80 个键）。解析规则（launcher 实现要求）：

- UTF-8（BOM 可有可无）；`;` / `#` 注释；`[section]` 段名大小写不敏感；`key=value`（key 大小写不敏感，值保留原文并 trim）。
- 结构校验同游戏 INI：非空/非注释/非段/无 `=` 的行视为损坏。
- `[meta] version` 必须为 `1`：缺失或不为 1 → 备份 `launcher.ini.bak-<yyyyMMdd-HHmmss>` 后按模板重建（不碰 `save\`/`game\`）。
- 未知段/未知键：**保留并原样写回**（前向兼容）；launcher 写 `launcher.ini` 必须是“读入→改内存→整体重写但保留未知行”或逐键替换，禁止全量重建模板。
- 非法值：该键回退默认 + 日志告警（不阻塞启动）；路径类非法值进入“缺失/定位”流程。
- 原子写：tmp → `File.Replace`；保留上一份 `launcher.ini.bak`。
- 写权限失败：只读运行（可正常启动游戏），UI 提示“配置无法保存”。

段索引（详见 `mapping-settings.csv`）：

| 段 | 键 | 说明 |
|---|---|---|
| `[meta]` | `version`, `last_profile`, `first_run_done` | 版本/上次预设/首次运行 |
| `[paths]` | `root`, `bios`, `image`, `fontdb`, `cntext`, `uitranslate`, `memcard`, `memcard2`, `state_dir`, `textures` | 全部相对包根，可绝对；`root=.`=自动 |
| `[language]` | `mode`, `load_cn_assets`, `last_known` | 语言策略 |
| `[profile]` | `name`, `custom_preset` | 预设 id / 自定义 |
| `[display]` | `scale`, `fullscreen`, `fps_limit` | 仅 INI（无 CLI） |
| `[ui]` | `hud`, `fps`, `panel_key_f10` | 仅 INI |
| `[audio]` | `master`, `mute`, `buffer_ms`, `output`, `buffers`, `spu` | 仅 INI + SPU CLI |
| `[control]` | 14 项键位 | 仅 INI |
| `[game]` | `quick_slot`, `autosave_exit`, `ff_multiplier`, `ff_hold`, `fast_boot` | 仅 INI / fast_boot 有 CLI |
| `[graphics]` | `renderer`, `ds_*`, `fmv_hires`, `pgxp`, `displayfx_*`, `sharpen`, `gamma`, `scanlines`, `integer_scale`, `hud_renderer`, `bt_capfix`, `zerocopy` | 多数转 CLI |
| `[texpost]` | `tex_replacements`, `tex_dir`, `postfx_display`, `postfx_internal` | 转 CLI |
| `[advanced]` | `extra_args`, `env` | 专家逃生口 |
| `[safety]` | `safe_mode`, `backup_cards`, `last_exit_code`, `crash_count`, `last_good_profile` | 安全/恢复状态 |
| `[compat]` | `state_dir_env` | exe 能力探测（见 §11） |

---

## 4. 路径解析与首次运行

### 4.1 包根与默认路径

- **包根 = `DQ4Launcher.exe` 所在目录**（= `dq4pc.exe` 所在目录）；启动游戏前 `SetCurrentDirectory(包根)`。游戏内部所有相对路径（`save\dq4pc.ini`、`save\states`、`screenshots\`、`textures\` 等）都相对 CWD，因此必须设对。
- 默认值（全部相对包根，`launcher.ini` 可覆盖为绝对路径）：
  ```
  root       .
  bios       game\Scph1001.bin
  image      game\DQ4_JP.img
  fontdb     data\fontdb\fontdb_font2.bin
  cntext     data\cntext\cntext_inject.bin
  uitranslate uitranslate.bin          （exe 同目录；缺失不阻塞）
  memcard    save\dq4_cn.mcr
  memcard2   save\dq4_cn2.mcr
  state_dir  save\states               （当前只读，见 §11）
  textures   textures                  （包在 textures\SLPM-86916\）
  ```
- 不做 `_dq4env.cmd` 的开发树探测（`build\fontdb` / `D:\dq4-kit\...` 等）：启动器只认包根，避免把开发路径写进发布包。旧 CMD 的 `DQ4_ROOT/DQ4_BIOS/...` 环境覆盖仅对 advanced\ fallback 有效。

### 4.2 启动前置校验（分级）

| 级别 | 文件 | 缺失行为 |
|---|---|---|
| 必需（阻塞） | `dq4pc.exe`、`bios`、`image`、`fontdb`、`cntext`（`--cn` 时） | 弹“定位文件”对话框（浏览→写回 `[paths]`，保存相对包根），不启动 |
| 推荐（不阻塞） | `gpu_ds.dll`（DS 预设）、`spu_ds.dll`（native SPU）、`uitranslate.bin`、`data\fontdb\font1_8x14.bin`、`data\nameinput\` | 自动降级：DS→GL、native→legacy、直印串→日文、字形→旧压字；UI 显示“已回退” |
| 快照（不阻塞） | `save\states\boot_game_{cn,jp}.bin`、`title_game_{cn,jp}.bin` | 游戏自动退回完整 BIOS 引导（约 1 分钟）/ 重放开场，日志可见 |
| 纹理（不阻塞） | `textures\SLPM-86916\` | 纹理替换预设显示“无纹理包”，仍可启动 |

其他校验：CN 侧车大小必须 `1,485,766 B`（v160；不同则警告“疑似旧侧车”）；exe sha256 与 `VERSION.txt`/`MANIFEST.csv` 不一致时警告（允许继续，记录日志）；磁盘剩余空间 < 200 MB 警告；单实例（Mutex/进程+窗口枚举）已在运行时激活已有窗口，不重复启动。

首次运行（`launcher.ini` 不存在）：用 `save\dq4pc.ini` 的已知键初始化 `launcher.ini`（避免把用户 scale/audio/键位重置），再补默认；`first_run_done=0` 时首页显示“迁移说明 / 定位文件”入口；不自动构建、不下载、不静默修改 `save\` 与 `game\`。

---

## 5. Profile 目录与命令行生成

### 5.1 预设目录（34 个）

按 `exposure` 分四档（`mapping-profiles.csv`）：

- `ui`（6，启动器主界面直接可选）：`default_gl1x`（默认）、`ds1x`、`quality_4x`、`quality_8x`、`compat_soft`、`lowend_auto`
- `advanced`（15，折叠“高级/实验/回退”）：`legacy_spu`、`pgxp`、`fmv`、`fmv8x`、`fmv_hires2`、`fmv_hires4`、`textures`、`texpost`、`postfx_sharpen`、`8x_async`、`8x_cpu`、`43control`、`quality_ab_box`、`quality_ur_off`、`framework`
- `hidden`（11，UI 不出现，只能手改 `launcher.ini` 或走 advanced\ 旧 CMD）：7 个 wide + 4 个 `diag_4x_*` 诊断档
- `safe`（1）：安全模式（恢复入口，见 §8）；`custom` 不是预设（UI 组合）。
- **profile id 规范**：以 `catalog.json` 的 `id` 为准（默认档 `gl1x`）；`mapping-profiles.csv` 的 `aliases` 列与 `catalog.json` 的 `aliases` 数组列出兼容别名（如 `default_gl1x`/`default`/`standard`/`gl`）。launcher 的 `--list-profiles` 必须能解析本表所有 id 与别名（`verify.ps1` 的 `launcher:ids` 检查）。

### 5.2 生成算法（伪代码）

```
root   = exeDir
cfg    = parse(launcher.ini)                    # 保留未知键
paths  = resolve(cfg.paths, root)               # 相对→绝对；校验必需项
profile= cfg.profile.custom_preset ? custom : catalog.profiles[cfg.profile.name]
argv   = [ dq4pc.exe ]                          # framework profile → dq4pc_framework.exe
# 基础参数（顺序固定，全部绝对路径加引号）
if cfg.language.load_cn_assets: argv += [--window, --bios, paths.bios, --image, paths.image,
        --memcard, paths.memcard, --memcard2, paths.memcard2, --cn,
        --fontdb, paths.fontdb, --cntext, paths.cntext]
else:                           argv += [--window, --bios, paths.bios, --image, paths.image,
        --memcard, paths.memcard, --memcard2, paths.memcard2]
if profile.omit_base: drop those flags (framework: --memcard2)
argv += expand(profile.args)                    # {ROOT}/{CARD}/... 占位替换
if cfg.profile.custom_preset: argv += build_from_ui(cfg)   # 见 mapping-settings.csv 的 cli 列
if cfg.language.mode in (cn,jp): argv += [--lang, cfg.language.mode]
if cfg.safety.safe_mode:                        # 覆盖为安全模式
    argv = base + [--no-fast-boot, --no-config, --lang, resolved_lang]   # 不传任何 --gpu-*
argv += split(cfg.advanced.extra_args)          # 最高优先
env = profile.env; env.update(parse(cfg.advanced.env))
cwd = root
# 启动前写 dq4pc.ini 白名单 merge（§2.3），再 CreateProcess(exe, argv, env, cwd)
```

要点：
- 参数值域按 `mapping-args.csv` 校验（如 `--gpu-ds-res 1..8`、`--gpu-ds-dither` 枚举、`--scale-filter nearest|linear|bicubic`、`--sharpen 0..2`、`--gamma 0.5..3`）；非法组合在启动前拦下并提示。
- 路径必须引号包裹（`"`），不拼接用户 `extra_args` 之外的 shell 字符；`extra_args` 原样追加（专家责任），并写日志。
- 旧 framework exe（`dq4pc_framework.exe`）不认任何新参数：只允许 `--bios --image --memcard --cn --fontdb --cntext --gpu-hw --window`，profile 已省略 `--memcard2`。
- 退出码写回 `[safety] last_exit_code`；运行 ≥ 60 s 且退出码 0 → 更新 `last_good_profile` 并清零 `crash_count`。

### 5.3 预设 ↔ 旧 CMD ↔ CLI（节选，完整见 CSV）

| profile | 旧 CMD | 关键 CLI 差异 | env |
|---|---|---|---|
| `default_gl1x` | `play_cn.cmd` | `--gpu-hw` | – |
| `ds1x` | `play_cn_ds.cmd` | `--gpu-ds --gpu-ds-dll {ROOT}\gpu_ds.dll` | `DQ4_DS_TIMING=1` |
| `quality_4x` | `play_cn_quality.cmd` | 上面 + `--gpu-ds-res 4 --gpu-ds-scanout 4 --gpu-ds-filter nearest --gpu-ds-sprite-filter nearest --gpu-ds-dither psx --scale-filter nearest` | `DQ4_DS_VRAM_READ=nearest` |
| `quality_8x` | `play_cn_8x.cmd` | 同上 res/scanout=8 | 同上 |
| `compat_soft` | `play_cn_soft.cmd` | 无 GPU 参数（软件） | – |
| `lowend_auto` | `play_cn_lowend.cmd` | 同 4x + 自适应 | `DQ4_ADAPTIVE=1` |
| `framework` | `play_cn_framework.cmd` | 旧 exe；无 `--memcard2` | – |
| wide×7 | `play_cn_wide*.cmd` | `--gpu-ds-wide expand … --gpu-ds-dither truecolor` | 视 CMD |

---

## 6. 设置项归属与“重启/运行期”矩阵

完整 67 行见 `spec\mapping-settings.csv`（列：`section,key,launcher_ini,game_ini,cli,env,values,default,scope,owner,ui,notes`）。这里给实现/验收用的速查：

### 6.1 仅重启生效（启动参数/INI，改动后需重开游戏）

渲染器（`renderer`）、`ds_res`/`ds_scanout`/`ds_filter`/`ds_sprite_filter`/`ds_dither`/`ds_wide`/`ds_present_scale`、`fmv_hires`、`pgxp`、纹理替换开关与目录与后处理（F12 可运行期重载包）、`--spu-native/--spu-compat`（SPU 后端）、`[audio] buffer_ms/output/buffers`、`[display] scale/fps_limit`、`[game] fast_boot`、`[graphics] bt_capfix/zerocopy`、`[language] vs --lang`（本次启动语言；F8 运行期可切）、记忆卡路径/即时存档目录/BIOS/镜像/侧车/字库路径、safe 模式。

### 6.2 运行期可改（热键/游戏内，不改配置文件也生效）

| 操作 | 键 | 说明 |
|---|---|---|
| 语言切换 | **F8** | CN↔JP；CN 资源已加载时可用；F8/面板切换会把最终语言写回 INI（p0-lang-persist） |
| 即时存档/读档/切槽 | **F5 / F9 / F7** | 槽位写回 `[game] quick_slot`；转场/读盘窗口拒绝并提示 |
| 截图 | F2 | `screenshots\dq4_*.png` |
| 快进/暂停/恢复 | F3 / F4 / F6 | 倍率/方式来自 `[game] ff_*` |
| 全屏 | F11 / Alt+Enter | 无边框窗口 |
| 设置面板 | F10 | 面板缩减后仍保留（语言/开发菜单/作弊） |
| 纹理/后处理重载 | F12 | 改了 `textures\` 或后处理开关后 |
| displayfx 预设 | Ctrl+F8 | 输出层过滤/放置循环（本次运行） |
| 音量/静音/退出自动存档/帧率显示 | 面板/INI | 即时或下次读档生效 |

### 6.3 launcher 与游戏面板的冲突规则

1. 启动器启动前写 `launcher.ini` 与 `save\dq4pc.ini` 白名单键；游戏读到即生效。
2. 游戏运行中用户通过 F8/面板/F7 改了值 → 游戏关窗时按改后值整文件写回；下一次启动 launcher 读到的是新值（`[language] mode=auto` 时尊重它）。launcher 不反向覆盖用户运行期选择。
3. 用户在启动器改设置并保存 → launcher 写 `launcher.ini`；下次启动用它生成 CLI/INI。若同一键在游戏 INI 里也被改过，以**启动器启动时的值**为准（launcher.ini 优先级更高）；UI 在设置页显示“上次由游戏写入：X / 将由启动器使用：Y”提示（实现可选）。
4. 游戏面板删页后（语言/开发菜单/作弊以外），launcher 是这些键的唯一入口；`BuildIniText()` 仍会写全部键，但值来自加载值（即 launcher 写的值），不会丢。

### 6.4 声音页范围：v1 不暴露设备/后端选择（P1 deferred）

- v1 的 `launcher.ini [audio]` 只有 6 个键：`master/mute/buffer_ms/output/buffers/spu`（见 `mapping-settings.csv`）。
- **音频输出设备、后端、延迟** v1 不做 UI 选择（灰显占位/高级提示即可）：
  - 游戏默认走系统默认设备（waveOut/WASAPI auto），兼容性最好；
  - 设备枚举需要运行 `dq4pc.exe --audio-devices`（仅列 waveOut 设备）或 WASAPI 环境变量，属环境相关、易错；
  - v1 逃生口：`[advanced] env=DQ4_AUDIO_BACKEND=auto|waveout|wasapi|wasapi-exclusive;DQ4_WASAPI_DEVICE=<index|name>` 或 `[advanced] extra_args=--audio-device <N>`（`--audio-device` 仅 waveOut 设备号，`-1`=系统默认；`--audio-devices` 可列）。
- v1.1 若要做设备选择，建议新增（需先加进 catalog-data + gen 重生成 + verify）：
  - `[audio] backend=auto|waveout|wasapi|wasapi-exclusive` → 进程 env `DQ4_AUDIO_BACKEND`（无 CLI）
  - `[audio] device=default|<0..N>` → CLI `--audio-device N`（waveOut 设备号；WASAPI 设备需 `DQ4_WASAPI_DEVICE`，两者语义不同，UI 需分组）
  - `latency_ms`/`ring_ms` **不做用户键**：由 `buffer_ms` 换算（`ringMs=clamp(buffer_ms,46,1000)`）或由 exe 默认；launcher-core 不应把 `AudioBackend/AudioDevice/AudioLatencyMs/AudioRingMs` 这 4 个派生/内部字段写进 v1 的 `launcher.ini`（未知键虽会被保留，但会脱离契约与验收）。

---

## 7. 语言 / 记忆卡 / 即时存档目录语义

### 7.1 语言

- 启动器默认 `[language] mode=auto`：**不传 `--lang`**，游戏按 `--cn` + `save\dq4pc.ini [general] language=` 决定（优先级：`--lang` > INI 偏好 > `--cn`=中文）。首次运行（无 INI 或无该键）→ 中文。
- UI 的“游戏语言”选择建议直接写 INI `[general] language=cn|jp`（与游戏内 F8 同源、持久、不会每次被覆盖）；`mode=cn|jp` 只用于一次性强制（诊断/A-B），并明确标注“仅本次”。
- `load_cn_assets=1`（默认）：始终 `--cn --fontdb --cntext`，即使日文启动也能 F8 切回中文；`=0`：纯日文启动（等同旧 JP `play.cmd`，F8 不可用）。
- `--lang-lock` 仅诊断（禁 F8），正常启动不传。
- F9 读档按存档 meta 的 `lang` 临时切模式，不回写 INI 偏好（游戏侧行为，launcher 无需干预）。

### 7.2 记忆卡（1 号 / 2 号）

- 默认 `save\dq4_cn.mcr` / `save\dq4_cn2.mcr`，经 `--memcard` / `--memcard2` 传入；`[paths]` 可换成任意 `.mcr`（例如 CN/JP 分卡：`save\dq4_cn.mcr` / `save\dq4_jp.mcr`）。
- 文件不存在 → 游戏自动新建并格式化为空白卡（launcher 只确保 `save\` 目录存在，不预生成内容）；双卡互不影响。
- 可选启动备份 `[safety] backup_cards=1`（默认开）：**每次启动前只备份 1/2 号两张记忆卡**（不复制 `save\states\*.bin`，避免几十 MB 无界增长），复制到 `save\backup\cards\<原名>.<yyyyMMdd-HHmmss>.bak`，**每张卡保留最近 10 份**（旧份自动轮换删除）；**不修改/不轮换原卡本身**。备份失败只告警，不阻塞。GUI 里的手动「备份记忆卡+即时存档」仍包含 states（体积大、按需手动）。
- 大小 ≠ 131,072 B → 告警 + UI 选项：改用其它卡 / 备份后由游戏重建；**绝不静默删除或覆盖**。游戏内正式存档只写卡，不写即时存档。

### 7.3 即时存档目录（F5/F9）

- 文件：`save\states\slot0.bin … slot9.bin`（每槽 4.4–6 MB）、`.prev` 备份、`recover.bin`、退出自动存档 `autosave.bin`；与记忆卡完全独立。
- 当前 exe `53B5833C` **硬编码** `save\states`（`QuickState.Dir`），无 CLI/INI/env 覆盖。
- 启动器契约：`[paths] state_dir` 默认 `save\states` 并**只读展示**；`[compat] state_dir_env=0` 时不设置任何 env。exe 侧新增 `DQ4_STATE_DIR`（`QuickState.Dir` 初值）后，打包脚本置 `state_dir_env=1`，launcher 才允许把该目录传给游戏（见 §11）。
- 不允许启动器移动/重命名 `save\states`（会破坏游戏侧路径假设与用户存档）；跨镜像/跨 CN-JP 模式不要共用即时存档（游戏内已警告）。

---

## 8. 安全模式 / 诊断 / 恢复默认 / 崩溃回退 / 回退策略

### 8.1 安全模式（`safe` profile / `-safe` / `[safety] safe_mode=1`）

定义（最小依赖 + 不读写游戏配置）：
- 软件渲染（不传任何 `--gpu-*`，不依赖 `gpu_ds.dll`）、1x、窗口；
- SPU：不强制 native；`spu_ds.dll` 缺失时程序自动 legacy；
- `--no-fast-boot`（跳过启动快照，走完整 BIOS 引导，排除快照/版本不匹配问题）；
- `--no-config`（不读不写 `save\dq4pc.ini`；因此语言必须显式 `--lang`：launcher 预读 INI 偏好，读不到用 `[language] last_known`，再缺省 `cn`）；
- 关闭纹理替换/后处理/displayfx（全默认）、不传 `--memcard2`？——保留双卡（安全模式也须能读正式存档），照常传 `--memcard2`；
- CN 资源可用则照常 `--cn --fontdb --cntext`；缺失则自动纯日文；
- 日志：`logs\launcher-safe-<ts>.log` + 游戏 `--log logs\game-safe-<ts>.log`。

**两个安全入口的语义（UI 可同时提供，需区分标签）**：
| 入口 | 配置 | 语义 | 生命周期 |
|---|---|---|---|
| 启动页配置档「安全模式（恢复用）」 | `[profile] name=safe` | 选一个预设，本次按安全 argv 启动（持久：下次仍选它） | 直到用户切回普通预设 |
| 高级页「安全模式」勾选 | `[safety] safe_mode=1` | **仅下一次启动**强制安全模式（覆盖任何 profile） | 成功启动一次后自动清零并恢复 `last_profile`；失败则保留 |
两者同时为真时以 `[safety] safe_mode` 为准（一次强制），启动器可把配置档显示为「安全模式（本次）」并在启动后刷新回原预设。argv 完全相同（§8.1 定义），差异只在持久性。

### 8.2 诊断（`-diag`，不启动游戏）

输出 `logs\launcher-diag-<yyyyMMdd-HHmmss>.txt`，包含：
1. 版本：launcher/exe/dll 哈希与 `VERSION.txt`/`MANIFEST.csv` 比对（列出不一致项）；
2. 路径：10 个 `[paths]` 解析结果 + 存在性/大小；
3. 侧车与字库：`cntext_inject.bin` 大小（期望 1,485,766）/ `fontdb_font2.bin` / `font1_8x14.bin`；
4. 可选项：`gpu_ds.dll` / `spu_ds.dll` / `uitranslate.bin` / 启动快照 4 件 / 纹理包；
5. `save\`：两张 `.mcr` 大小（期望 131,072）、`save\states` 槽位列表与 mtime、`autosave.bin`；
6. 配置：`launcher.ini` 解析结果（非法项）、`save\dq4pc.ini` 解析结果（游戏视角：`--settings-info --no-config` 与读文件两条路径）；
7. 环境：Windows 版本、CPU/GPU 名称（尽力）、可用磁盘空间、单实例状态；
8. 解析出的完整命令行 + env（打码用户目录可选）。
`-diag -launch`：报告后按普通流程启动，并带 `--log`。
诊断只读；不写 `save\`/`game\`（日志除外）。

### 8.3 恢复默认

| 范围 | 操作 | 不碰 |
|---|---|---|
| 启动器配置 | 备份 `launcher.ini` → `launcher.ini.bak-<ts>`；按模板重建 | `save\`、`game\`、advanced\ |
| 游戏设置 | 备份 `save\dq4pc.ini` → `dq4pc.ini.bak-<ts>`；删除后由游戏重建 | 记忆卡、即时存档、镜像 |
| 键位/画面单项 | UI 单键“恢复默认”只重置该键/该组 | 其它键/配置 |

“恢复默认”必须二次确认；任何情况下禁止删除/移动：`save\*.mcr`、`save\states\*.bin`、`game\*`、`data\*`。

### 8.4 崩溃回退与“回到上次配置”

- launcher 记录 `[safety] last_exit_code`、`crash_count`、`last_good_profile`；
- 连续 2 次异常退出（退出码非 0，或启动 60 s 内退出且非用户关闭）→ 下次启动顶部横幅：“上次启动可能失败，建议安全模式”；提供一键“安全模式启动 / 回到上次稳定配置（`last_good_profile`）”；
- 安全模式成功运行后 `crash_count=1`（不立即清零，留观察），再成功一次正常配置后清零。

### 8.5 回退策略（按代价从低到高）

1. **行为级**：`[advanced] env` 或旧 CMD 的 env 回退开关（如 `DQ4_SYSMENU_GUARD=0`、`DQ4_F2MENU12=0`、`DQ4_F5GUARD=0`、`DQ4_ZEROCOPY=0` 等；清单见 live `docs\DEPLOY_ROLLBACK.md` §3.2）。
2. **配置级**：`launcher.ini` 恢复备份 / 恢复默认；`save\dq4pc.ini` 恢复 `.bak`。
3. **预设级**：切回 `default_gl1x` / `compat_soft` / `safe`；`framework` 旧 exe 兜底。
4. **启动器级**：直接用 `advanced\play_cn*.cmd`（旧世界，零依赖启动器）。
5. **整包级**：`tools\deploy.ps1 -Rollback <deploy-manifest.json>` 按备份目录逐文件还原（见 §9.4）。

---

## 9. 打包与部署

### 9.1 目标包布局（`D:\DQ4_PC_CN` 或任意目录）

```
<包根>\
  DQ4Launcher.exe            启动器（新；根目录唯一入口）
  launcher.ini               启动器配置（首次运行生成；部署不覆盖已存在）
  dq4pc.exe                  ［既有，不替换语义］
  gpu_ds.dll / spu_ds.dll / System.Text.Encoding.CodePages.dll / uitranslate.bin
  dq4pc_framework.exe        （可选，framework 回退预设用）
  _dq4env.cmd                （保留：advanced\ 旧 CMD 共用环境）
  advanced\                  31 个旧 .cmd（28 play_cn* + 4 diag_*）+ 说明
  game\Scph1001.bin, DQ4_JP.img
  data\cntext\  data\fontdb\  data\nameinput\
  textures\SLPM-86916\        （默认空）
  save\                      记忆卡/即时存档/设置（升级不覆盖；部署不写）
  docs\launcher\README-launcher.txt, MIGRATION.md, PACKAGING.md
  logs\                      （运行产物）
  screenshots\               （运行产物）
  VERSION.txt  MANIFEST.csv  SHA256SUMS.txt
```

### 9.2 打包规则（`tools\package.ps1`）

- 输入：`-Source <live 包根>`（默认 `D:\DQ4_PC_CN`，只读）+ `-LauncherExe <launcher-core 产物>`（可选，未提供时 dist 留 `LAUNCHER_EXE_PENDING.txt` 并由 verify 标 MISSING）；
- 输出：`build\tmp\launcher-config\dist\pack-root\` + `MANIFEST.csv` + `SHA256SUMS.txt` + `VERSION.txt`（版本 = 包版本 + `dq4pc.exe` sha256 前 8 + launcher sha256 前 8）；
- 复制：`dq4pc.exe`、dll、`uitranslate.bin`、`_dq4env.cmd`、`advanced\*.cmd`（逐字节原样，不改语义）、`data\cntext\`、`data\fontdb\`、`data\nameinput\`、`docs\launcher\`、`launcher.ini` 模板（仅当 dist 中不存在）；可选 `-IncludeFrameworkExe`；
- **默认排除**：`save\`（含 .mcr/states/ini/日志）、`game\`（BIOS/镜像，体积大且用户已有；`-IncludeGame` 显式才带）、`screenshots\`、`logs\`、`docs\` 的历史候选报告（只带 launcher 文档）；
- 安全护栏：`-OutDir` 必须解析到 `build\tmp\launcher-config\` 之下，否则拒绝（防止误写 live）；源文件哈希写入 MANIFEST；**不修改源目录任何文件**；
- 可选 `-Zip` 生成 `dist\DQ4PC_launcher_<version>.zip`。

### 9.3 部署规则（`tools\deploy.ps1`）

- 默认 **dry-run**（打印/写计划，不改目标）；`-Apply` 才写；
- 写入前：确认目标存在、游戏/启动器未运行（进程 `dq4pc`/`dq4pc_framework`/`DQ4Launcher`）；创建 `backup\deploy-<yyyyMMdd-HHmmss>\` 并复制**每个将被覆盖的文件**（含 `launcher.ini` 若存在、`save\dq4pc.ini` 不复制也不改）；
- 只覆盖清单内文件：`DQ4Launcher.exe`、`dq4pc.exe`（如包内版本不同）、dll、`uitranslate.bin`、`_dq4env.cmd`、`advanced\*.cmd`、`data\*`、`docs\launcher\*`；**不写** `launcher.ini`（已存在时）、`save\*`、`game\*`（`-IncludeGame` 例外）、`screenshots\`、`logs\`；
- **`dq4pc.exe` 防降级**：目标已存在且与包内 hash 不同时默认 `keep-existing-game-exe`（不覆盖，防止用旧包降级现场新 exe）；确需覆盖时显式 `-ReplaceGameExe`。相同则 `identical`。
- **非发布 dev CMD 排除**：`advanced\play_cn_debug_menu.cmd` 等并行调试启动器不纳入发布映射；`package.ps1` 默认跳过（不打包、不进 MANIFEST），`verify.ps1` 的 `oldcmd:coverage` 白名单忽略（detail 里标注 ignored），`pkg:advanced-count` 仍须为 32 个发布 CMD。
- 写 `backup\deploy-<ts>\deploy-manifest.json`（每文件：目标、来源、备份、sha256、结果），失败自动按 manifest 回滚；
- `-Rollback <manifest>`：从备份目录逐文件还原（含删除本次新增文件的可选开关）。

### 9.4 快捷方式 / 图标（`tools\make-shortcuts.ps1`）

- 默认 dry-run；`-Apply` 创建：桌面 `DQ4 汉化版.lnk`、开始菜单 `DeepSeek/DQ4 汉化版.lnk`，目标 `DQ4Launcher.exe`，`WorkingDirectory=包根`，图标优先 `assets\dq4launcher.ico`（若提供）否则启动器 exe；不覆盖用户已有的同名非本工具创建的快捷方式（先检测 TargetPath）；
- 图标资产不随本任务生成（无官方 ico）；契约：启动器 exe 内嵌图标，或包根 `assets\dq4launcher.ico` 存在时优先使用；
- 卸载：只删除本工具创建且 TargetPath 指向 `DQ4Launcher.exe` 的快捷方式；不删包/存档。

### 9.5 升级 / 迁移（从旧 CMD 世界）

1. 关闭游戏；备份（部署脚本自动做）。
2. 部署新包（只覆盖程序/数据，不碰 `save\`、`game\`）。
3. 首次启动 `DQ4Launcher.exe`：`launcher.ini` 由 `save\dq4pc.ini` 已知键 + 默认模板初始化；`first_run_done=0` 显示迁移说明（旧 CMD 在 advanced\ 可继续用；如何选档、语言、记忆卡路径迁移）。
4. 用户旧习惯映射：双击哪个旧 CMD ≈ 启动器哪个预设（对照见 `spec\mapping-profiles.csv` / 迁移文档）。
5. 回退：删 `DQ4Launcher.exe`+`launcher.ini`（或忽略），继续用 `advanced\play_cn*.cmd`；或 `deploy.ps1 -Rollback`。

### 9.6 校验（`tools\verify.ps1`）

一键验收（不写 live）：
- 结构：`catalog.json` 与 3 张 CSV 行数/键一致；`launcher.ini` 覆盖所有 launcher 键且无未知段；
- 对照：32 个旧 CMD 与 `mapping-profiles.csv` 一一对应，且每个 CMD 的实际 `--` 参数集合 ↔ profile `full_cli` 的 `--` 参数集合一致（数值型 res/scanout/hires 也比对）；无漏映射/多余映射；
- CLI：launcher 会生成的 42 个 `--` 参数全部存在于基准 exe 解析器（160 个）中，且值域合法；
- 解析：`resolve-command.ps1 -AllProfiles -DryRun` 全部成功，生成命令行不含占位符残留、不含 `D:\dq4-kit`/`D:\DQ4_PC_CN` 硬编码（`[paths]` 用户值除外）；
- 打包：`dist\pack-root` 与 `MANIFEST.csv`/`SHA256SUMS.txt` 每文件大小/哈希一致；dist 文本文件无开发绝对路径；
- 门禁命令（可选 `-RunGates`，需用户允许启动 exe）：`--panel-selftest` PASS=172 FAIL=0、`--keybind-selftest` PASS=72、`--settings-info` 可解析 —— 与 live `docs\USAGE.md` §11 一致。

---

## 10. 旧 CMD 作为 advanced fallback 的保留方案

- `advanced\` 的 32 个 CMD **逐字节保留**（打包/部署只复制不修改）；`_dq4env.cmd` 保留在包根（旧 CMD `cd /d "%~dp0.."` 后 `call "%~dp0..\_dq4env.cmd"`）。
- 旧 CMD 继续支持 `DQ4_ROOT/DQ4_BIOS/DQ4_IMAGE/DQ4_CARD/DQ4_CARD2/DQ4_SPU_DLL/DQ4_SPU_COMPAT/DQ4_ALLOW_MULTI` 环境覆盖与 `-dry-run/-nopause` 参数（发布说明保留），作为启动器故障时的逃生口。
- 一致性规则：启动器新增/修改的预设若与某个旧 CMD 等价，必须在 `mapping-profiles.csv` 的 `old_cmd` 列登记，并由 `verify.ps1` 校验参数一致；旧 CMD 不再更新新的 profile（新功能只进启动器）。
- 文档：`advanced\README.txt` 保留旧说明；新包 `docs\launcher\MIGRATION.md` 说明“什么时候用 advanced\ 旧 CMD”（启动器无法启动/配置损坏/需要 wide 或纯诊断 A/B）。

---

## 11. exe 侧前置条件 / 待办（不属于本任务实现，但契约依赖）

| # | 需求 | 现状 | 契约影响 | 建议实现 |
|---|---|---|---|---|
| P1 | `DQ4_STATE_DIR` 环境变量覆盖即时存档目录 | 无（`QuickState.Dir` 硬编码 `save\states`） | `[paths] state_dir` 当前只读；`[compat] state_dir_env=0` | `settings.cs`：`QuickState.Dir = Env("DQ4_STATE_DIR") ?? Path.Combine("save","states")`（启动时一次；相对 CWD 或绝对）；打包脚本检测到支持后置 `state_dir_env=1` |
| P2 | 游戏内设置面板缩减为 语言/开发菜单/作弊 | 当前 6 页（显示/画面/声音/操作/游戏/作弊） | 启动器接管其余页设置 | 删页后 `BuildIniText()` 仍写全键（加载值），launcher 写入值不会被重置；需同步 `win.cs` 面板页数与 `--panel-selftest` 期望值 |
| P3 | 开发菜单入口 | `--debug-menu*` 在 `debug-menu-re` 分支（非 live exe） | 启动器不暴露开发菜单（仅游戏内）；v1 UI 只放灰显占位、tooltip「当前 exe 未接入」，**不产生任何 INI/CLI 写入** | live exe 合入后重跑 `gen-mapping.ps1` 更新 `mapping-args.csv`，再决定是否在启动器开入口 |
| P4 | `--memcard2` / `--lang` | **已支持** | 已用 | – |
| P5 | 面板/自检期望值（172/72） | 已支持 | `verify.ps1 -RunGates` 用 | 面板删页后更新期望值 |
| P6 | **发布版不得有开发树回退路径**（BIOS/镜像/侧车等不得静默解析到 `D:\dq4-kit\...`、`...\emulator\pSX_1_13\...`） | ✅ 已修（launcher-core 候选 `9589485C…`：空包根 `--print-paths --json` 不再返回开发树路径；`verify.ps1` 的 `launcher:nodev` PASS）。发布构建仍需保持 | 删除 dev 兜底，或仅当显式 `DQ4_ALLOW_DEV_PATHS=1` 时启用（默认关）且 `--print-paths`/诊断明确标注“开发路径”；发布构建不含任何 `D:\` 绝对路径常量 |
| P7 | **launcher profile id 与 spec 对齐** | ✅ 已对齐（最终发布版 `9589485C…`（178,176 B）的 `--list-profiles` 34 档 id/别名全部能在 catalog 找到；含 `default_gl1x`、`fw`、`custom_preset` 别名；`verify.ps1` 的 `launcher:ids` PASS） | UI/launcher.ini 写任一 id 或别名都可用 | 保留 `default_gl1x` 别名以兼容旧消息/文档；新增档时同步 catalog-data + 重跑 gen |
| P8 | 音频输出设备/后端选择（UI 声音页） | v1 不暴露（见 §6.4）；launcher-core LauncherConfig 有 AudioBackend/AudioDevice/AudioLatencyMs/AudioRingMs 派生字段 | 声音页设备/后端 v1 灰显占位；[advanced] env/extra_args 可逃生 | v1.1 新增 [audio] backend=auto|waveout|wasapi|wasapi-exclusive（env DQ4_AUDIO_BACKEND）、[audio] device=default|<0..N>（CLI --audio-device，仅 waveOut）；latency_ms/ring_ms 由 uffer_ms 换算，不作为用户键、不写 launcher.ini |

---

## 12. 验收清单（供 lead / launcher-qa 使用）

1. `tools\gen-mapping.ps1` 重跑 → `gen-report.txt` 无 WARN/异常；`catalog.json` 的 `summary` = profiles 34 / settings 67 / exe args 160 / launcher args 43；`profile id/alias uniqueness` 行存在且 53 个名字（34 profile）。
2. `tools\verify.ps1` → 全部 PASS（结构/旧 CMD 对照/参数存在性/解析 dry-run/打包清单/**launcher 契约**）。最终发布版 `9589485C…` 实测 **38/38 PASS**（`launcher:ids`/`launcher:coverage-ui`/`launcher:coverage-adv`/`launcher:nodev` 全 PASS）；后续换 exe 重跑即可。
3. `tools\resolve-command.ps1 -PackageRoot D:\DQ4_PC_CN -Profile gl1x -DryRun` → 输出 argv 与 `profile-commands.txt` 的 `gl1x` 一致；别名 `-Profile default_gl1x` 也必须解析成功；`-ApplyIni -DryRun` 打印将要 merge 的 `save\dq4pc.ini` 键（不写）。
4. `tools\package.ps1 -LauncherExe <候选>` → `dist\pack-root` 布局符合 §9.1；`MANIFEST.csv`/`SHA256SUMS.txt` 校验通过；无 live 写入。
5. `tools\deploy.ps1 -PackageRoot dist\pack-root -Target D:\DQ4_PC_CN`（默认 dry-run）→ 计划只包含 §9.3 白名单，`save\`/`game\` 无任何写操作；`-Apply` 后 `backup\deploy-<ts>\deploy-manifest.json` 可回滚。
6. 启动器候选：首次运行生成 `launcher.ini`、不覆盖 `save\dq4pc.ini` 非白名单键；切预设重启生效项正确；F8/F5/F9/F11 运行期项正常；`-[safe]/[diag]` 行为符合 §8。
7. 旧 CMD：`advanced\play_cn.cmd -dry-run` 仍可打印命令行（`_dq4env.cmd` 未破坏）；`advanced\play_cn_quality.cmd` 正常启动。
8. **无开发树依赖（P6）**：把 `dist\pack-root` 复制到临时目录并删除 `game\`（或不带 `game\` 打包），在包根跑 `DQ4Launcher.exe --print-paths --json`，断言 `bios/image/gpu_dll/fontdb/cntext` 中不出现 `dq4-kit`/`pSX_1_13`/`\emulator\`；缺文件应是 null/缺失提示，而不是静默改用开发树路径。`verify.ps1` 已内置该检查（`launcher:nodev`）。
9. **profile id（P7）**：`DQ4Launcher.exe --list-profiles --json` 的每个 id/alias 必须能在 `catalog.json`/`mapping-profiles.csv` 找到；UI 的 6 个档必须全部由 launcher 实现（`launcher:coverage-ui` PASS）。

---

## 13. 风险 / 待决

| 风险 | 说明 | 缓解 |
|---|---|---|
| 游戏写回覆盖 launcher 值 | 游戏关窗整文件重写；若 launcher 只写 CLI 不落 INI，则仅本次生效 | 需要持久的键（scale/volume/键位/quick_slot）由 launcher merge 白名单写 INI；游戏写回值即加载值，不丢 |
| 当前 exe 面板仍可改显示/声音/操作/游戏页 | 删页（P2）未完成，用户可能两边改 | 冲突规则 §6.3；删页后无歧义 |
| `state_dir` 只读 | 用户明确要求“即时存档目录进启动器”，但 exe 无 hook | P1；在此之前 UI 明确标注“由游戏固定为 save\states” |
| 记忆卡双卡 + CN/JP 混卡 | 用户换卡后即时存档跨镜像读档会错乱（游戏已知限制） | 启动器在 profile/路径变化时提示；文档写明不要跨镜像/跨模式读即时存档 |
| `extra_args` 注入 | 专家参数可覆盖一切 | 仅高级页、需确认、写日志、恢复默认可清空 |
| 旧 framework exe 参数不兼容 | 旧 exe unknown arg 直接退出 | profile 固定省略新参数；启动器启动前校验 |
| wide 暂停 | 7 个 wide profile 不在 UI，但 advanced\ 旧 CMD 仍可启动 | 文档标注“不推荐/不验收”；verify 只校验映射，不承诺行为 |
| 打包脚本误写 live | 脚本可覆盖 `D:\DQ4_PC_CN` | 输出目录强制在 `build\tmp\launcher-config\`；deploy 默认 dry-run + 备份 + 白名单 |

---

## 附录 A：证据与哈希

- 基准 exe：`D:\DQ4_PC_CN\dq4pc.exe`，sha256 `53B5833CA5BD3E0CE01812F86929B024E9E4CD4C2CC87732F95F66225B71A538`，166,164,582 B；与 `build\tmp\final-ui-all-merge\bin\final\dq4pc.exe` 哈希一致（`Get-FileHash` 实测）。
- CLI 解析器来源：`build\tmp\final-ui-all-merge\build\src\program.cs`（该 exe 的源码树；`--` 参数 160 个，由 `gen-mapping.ps1` 正则提取并与映射表交叉校验）。
- 旧 CMD 基准：`D:\DQ4_PC_CN\advanced\*.cmd` 32 个（2026-12-08 12:22 时点），`_dq4env.cmd` 6,152 B。
- 游戏 INI：`D:\DQ4_PC_CN\save\dq4pc.ini` 866 B（2026-12-08 12:13）；默认键表来自 live `docs\USAGE.md` §5。
- 生成清单：`spec\gen-report.txt`；自检：`spec\verify-report.txt`（由 `tools\verify.ps1` 生成）。

## 附录 B：本目录文件索引

| 路径 | 内容 |
|---|---|
| `spec\launcher-config-spec.md` | 本文件（契约） |
| `spec\launcher.ini` | 默认配置模板（80 键） |
| `spec\catalog-data.json` | 单一事实来源（人工维护） |
| `spec\catalog.json` | 归一化机器可读目录（生成） |
| `spec\mapping-profiles.csv` | 34 行 profile → 旧 CMD/CLI/env 映射（生成） |
| `spec\mapping-settings.csv` | 67 行设置项矩阵（生成） |
| `spec\mapping-args.csv` | 160 行 exe CLI 参数表（生成） |
| `spec\profile-commands.txt` | 每个 profile 的命令行模板（生成） |
| `spec\gen-report.txt` / `spec\verify-report.txt` | 生成/校验日志 |
| `tools\gen-mapping.ps1` | 生成 CSV/catalog/命令模板 + 交叉校验 |
| `tools\resolve-command.ps1` | 参考配置解析器：launcher.ini → argv/env/INI merge（dry-run 默认） |
| `tools\verify.ps1` | 独立验收脚本（结构/旧 CMD 对照/参数/解析/打包） |
| `tools\package.ps1` | 生成 dist staging + MANIFEST/SHA256SUMS/VERSION |
| `tools\deploy.ps1` | 部署/回滚（dry-run 默认 + 备份 + manifest） |
| `tools\make-shortcuts.ps1` | 桌面/开始菜单快捷方式（dry-run 默认） |
| `dist\` | 打包 staging（生成；含 `pack-root\`、MANIFEST、SHA256SUMS、VERSION） |
| `README.md` / `REPORT.md` | 交付索引 / 任务报告 |
