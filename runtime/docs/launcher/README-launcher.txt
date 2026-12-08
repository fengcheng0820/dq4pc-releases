DQ4 PC 汉化版 · 启动器（DQ4Launcher）
=====================================

这个包把以前的 play_cn*.cmd 命令行启动方式，换成了一个图形启动器。
旧启动器没有删除，全部保留在 advanced\ 目录，启动器出问题时可以直接用。

一、怎么玩
----------
1. 双击包根目录的 DQ4Launcher.exe（或桌面快捷方式「DQ4 汉化版」）。
2. 第一次运行会生成 launcher.ini（启动器设置）并显示使用说明。
   它不会覆盖你的存档：save\ 里的记忆卡、即时存档、游戏设置都不动。
3. 选一个画面档位，点「启动」：
   - 默认 GL 1x        —— 推荐，兼容性最好（原来的 play_cn.cmd）
   - DuckStation 1x    —— DS 原生 1x（play_cn_ds.cmd）
   - 高清 4x / 8x      —— DS 真 4x / 8x（play_cn_quality.cmd / play_cn_8x.cmd）
   - 兼容（软件渲染）  —— 没有可用 GPU 时（play_cn_soft.cmd）
   - 低端自适应        —— 4x 起步自动降档（play_cn_lowend.cmd）
   高级区还有 FMV 高清、PGXP、纹理替换、旧 SPU、8x 回退、framework 旧版等（对应 advanced\ 里同名旧 CMD）。
4. 游戏内热键不变：
   F2 截图 / F3 快进 / F4 暂停 / F5 即时存档 / F7 切即时存档槽 / F8 中日文切换 /
   F9 读即时存档 / F10 设置（语言/开发菜单/作弊）/ F11 或 Alt+Enter 全屏 / F12 重载纹理
5. 退出请点窗口右上角 X。ESC 在游戏里不退出。

二、设置存在哪
--------------
- launcher.ini（包根）：启动器自己的设置（画面档位、路径、语言、音量、键位、安全/诊断状态）。
  升级/覆盖安装不会覆盖已存在的 launcher.ini。
- save\dq4pc.ini：游戏设置（游戏也会写）。启动器启动前只更新自己负责的已知键，
  保留其它内容；游戏运行中启动器不碰它。
- save\dq4_cn.mcr、save\dq4_cn2.mcr：1/2 号记忆卡（游戏正式存档）。
- save\states\slot0..9.bin：F5/F9 即时存档；save\states\autosave.bin：退出自动存档（若开启）。
- 升级/回退永远不要删除 save\ 和 game\ 里的镜像。

三、出问题怎么办
----------------
1. 游戏起不来 / 花屏 / 卡死：
   启动器里选「安全模式」（软件渲染 1x，不读启动快照、不读写游戏设置），
   或直接双击 advanced\play_cn_soft.cmd。
2. 设置改坏了：
   启动器「恢复默认」（会先备份 launcher.ini）；
   游戏设置异常时用「备份并重建游戏设置」（备份 save\dq4pc.ini 后由游戏重建）。
3. 启动器本身打不开：
   用 advanced\ 里的旧 CMD，功能与以前完全一致。
4. 诊断报告：
   启动器「诊断」或 DQ4Launcher.exe -diag，会生成 logs\launcher-diag-*.txt，可发给维护者。

四、目录说明
------------
advanced\   旧启动器（原样保留，fallback 用）
game\       BIOS（Scph1001.bin）+ 日版原盘镜像（DQ4_JP.img）
data\       中文文本侧车（cntext）、扩展字库（fontdb）、取名数据（nameinput）
textures\   纹理替换包（默认空；纹理替换预设用）
save\       存档与设置（升级不覆盖）
logs\       启动器/游戏日志（运行后生成）
docs\launcher\  本说明、迁移说明、打包说明

五、版本与校验
--------------
见包根 VERSION.txt、MANIFEST.csv、SHA256SUMS.txt。
DQ4Launcher.exe 与 dq4pc.exe 的 sha256 都会记录在里面。
