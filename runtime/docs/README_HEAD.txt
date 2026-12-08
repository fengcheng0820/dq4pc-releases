DQ4 PC 汉化重译版 · FINAL 候选（取名按键 + 同进程回标题 + 菜单排版合并包）
================================================================

版本：FINAL-UI（FINAL24 + namefix + name8 + font1atlas v2 + font2partial v3 + nameui-clean + settings-rework）
      + nameflow-keys（取名按键线）+ nameflow-title（取消/空名同进程回标题）+ menu-layout-fix（font2 S2 误命中修复）
日期：2026-12-07
候选 exe：dq4pc.exe
  sha256 A4739735377CD2F217CD521F0DD1C63FE0470733833CD1C2B5B9F6F7E0E48821
  165,976,166 B（SC/R2R，自包含 .NET 8，0 warning / 0 error）

本包 = menu-layout-fix 候选包骨架（= FINAL-UI 包 + menu-layout-fix 文档层）+ 本次 NAME+MENU 合并：
  * 新 dq4pc.exe + 重生成的 SHA256SUMS.txt
  * 新 save\states\title_game_cn.bin / title_game_jp.bin（回标题用的标题帧快照，必须随包）
  * docs 新增：FINAL_NAME_MENU_MERGE_REPORT.md / FINAL_NAME_MENU_VERIFICATION.md /
    FINAL_NAME_MENU_DEPLOY_ROLLBACK.md、NAMEFLOW_KEYS_REPORT.md / NAMEFLOW_KEYS_ROLLBACK.md /
    NAMEFLOW_TITLE_REPORT.md，docs\patches\ 新增 final_name_menu_vs_finalui.patch、
    final_name_menu_vs_nameflow_title_merge.patch、nameinput_title_block.cs.txt，
    docs\evidence\ 新增标题菜单/回标题/P0 三窗 A/B 截图
  * 其余骨架（data / fontdb / cntext / save 记忆卡 / textures / 启动器 / 历史文档）与
    menu-layout-fix 包逐字节相同；未改译文、字库、cntext、uitranslate、镜像、侧车。

合并内容（相对 FINAL-UI 709EF3AE，只改 5 个源码文件）：
  * nameflow-keys（src\nameinput.cs）——取名覆盖层按键线：默认名面板、取消阶梯
    （拼音→单字→空）、子面板关闭、8 字城镇名、mode8 fail-safe；离屏自检 177 项。
  * nameflow-title（src\nametitlereturn.cs 新增 + win.cs/program.cs 各 1 行接线 + nameinput.cs 回标题块）
    ——空名/取消时**同进程** Savestate.Load 一个无记忆卡的「标题菜单帧」快照回标题：
    不重启进程、不弹窗、不写记忆卡、不自动存档、不创建冒险书；读档后 SPU/引擎/GPU/输入/窗口
    全量 resync 并把用户记忆卡对象原字节插回；无快照时优雅降级 boot 快照/原生假名输入。
    键盘 ESC 与手柄取消（空名）都走同一 seam `NameInputNative.RequestReturnToTitle()`。
  * menu-layout-fix（src\f2menu12.cs）——font2partial S2 误命中修复：战斗道具/装备/咒文列表+说明窗、
    早期单人战斗主指令窗、消息速度提示窗回原生 8px；完整 6 指令战斗窗 12px 保持不变。

【部署】
  1. 目标为 FINAL-UI / menu-layout-fix / namefont / FINAL24 包时：用本包 dq4pc.exe 覆盖同名文件即可，
     data\ / save\dq4_cn*.mcr / textures\ / 启动器均无需替换。
  2. **必须**把本包 save\states\title_game_cn.bin（和 title_game_jp.bin）放到 <游戏根>\save\states\；
     缺快照不会崩，但回标题会降级为 boot 快照（重放开场约 40s，日志 level=boot title=0）。
  3. 设置保存在 <游戏根>\save\dq4pc.ini；旧 INI 可直接沿用。
【回退】
  * 整包回退：恢复上一版 dq4pc.exe 即可（FINAL-UI = 709EF3AE…，menu-layout-fix = 372D40C5…）。
  * 运行期开关：DQ4_F2MENU12=0（菜单 12px 全关）/ DQ4_F2MENU12_WINS=S1,S3,S10（S2 回 8px）；
    DQ4_NAMEINT_ESC_NATIVE=1（ESC 回旧「取消到原生假名」语义，做 A/B）；
    DQ4_TITLE_STATE=<路径>（覆盖标题快照路径）。详见 docs\FINAL_NAME_MENU_DEPLOY_ROLLBACK.md。
【验收】（本合并实测）
  panel-selftest 172/0；name-input-shot 177/0；nameflow 20/20；name8 25/25；
  回标题门禁 62/0（键盘 ESC / 手柄取消空名 / 双卡 / 取消阶梯 / 回标题后同进程再开取名 / 无快照降级）；
  P0 三窗与关闭 S2 逐像素 0 差（战斗道具/早期主指令/速度提示）；完整 6 指令窗与 FINAL-UI 0 差；
  S1/S3/S10/status 与 FINAL-UI 逐帧 0 差；CN 5/5 × 1x/1x_soft/4x/8x；JP 标题 5/5 逐字节；
  F5/F9 双卡 FAILS=0 卡 sha 不变；F8 中日切换逐帧收敛；窗口 1x/4x 回标题通过；
  空载窗口 fps 1x/4x/8x/wide4x/wide6x = 60.0/60.0/59.8/60.0/60.2（等静默窗口重测），
  零拷贝 present 探针 mismatch_px=0。
  详见 docs\FINAL_NAME_MENU_VERIFICATION.md / docs\FINAL_NAME_MENU_MERGE_REPORT.md。
【已知文本缺口（本合并未改）】
  速度提示窗记录 48B067AB/48B06799（はやい/おそい）仍是 raw 日文（文本线）；
  CN 标题菜单重绘只覆盖原生 3 行，JP 第 4 项 せっていをかえる 不在 CN 重绘表（窗口/探针模式下
  第 4 行由 PC 设置入口注入为「更改设定」，正常游玩显示 4 行中文）；设置面板「游」字毛刺为既有问题。

================================================================
以下为 menu-layout-fix / FINAL-UI / FINAL24 官方 README 原文（本包在其基础上继续合并）：
================================================================

