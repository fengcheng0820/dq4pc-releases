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

以下为 menu-layout-fix / FINAL-UI / FINAL24 官方 README 原文（本包在其基础上继续合并）：
================================================================

DQ4 PC 汉化重译版 · FINAL-UI 候选（发布候选包）
================================================================

版本：FINAL24 + namefix + name8 + font1atlas v2 + font2partial v3 + nameui-clean + settings-rework
日期：2026-12-07
候选 exe：dq4pc.exe
  sha256 709EF3AE427E5E140EA9CCD40B85061DAD9937817EF4ADFCA7803CECF3367686
  165,914,733 B（SC/R2R，自包含 .NET 8，0 warning / 0 error）

本包 = FINAL-UI 候选，共 84 文件：
  * 76 文件骨架 = nameui-clean C65 包的非 exe/SHA 文件（data / fontdb / cntext / save / textures /
    启动器 / 历史文档，与 FINAL24 逐字节相同；其中 README.txt 已更新为 FINAL-UI 头）
  * 新 dq4pc.exe + 重生成的 SHA256SUMS.txt
  * 新增 6 个文件：docs\FINAL_UI_MERGE_REPORT.md、docs\FINAL_UI_VERIFICATION.md、
    docs\FINAL_UI_DEPLOY_ROLLBACK.md 与 docs\patches\ 下 3 个 patch（final_ui / settings_rework /
    nameinput_cleanup）。

候选 = C65 树（FINAL24 + namefix + name8 + font1atlas v2 + font2partial v3 + nameui-clean）
  + settings-rework（只改 src/settings.cs + src/win.cs，逐 hunk 合并 47/47，0 rejected）
本次合并只新增 settings.cs / win.cs 两文件差异；nameinput/font 修复逐字节保留。

  继承自 C65：
  * namefix —— 取名修复：空名默认名跟随原生性别（男=索罗/女=索菲亚）；性别窗/记忆卡 prompt
    背景为干净 CN 底图；CN 覆盖层 ESC 不回退原生假名（DQ4_NAMEINT_ESC_NATIVE=1 可 A/B）。
  * name8 —— 移民町 8 字中文取名：mode-aware 4/8、8 槽 16B、无性别窗、7 字拒绝。
  * font1atlas v2 —— 菜单/窗口首帧串字修复（帧感知 LRU + 双 plane；slots=98 evict=0）。
  * font2partial v3 —— 5 个安全窗口默认 12px（主指令/战斗指令/作战/冒险之书·标题/教堂服务）；
    DQ4_F2MENU12=0 一键逐像素回退。
  * nameui-clean —— 取名界面图标/提示/功能精简（删 22 类无用/重复/错绑定项，保留全部核心操作；
    自检 136 项）。

  新增（settings-rework 设置面板重做）：
  * 6 页面板：显示 / 画面 / 声音 / 操作 / 游戏 / 作弊（「关于」删除；「金手指」改名「作弊」并移到最后）。
  * 面板行表按 settings-audit 精简（不常用/重复/仅 CLI 项移出面板；底层 INI/CLI/env 能力全保留）。
  * 所有改动会话内暂存（即时预览、不写盘）；关闭面板弹「保存更改？」是/否/取消（默认是）：
    是=提交写盘；否=按打开面板时快照回滚（含键位/缩放/全屏/音量/画面/作弊）；取消=留在面板。
  * 4 个动作项独立确认：立即存档（默认是）/ 读取存档（默认否）/ 恢复默认（默认否）/
    全部关闭作弊（默认否）；新增「恢复默认」动作（真正生效，保留运行期渲染器探测状态）。
  * 修复 HUD 半即时（无需重启）；渲染器 CLI 锁定时只读+灰显；GPU 过滤/抖动仅 GPU 路径灰显；
    宽屏仅软件路径灰显；PGXP 收为 关闭/开/开+裁剪。

【部署】目标为 FINAL24 / namefont / nameui-clean 包时，只需用本包 dq4pc.exe 覆盖同名文件；
gpu_ds.dll / spu_ds.dll / data / save / textures / 启动器均无需替换。
  设置保存在 <游戏根>\save\dq4pc.ini；旧 INI 可直接沿用（旧键语义不变）。
【回退】见 docs\FINAL_UI_DEPLOY_ROLLBACK.md：恢复备份 exe 即可（上一版 C65 = C65AAD13…，
FINAL24 = 085D4B5F…）；运行期开关 DQ4_F2MENU12=0 / DQ4_NAMEINT_ESC_NATIVE=1 等见文档 §2.2。
【验收】panel-selftest 172、nameui 136、CN 5/5×4 档（结束帧四档一致）、JP title 逐字节、
menu townC 强度窗首帧 321/321、font2 9 场景区外 0 变化 + 1288/1288 帧参考全等、nameflow 20/20、
name8 25/25、ESC 9/9、F5/F9+双卡、窗口 60fps + F2 尺寸矩阵、设置逐项生效抽查 —— 全绿。
详见 docs\FINAL_UI_VERIFICATION.md / docs\FINAL_UI_MERGE_REPORT.md。
【已知既有问题】语言 INI 持久化、退出自动存档转场静默跳过、面板改键只写单键、F10 文档与代码
默认值不一致（docs/USAGE.md）、DS quickstate 退出码 0xC0000005 —— 均为 FINAL24 既有，未改。

================================================================
以下为 FINAL24 官方 README 原文（本包在其基础上合并上述候选）：
================================================================

DQ4 PC 重译版 FINAL24（FINAL23 + P0/P1/P2/P0-F5/P4/P3/P5 合并）
================================================================

版本：FINAL24（合并候选；本目录为可直接运行的完整包骨架）
日期：2026-12-07
组成：FINAL23 官方包 + 以下已验收候选的合并（逐 hunk 合并，0 rejected）：

  * P0  bit26 根因修复（GPUSTAT.26 = “可接收命令字” / GP0 立即执行 / CAP 覆盖退役）
        - 战斗转场 CD 流恢复连续（DS 1.6-2.1 s，与 GL/软件一致，不再 9 s 碎片化）
        - 回退：DQ4_GPU_LEGACY=1 / DQ4_DS_BIT26=0
  * P1  字形上传重放（战斗胜利句「打倒了魔物群！」不再缺字/错位）
        - 回退：DQ4_GLYPH_REPLAY=0
  * P2  战斗/世界地图真 16:9（帧缓冲页对 256/512 → 0/432 重映射 + GTE 真 FOV）
        - 1x = 426x240，4x = 1704x960；UI 原生像素 +85 居中；菜单/胜利/对话/教堂/序章/标题/FMV 自动 4:3
        - 需要 --gpu-ds-wide expand（启动器 play_cn_widebattle_1x/4x.cmd）
        - 回退：不传 wide 参数 = 完全 4:3（play_cn_43control.cmd）
  * P0-F5 F5 即时存档保护（转场/读盘/画面切换/换图窗口拒绝落盘 + 原子保存/备份轮换）
        - 读档校验 + 坏档自动回退 .prev + 转场旧档 CD 归一化 + 坏档存活探针自动恢复
        - 回退：DQ4_F5GUARD=0；诊断：DQ4_HANGWATCH=2
  * P4  wide 4x/6x 默认 GPU 零拷贝 present（失败自动回退 CPU worker）+ 低端自适应输出倍率
        - 自适应：4x→2x→1x 自动降档（窗口尺寸不变），负载恢复后逐级升回；DQ4_ADAPTIVE=0 关闭
        - 回退：DQ4_ZEROCOPY=0
  * P3  声音设备兼容（WASAPI shared/exclusive、设备热切换、高质量 sinc 重采样、waveOut 看门狗）
        - 默认 auto = WASAPI shared → 失败回退 waveOut；DQ4_AUDIO_BACKEND=waveout 强制旧后端
  * P5  设置面板统一（SPU 音色/音频输出/缓冲深度/转场修复/零拷贝 5 项 + INI 持久化 + --spu-native）
        - F10 打开设置面板；全部项重启生效；面板自测 140/0

包级说明（相对 FINAL23 包）
---------------------------
  * 根目录新增 uitranslate.bin（376 B，sha256 7E22C1CB…，与 data\cntext\uitranslate.bin 相同）。
  * 所有 .cmd（含 _dq4env.cmd / advanced\*.cmd）统一为 CRLF，避免 cmd.exe 解析混行尾出错。
  * 本包已包含 FINAL23 的 9 个根启动器与 15 个 advanced 启动器（D 现场若缺少 play_cn_fmv /
    framework / soft / wide4x / wide6x 五个，可直接从本包复制）。
  * 新增启动器：
      play_cn_lowend.cmd        低端自适应（4x 起步，自动 4x/2x/1x）
      play_cn_widebattle_1x.cmd 战斗真 16:9，1x 426x240
      play_cn_widebattle_4x.cmd 战斗真 16:9，4x 1704x960
      play_cn_43control.cmd     4:3 对照/回退（不启用 wide）
  * game\（BIOS/镜像）不随包提供：放到 <root>\game\ 或设置 DQ4_BIOS / DQ4_IMAGE。

验证
----
  * 5 档 CN 验收（1x/1x_soft/4x/8x/wide4x/wide6x）全部 PASS 5/5，结束帧与 FINAL23 逐值一致。
  * 1x/1x_soft/4x/8x 像素与 FINAL23 参考逐字节对比；wide4x/wide6x 的非战斗场景逐字节一致，
    战斗场景按 P2 设计为 1704x960/2556x1440 宽屏帧 + 自动 4:3 帧。
  * JP 标题、战斗胜利字形、转场 1.6-2.1 s、F5/F9+双卡、F5 转场保护/坏档回退、nameflow、
    wide 零拷贝逐像素对拍、自适应降档/恢复、WASAPI/waveOut/切设备/60 s soak、4x/8x/wide 60 fps
    的 FINAL24 实测结果见 docs\FINAL24_VERIFICATION.md 与 REPORT（build\tmp\final24merge\REPORT.md）。
  * 完整合并/冲突决策见 docs\FINAL24_MERGE_NOTES.md，部署/回退见 docs\FINAL24_DEPLOY_ROLLBACK.md。

----------------------------------------------------------------
以下为 FINAL23 原 README（仍适用；FINAL24 只做上述增量）
----------------------------------------------------------------

DQ4 PC 重译版 FINAL23（个人自用，音频输出稳定性/音质修复版）
=========================================================

FINAL22 基座 + audiofix（独立音频输出线程 / 深水位 / 重采样反馈）源码级合并：

  * audiofix（本版新增）设备输出级重构（src\audio.cs 单文件，22 hunk）：
      - 独立输出线程 dq4-audio-out（默认 Highest）：模拟线程只把 2048 帧 batch memcpy 进
        ring 并唤醒输出线程；waveOut 提交不再发生在模拟/SPU 合成线程上，present/GC/场景
        加载/战斗转场占用主线程时不再让设备队列断粮（>46ms 卡顿 -> 声卡插静音）。
      - 设备队列启动预填 3x2048 = 139ms（DQ4_AUDIO_BUFFERS 可调 1..4），启动风暴/加载尖峰
        被 139ms 队列 + 约 372ms ring 吸收；开播前丢弃启动积压（startupDrops，从未播出）。
      - 重采样反馈改为 "ring + 设备在途" 总量的 EMA 平滑控制（目标 = 队列+1 batch），
        消除 FINAL21/FINAL22 的 +0.5% 钳顶单向排水极限环（约每 8.6s 一次跳过提交）。
      - 保留 spunative-align 的跨 buffer 连续重采样相位（每个 46.4ms 边界不再重启相位）。
      - 回退：DQ4_AUDIO_OUTPUT=legacy 恢复 FINAL21/FINAL22 原输出路径；另有
        DQ4_AUDIO_BUFFERS / DQ4_AUDIO_RESAMPLE / DQ4_AUDIO_THREAD_PRIORITY / DQ4_AUDIO_STATS。
  * FINAL22 基座（本版全部保留、行为未变）：
      - battlemsg-fix   战斗胜利后消息行旧字形（「伤害！！莱安受」）修复；
      - battletrans-fix 战斗转场旋转特效过长修复（DS 下 ~7-10.7s -> ~1.7s）；
      - langtoggle      F8 运行时中日文切换；
      - spunative-align native SPU 安全性（IRQ 不投递在 COP2/GTE 指令上）+ 连续重采样；
      - shopres-fix     商店数量单位日文残留修复（uitranslate.bin 376B）。

FINAL23 包内 exe / gpu_ds.dll / spu_ds.dll / data\（v160）与 FINAL22 的关系
-------------------------------------------------------------------------
  * 只有 exe 重新构建（FINAL22 src + audiofix audio.cs，SC/R2R .NET 8）。
  * gpu_ds.dll（A803829C…）与 spu_ds.dll（EF7DBC31…）与 FINAL22/FINAL21 包逐字节相同（未改）。
  * data\cntext\cntext_inject.bin（v160 94876D87…）与 FINAL22 相同；uitranslate.bin 为
    shopres-fix 的 376B 表；fontdb 相同。
  * 1x CN 验收与 FINAL21 官方包逐字节相同（97/97）；4x/8x 96/97（唯一差异为 cap 修复带来的
    存档场景 1 帧相位差，见 docs\FINAL23_VERIFICATION.md）。

默认启动（零 opt-in，native SPU 默认）：
    play_cn.cmd                 GL 渲染器 + 1x 输出 + native SPU
    play_cn_ds.cmd              DS GPU 1x（转场已提速 + 战斗消息字形修复）
    play_cn_quality.cmd         真 4x scanout（1024x960）+ 异步 PBO/worker（推荐画质档）
    play_cn_soft.cmd            软件渲染 1x 回退
    play_cn_framework.cmd       旧 .NET 框架回退（需自备 dq4pc_framework.exe）
    play_cn_8x.cmd              真 8x 零拷贝（2048x1920，锁 60；F2 截图 2048x1920）
    play_cn_wide4x.cmd          真 16:9 FOV + 4x（1704x960；BGRA 直出 + worker）
    play_cn_wide6x.cmd          真 16:9 FOV + 6x（2556x1440）
    play_cn_fmv.cmd             FMV/480i 显示层 4x

advanced\（进阶/回退，可选）：
    play_cn_pgxp.cmd            4x + PGXP
    play_cn_wide1x.cmd          真 16:9 FOV 1x（426x240）
    play_cn_wide4x_zc.cmd       wide 4x 零拷贝 GPU 直呈（DQ4_ZEROCOPY=1，opt-in）
    play_cn_wide6x_zc.cmd       wide 6x 零拷贝 GPU 直呈（opt-in）
    play_cn_fmv8x.cmd           FMV/480i 显示层 8x（受 2560x1920 上限 clamp）
    play_cn_legacy_spu.cmd      FINAL17 逐字节声音（--spu-compat）
    play_cn_fmv_hires2.cmd      真 2x MDEC 解码（--fmv-hires 2，640x480）
    play_cn_fmv_hires4.cmd      真 4x MDEC 解码（--fmv-hires 4，1280x960）
    play_cn_textures.cmd        纹理替换（默认 CN guard 保护字体/文字页；F12 重载）
    play_cn_postfx_sharpen.cmd  显示链锐化（文字更锐，不糊）
    play_cn_texpost.cmd         纹理替换 + 锐化 + 2x present
    play_cn_quality_ab_box.cmd  A/B 对照：4x + box 回读 + 高倍回读关
    play_cn_quality_ur_off.cmd  A/B 对照：4x + nearest 回读 + 高倍回读关
    play_cn_8x_async.cmd        8x + 异步 CPU 回读（DQ4_ZEROCOPY=0）
    play_cn_8x_cpu.cmd          8x + 同步 CPU 回读（DQ4_ZEROCOPY=0 + DQ4_DS_PRESENT_WORKER=0）

热键（FINAL23）：
    F8          CN <-> JP 运行时切换（无需重启；当前消息保持原语言，下一句/下一次重绘生效）
    Ctrl+F8     原 displayfx 预设循环（过滤/放置）
    F2 截图 / F3 快进 / F5 即时存 / F9 即时读 / F11 全屏 / ESC 退出确认（默认「否」）
    设置面板「游戏→语言」= F8 同一机制（关闭面板后下一帧生效）

所有启动器支持：
    -dry-run     只打印将执行的命令，不启动游戏
    -nopause     退出前不暂停（脚本/批量用）
单实例保护、双卡、包内 data\ 布局自动识别。主启动器不强制 legacy SPU（native 为默认）。

音频（FINAL23 重点）
--------------------
    默认：独立输出线程 + 3x2048 设备预填（139ms）+ 总量 EMA 重采样反馈。
    听感目标：present/GC/加载/战斗转场卡顿时不断音；无 46ms 周期 click。
    诊断：关闭窗口时 save\audio_diag.txt 的 `output:` 行与 `[audio] audiofix stats:` 行：
          deviceIdle 高 = 设备队列断粮（硬件插静音）
          underruns 高 = SPU 合成跟不上
          stalls/deviceStall 高 = 驱动停转（安静设备偶见 20-25ms 单次，属 position 更新粒度）
    回退：set DQ4_AUDIO_OUTPUT=legacy     （恢复 FINAL21/FINAL22 原输出级，A/B 用）
          set DQ4_AUDIO_BUFFERS=1|2|3|4   （设备队列深度，默认 3）
          set DQ4_AUDIO_RESAMPLE=0        （关闭重采样速率微调）
          set DQ4_AUDIO_THREAD_PRIORITY=1|0（输出线程优先级 AboveNormal / Normal）
          set DQ4_AUDIO_STATS=0           （关闭 5ms 设备位置采样线程/统计）

性能档位（本机 Intel Core Ultra 7 155H / Arc iGPU，实测口径见 docs\FINAL23_VERIFICATION.md）
--------
    1x         60Hz（像素与 FINAL21 官方包逐字节相同；native SPU 默认）
    4x         60Hz（异步 worker）
    4x + PGXP  60Hz（异步 worker）
    6x         60Hz（异步 worker）
    8x         60Hz（零拷贝 GPU 直呈；F2 = 2048x1920）
    wide4x     60Hz 级（BGRA 直出 + worker）
    wide6x     60Hz 级（F2 = 2556x1440）

回退开关（全部无需重编）
--------
    音频输出级回 FINAL21/FINAL22 原行为            set DQ4_AUDIO_OUTPUT=legacy
    音频设备队列深度                                set DQ4_AUDIO_BUFFERS=3
    转场 cap 修复关闭（回 FINAL21 2 帧 look-ahead）  set DQ4_BT_DS_CAPFIX=0
    显式 GPU look-ahead 上限                          set DQ4_DS_TIMING_CAP=<cycles>
    native SPU 关闭（legacy C# SPU）                   set DQ4_SPU_COMPAT=1 / --spu-compat
    读档 pad 中性化关闭                                set DQ4_STATE_KEEP_PAD=1
    CPU 优化全关                                       set DQ4_CPU_OPT=0
    wide BGRA 直出关                                   set DQ4_WIDE_BGRA=0
    wide present worker 关                             set DQ4_DS_WIDE_WORKER=0
    1x native 两阶段回读关                             set DQ4_DS_NATIVE_ASYNC=0
    8x 关闭零拷贝                                       set DQ4_ZEROCOPY=0
    关闭 DLL present worker                            set DQ4_DS_PRESENT_WORKER=0
    关闭异步 capture                                   set DQ4_DS_ASYNC_SCANOUT=0
    关闭 Intel PBO 异步                                set DQ4_DS_PBO=0
    菜单回读回退 box                                   set DQ4_DS_VRAM_READ=box
    菜单真高倍回读关闭                                 set DQ4_DS_UPSCALED_READBACK=0
    FMV 真高倍解码                                     去掉 --fmv-hires（默认关）
    PGXP 关                                            不加 --pgxp
    wide 关                                            不加 --gpu-ds-wide
    声音 = FINAL17 逐字节                              --spu-compat / advanced\play_cn_legacy_spu.cmd
    BREAK 旧行为（诊断）                               set DQ4_BREAK_FATAL=1

目录说明
--------
    dq4pc.exe / gpu_ds.dll / spu_ds.dll   程序三件套（必须同目录；零拷贝 attach 依赖同目录）
    _dq4env.cmd                           共用环境（BIOS/镜像/双卡/单实例探测）
    data\cntext\                          中文文本侧车（v160）+ uitranslate.bin（376B，含商店单位）
    data\fontdb\                          扩展字库（font2 / 8x14 / extras）
    data\nameinput\                       中文取名界面数据
    textures\SLPM-86916\replacements\     纹理替换包目录（默认空，不含游戏美术）
    save\                                 记忆卡/即时存档/设置（升级不覆盖）
    docs\                                 FINAL23_NOTES.md / FINAL23_VERIFICATION.md
    SHA256SUMS.txt                        逐文件校验

游戏资源
--------
默认从 D:\DQ4_PC_CN\game\ 读取 Scph1001.bin / DQ4_JP.img；也可用环境变量覆盖：
    set DQ4_BIOS=...\Scph1001.bin
    set DQ4_IMAGE=...\DQ4_JP.img
    set DQ4_CARD / DQ4_CARD2        （记忆卡 1/2）
或把 game\ 目录放进本包根目录（与 dq4pc.exe 同级）——_dq4env.cmd 会优先使用。

已知限制（详见 docs\FINAL23_NOTES.md §4）
- 8x / wide 零拷贝依赖 WGL/驱动；本机 Intel Arc 实测稳定，其它驱动未实机验证（失败自动回退）。
  零拷贝 attach 对运行目录布局敏感（exe 旁边无 data\textures 等包的裸目录可能 AV 崩溃）；
  请使用本包布局（含 data\ 等），失败时 set DQ4_ZEROCOPY=0 回退。此为既有问题，非音频改动。
- 8x 显存 +76–85MB / 内存峰 +~95MB；1x/4x/6x 不变；wide 零拷贝额外占用与窗口尺寸相关。
- 480i/wide/后处理等少数帧仍走 CPU scanout 再上传（自动回退，日志可查）。
- 4x/8x 与 FINAL21 有 1 帧（churchesave 存档场景）非功能相位差，为转场 cap 修复的预期副作用。
- 片尾 MDEC 未实机触发（无结局存档）；已用真实 STR 数据全链路自测。
- 室内/战斗/世界地图仍自动 4:3（真宽屏需 DLL 页重映射，未做）。
- 低端 iGPU 不保证 4x/8x 锁 60（可回退 4x/异步 CPU）。
- F8 切换时当前已显示的消息保持原语言（下一句起新语言），这是设计行为。
- native SPU 与 legacy 的音色不同（native 更接近 DS/真机；混响/voice-IRQ 更正确）；要 FINAL17
  逐字节声音请用 --spu-compat。
- 音频修复仅在本机 "Senary Audio" 设备 + 1x/4x/8x DS 场景验证；USB/蓝牙/物理声卡切换未实机覆盖。

个人自用，不发布/不分发。DuckStation 派生部分 CC-BY-NC-ND-4.0；
DQ4 版权归 Square Enix / Armor Project，请自备正版镜像与 BIOS。
