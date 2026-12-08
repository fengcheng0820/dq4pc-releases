# 从旧启动器迁移到 DQ4Launcher（迁移说明）

本包之前用 `play_cn*.cmd`（双击命令行窗口启动）启动游戏；现在改为图形启动器 `DQ4Launcher.exe`。
**旧启动器没有被删除**，全部原样保留在 `advanced\`，任何新旧对照、回退、排障都可以继续用。
本次迁移**不改动** `save\`（记忆卡/即时存档/游戏设置）与 `game\`（BIOS/镜像）。

## 1. 迁移步骤（用户侧）

1. 关闭正在运行的游戏（窗口 X）。
2. 覆盖安装新包（或让维护者执行部署脚本）；安装只替换程序与数据，不写 `save\`、`game\`。
3. 第一次双击 `DQ4Launcher.exe`：
   - 若包根没有 `launcher.ini`，启动器会从现有 `save\dq4pc.ini` 读取已知设置（窗口缩放、音量、键位等）
     初始化 `launcher.ini`，再补齐默认值 —— 不会把你之前的设置重置。
   - 首页显示迁移提示；旧 `advanced\` 入口仍在。
4. 选一个档位启动。你以前双击哪个 CMD，就选对应的档位（见下表）。

## 2. 旧启动器 → 启动器档位对照

| 以前双击 | 现在选 | 说明 |
|---|---|---|
| `play_cn.cmd` | 默认 GL 1x | 推荐默认，零 opt-in |
| `play_cn_ds.cmd` | DuckStation 1x | DS 原生 1x |
| `play_cn_quality.cmd` | 高清 4x | DS 真 4x |
| `play_cn_8x.cmd` | 极致 8x | DS 真 8x（低端机慎用） |
| `play_cn_soft.cmd` | 兼容（软件渲染） | 无 GPU/DLL 依赖 |
| `play_cn_lowend.cmd` | 低端自适应 | 4x 起步自动降档 |
| `play_cn_legacy_spu.cmd` | 高级 → 旧 C# SPU | FINAL17 音色 |
| `play_cn_pgxp.cmd` | 高级 → PGXP | 模拟器观感 A/B |
| `play_cn_fmv.cmd` / `play_cn_fmv8x.cmd` | 高级 → FMV 4x / 8x | 显示层放大 |
| `play_cn_fmv_hires2/4.cmd` | 高级 → FMV 真 2x/4x | MDEC 高倍解码 |
| `play_cn_textures.cmd` / `play_cn_texpost.cmd` | 高级 → 纹理替换 / 纹理+锐化 | opt-in |
| `play_cn_postfx_sharpen.cmd` | 高级 → 显示链锐化 | opt-in |
| `play_cn_8x_async.cmd` / `play_cn_8x_cpu.cmd` | 高级 → 8x CPU 回退 | 零拷贝不可用时 |
| `play_cn_43control.cmd` | 高级 → 4:3 对照 | 从 wide 实验回 4:3 |
| `play_cn_wide*.cmd` | **不提供**（wide 实验暂停） | 仍可用 `advanced\` 原 CMD |
| `diag_4x_*.cmd` | 启动器「诊断」/ 高级诊断档 | 输出写 logs\ |

## 3. 设置存放与冲突规则（重要）

- `launcher.ini`（包根）：启动器独占。画质档位、路径、语言偏好、音量、键位、安全/诊断状态都在这里。
  首次运行生成；**升级不覆盖已存在的文件**。
- `save\dq4pc.ini`：游戏独占。游戏在关窗/关设置面板/F7 切槽时会整文件重写。
  启动器启动前只按白名单更新自己负责且游戏已知的键（`[display] scale/fullscreen/fps_limit`、
  `[audio] master/mute/buffer_ms/output/buffers/spu`、`[ui] hud/fps/panel_key_f10`、
  `[control] 14 键位`、`[game] quick_slot/autosave_exit/ff_multiplier/ff_hold/fast_boot`、
  `[general] language`），保留其余行/注释/未知键。启动器私有配置**永远不写进** `dq4pc.ini`。
- 优先级：显式 CLI 参数 > 启动器写入的 INI 值 > 游戏 INI 原值 > 内置默认。
- 游戏运行中你在游戏内改的语言（F8）/语言面板会写回 INI，下次启动启动器会尊重它（语言默认「跟随游戏内设置」）。

## 4. 常见迁移问题

**Q: 我的窗口缩放/音量/键位会不会丢？**
A: 不会。首次运行从 `save\dq4pc.ini` 读入；之后由启动器管理并在启动前写回同一个 INI。

**Q: 记忆卡/即时存档位置变了吗？**
A: 默认不变：`save\dq4_cn.mcr` / `save\dq4_cn2.mcr`、`save\states\`。启动器里可以改路径（`[paths]`），
改了以后旧的卡/存档文件不会自动搬走，需要手动移动并在启动器里指向新位置。

**Q: 我想用旧的命令行启动器？**
A: 直接双击 `advanced\play_cn*.cmd`，和以前完全一样（`_dq4env.cmd` 仍在包根）。

**Q: wide 宽屏呢？**
A: 按用户指令暂停，启动器不提供；`advanced\play_cn_wide*.cmd` 保留原样但不推荐、不验收。

**Q: 升级时会不会覆盖我的设置？**
A: 部署脚本不写 `launcher.ini`（已存在时）、不写 `save\`、不写 `game\`（除非显式 `-IncludeGame`）。
每次部署都会在 `backup\deploy-<时间>\` 留可回滚备份。

**Q: 启动器坏了怎么回到旧方式？**
A: 继续用 `advanced\` 旧 CMD；或 `tools\deploy.ps1 -Rollback <deploy-manifest.json>` 回退整包。
