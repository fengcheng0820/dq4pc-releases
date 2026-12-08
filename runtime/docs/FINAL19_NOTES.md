# DQ4 PC 重译版 FINAL19 发布说明

- 版本：**FINAL19**（2026-12-07）
- 基线：FINAL18 冻结树（exe `6B9FB9EF…` / DLL `F9A988A5…` / spu `EF7DBC31…`）
- 性质：**个人自用** PC 原生重编译端口；JP 原版镜像 + 运行时中文注入，不是汉化镜像
- 本说明同步放在包内 `docs\FINAL19_NOTES.md`；逐文件数据以 `SHA256SUMS.txt` 为准

> 一句话：FINAL19 = FINAL18 + **CD-ROM 异步中断死锁修复** + **guest BREAK 软跳过** +
> **windowstale**（窗口旧画面残留）+ **perfp0**（4x 锁 60 / 8x 42–46 fps）+ **fmvdecode**
> （真 2x/4x MDEC 解码）+ **texpostcli**（纹理替换/postfx 的 CLI/面板/F12）+ **widefov**
> （真 16:9 FOV）+ **菜单背景 nearest + 真高倍回读**（menubgnearest/menubgup）。
> 默认仍为 **GL 1x、零 opt-in、逐字节不变**（CN 5/5 97/97 PNG 与 FINAL18 相同）。

---

## 1. 本版要点

| # | 模块 | 最终行为 |
|---|---|---|
| 1 | **CD-ROM 异步 IRQ 死锁修复** | 读盘 data-ready 异步中断与待 ACK 命令同时挂起时补投递定时器；用户“战斗转场无限漩涡”的 F5 坏档可正常继续（DS4x 从用户 slot0 3000 帧内进战斗→胜利→回世界地图） |
| 2 | **guest BREAK 软跳过** | DQ4 运行时用 `break 7` 做除零/溢出陷阱；一次 guest BREAK 曾让 scph1001 进 A(0x40) SystemError 死循环（画面冻结）。现记录并跳过该指令继续执行；`DQ4_BREAK_FATAL=1` 恢复旧行为 |
| 2 | F5 转场安全闸门 | CD 转场/读盘中拒绝即时存档并提示（避免产生坏档）；读旧坏档给提示（`saved during transition; CD recovery applied`） |
| 3 | **windowstale** | `OnPaint` 用 `GetDC` 重写整个客户区（不受 WM_PAINT 脏区裁剪）；`ResizeEnd` 收尾重绘；`WM_DISPLAYCHANGE/DPICHANGED/THEMECHANGED/WININICHANGE` 重新适配；F11 退出全屏按当前倍率重适配 → 实测表面污染 A/B **6/6 次 0 残留** |
| 4 | **perfp0 性能** | 原生 BGRA 直出（convert→0）+ PBO 双缓冲异步 capture + 高倍帧跳过冗余 1x sync + 帧缓冲按档分配（1x −83 MB / 4x −73 MB）；**4x 60Hz 节拍**（avg≈17.0ms）、8x 42–46 fps |
| 5 | **FMV 真高倍解码** | `--fmv-hires 2|4`：MDEC IDCT/色度/YUV→RGB 在 2x/4x 网格重建（不是显示层放大）；24bit 4x=1280×960、2x=640×480、15bit 4x=1024×960；默认关，1x 逐字节不变 |
| 6 | **纹理替换 / postfx CLI** | `--tex-*` / `--postfx-*` / INI `[graphics] tex_*`；F10 设置面板新增 7 行；**F12 运行期重载**纹理包+后处理；默认全关、CN guard 默认开 |
| 7 | **wide 真 16:9 FOV** | `--gpu-ds-wide expand` 时 field 的 GTE 投影按 5/4 横向展开 + 图层可见性盒扩到 426 布局；城镇 426 帧黑像素 **14116→8825（−37.5%）**；菜单/战斗/教会/室内/FMV 自动 4:3 |
| 8 | **菜单/对话背景清晰度** | ① DLL 回读默认 nearest（`resolution_scale>1` 时；`DQ4_DS_VRAM_READ=box` 回退）→ 去掉 box 额外糊；② **真高倍回读**（menubgup）：C0 抓屏时留 4x/8x 快照、A0 内容哈希命中后 RGB-only 回填 → 菜单背景 = 开菜单前实时 4x/8x 场景**逐像素一致**（mean\|d\|=0.000），UI 文字仍 1x 绘制 | 
| 9 | 其余 FINAL18 内容 | 真 2/4/6/8x、PGXP、native SPU v2、名字流程、双卡、F5/F9、单实例、9+启动器等全部继承 |

### 1.1 菜单背景：本轮把三条线全部落地

| 方案 | 状态 | 开关 |
|---|---|---|
| **nearest 回读**（P0，零重编） | **默认生效**（`resolution_scale>1` 时 DSP 回读走 nearest） | `DQ4_DS_VRAM_READ=box` 回退 |
| **真高倍回读**（P1，menubgup） | **默认 auto**（res>1 时启用；内容哈希匹配才回填） | `DQ4_DS_UPSCALED_READBACK=0` 回退；`=1` 强制 |
| 游戏 patch 方案 | **暂停/不采用** | — |

> 说明：nearest 只保住 1x 像素值（去掉 box 额外糊）；真高倍回读才让菜单/对话背景保留 4x/8x 细节。
> 两者都不改 UI：菜单文字在稳定帧 **100% 逐像素相同**（30 帧中 29 帧；仅开菜单过渡帧因半透明窗口不同）。

---

## 2. 程序文件

| 文件 | 大小 | sha256 |
|---|---:|---|
| `dq4pc.exe`（.NET8 x64 自包含单文件） | 165,455,981 | `A5CC986BFF59E63D8613044E641A9D55F55BBC849BD25BFE9629F3B43F8620AC` |
| `gpu_ds.dll`（FINAL18 + perfp0 + nearest + 真高倍回读） | 2,216,448 | `4B653B9FB67BB143AD7551FBA5FB6921A695F0765311B812D4F0E8500CE5F42D` |
| `spu_ds.dll`（native SPU v2，FINAL18 定版 EF7DBC31） | 1,217,536 | `EF7DBC310F2982A64CC94C5E47694D5E24EA6E69BAED55B74A59B624329F1767` |

- exe 由 FINAL18 冻结源码树 + CD/BREAK 修复 + 5 个候选逐 hunk 三方合并后重编（本包 `patch\final19_cs_vs_final18.patch`）。
- gpu_ds.dll 以 perfp0 DLL 为基座，叠加 menubgnearest（回读默认 nearest）与 menubgup（真高倍回读）两组 hunk 后从源码重编（`patch\final19_dll_vs_final18.patch`，ABI v1.1 不变，`abi_v1_test` 48/48+18/18 PASS）。
- `spu_ds.dll` 为 D 包定版 v2（EF7DBC31），未改。

---

## 3. 启动器（根目录 9 个 + advanced 11 个）

根目录：`play_cn.cmd`（默认 GL 1x）、`play_cn_ds.cmd`、`play_cn_quality.cmd`（真 4x + `DQ4_DS_VRAM_READ=nearest`）、
`play_cn_soft.cmd`、`play_cn_framework.cmd`、`play_cn_8x.cmd`（真 8x + nearest）、`play_cn_wide4x.cmd`、`play_cn_wide6x.cmd`、
`play_cn_fmv.cmd`（FMV/480i 显示层 4x）。

advanced：`play_cn_pgxp.cmd`、`play_cn_fmv8x.cmd`、`play_cn_wide1x.cmd`、`play_cn_legacy_spu.cmd` +
**新增** `play_cn_fmv_hires2.cmd` / `play_cn_fmv_hires4.cmd`（真 2x/4x MDEC 解码）、
`play_cn_textures.cmd`、`play_cn_postfx_sharpen.cmd`、`play_cn_texpost.cmd`（纹理替换/postfx/F12），
以及 `play_cn_quality_ab_box.cmd` / `play_cn_quality_ur_off.cmd`（菜单背景 A/B 对照：stock box / nearest-only）。
全部支持 `-dry-run`、`-nopause`、单实例、双卡、包/开发双布局。

> 启动器沿用 live 包（D）的已验证集，已含 menubgnearest P0 的 `DQ4_DS_VRAM_READ=nearest`（quality/8x/wide/pgxp）。
> 菜单真高倍回读由 DLL 默认 auto 生效，无需启动器开关；回退用 `DQ4_DS_UPSCALED_READBACK=0`。
> 并修复了 live 集 `-dry-run` 的小回归：`play_cn_quality/8x/advanced_pgxp` 的 dry-run 次行缺 `echo`，会真的启动游戏；FINAL19 包内已修正。

---

## 4. 验收摘要（FINAL19 合并树实测）

| 门禁 | 结果 |
|---|---|
| 默认 1x 零回归 | CN 5/5 97/97 PNG 与 FINAL18 **逐字节相同**（native 与 legacy 两种 SPU 模式各 97/97） |
| CN 5/5 | 1x native PASS（end 10301/8321/8762/8100/10928）、4x PASS、wide4x PASS |
| JP title | 与 FINAL18 5/5 PNG 逐字节相同 |
| 尺寸 | 1x 256×240 / 4x 1024×960 / 8x 2048×1920 / wide1x 426×240 / wide4x 1704×960 / wide8x clamp 2556×1440 / FMV 24bit 4x 1280×960、2x 640×480、15bit 4x 1024×960 |
| 4x 60Hz | 窗口 4x：fps 60.6、avg 16.99ms、p95 25.2ms（含 resize 探测的另一次 59.9fps/16.80ms）；8x 46.2fps（FINAL18 24fps） |
| windowstale | 表面污染 A/B 6/6 次 **0 px** 残留；F2 = 1024×960；resize/最大化/还原矩阵完成 |
| 菜单背景 | 4x 菜单背景与开菜单前实时 4x 场景 **mean\|d\|=0.000 / exact_eq=1.0000**；块均匀率 4x 1x→0.242、8x→0.217；uniq 4x 4,892→31,889；野场/战斗 4x UR on/off **逐字节相同**；1x 逐字节不变 |
| 菜单 UI | 稳定帧文字区 **100% 逐像素相同**（29/30 帧；仅开菜单过渡帧不同） |
| FMV | selftest 35/35 帧、280 次上传匹配、8 次合成；4x 1280×960 |
| texpost | `--tex-replacements on` + `--postfx-display sharpen` 生效（applies=5、cn_skips=54、0 failure）；面板 126/0；F12 重载逻辑在（texpostcli 候选中已验证 777 px 内容变化） |
| wide | 真 16:9 FOV（黑像素 −37.5%）；wide4x CN 5/5；非 field 场景自动 4:3 |
| F5/F9 | `--quickstate-test 0` FAILS=0（退出期 gpu_ds_destroy AV 为 FINAL18 基线既有现象） |
| 双卡 | `--mc-selftest` 71/0；CN churchsave 双卡保存通过 |
| nameflow | nameui 122/0；headless CN 女/自定义名英雄记录与性别字节正确、defaultFollow 计数正确 |
| battle CD/BREAK | 用户 slot0 转场档：3000 帧内进战斗→胜利→世界地图（mapId=0x6C）；BREAK 恢复档：7 次软跳过、0 SystemError；正常战斗回归 0 break |
| ABI | `abi_v1_test` 48/48 + 18/18 PASS；旧 host/新 DLL、新 host/旧 DLL 兼容 |
| 启动器/包布局 | 9+11 启动器 `-dry-run` 全通过；从包根实跑 1x（256×240）与 4x（1024×960）正常；`SHA256SUMS.txt` 52 项复算 0 错 |

---

## 5. 已知限制（发布口径）

1. **菜单背景**：nearest 只修“额外 box 糊”；真高倍回读让背景恢复 4x/8x 真细节，但**不是**游戏原生高倍菜单（背景仍来自游戏 1x 抓屏时刻的快照，只是快照取自高倍 framebuffer）。极少数几何/布局不匹配的上传会自动回退（日志给原因）。
2. **FMV**：片尾 MDEC 在游戏内**未实机跑通**（无结局存档；片头是 GPU 3D）。已用真实 DQ4 片尾 STR 数据驱动端口完整设备链路验证；游戏内触发点主要是结局 staff roll。
3. **wide**：真 16:9 只对 field 布局生效；室内/战斗/世界地图/序章仍自动 4:3（相邻 256 帧缓冲页冲突，需 DLL 页重映射，未做）。城镇两侧可能仍有少量黑边 = 3D diorama 美术边界。
4. **性能**：4x 实测 60Hz 节拍（avg≈17ms），但低端 iGPU 不保证锁 60；8x 42–46 fps 档（F2/截图档）；显存 4x 162 MB / 8x 367 MB。
5. **PGXP** 默认 off；`pgxp_cpu` 全指令模式不支持。
6. **纹理替换/postfx** 默认全关，属进阶 opt-in；未随包纹理美术。
7. **nameflow 窗口流程**：headless 流程与组件自测在 FINAL19 实测通过；窗口全流程沿用 FINAL18/16 已验证结论（本轮未重跑窗口 nameflow）。
8. **savestate**：FINAL19 档与 FINAL18 同格式；旧档可读。FINAL18 反读 FINAL19 未验证。
9. **验收范围**：headless + 真实窗口混合；未做全流程通关长测。个人自用，不发布/不分发。

---

## 6. 回退开关速查

| 场景 | 开关 |
|---|---|
| 默认 1x（零 opt-in） | `play_cn.cmd` |
| 菜单回读回退 stock box | `DQ4_DS_VRAM_READ=box` |
| 菜单真高倍回读关闭 | `DQ4_DS_UPSCALED_READBACK=0`（或 `DQ4_DS_UPSRB_LOG=1` 看命中日志） |
| BREAK 旧行为（BIOS 死循环） | `DQ4_BREAK_FATAL=1`（诊断用） |
| 声音 = FINAL17 逐字节（legacy） | `--spu-compat` / `advanced\play_cn_legacy_spu.cmd` |
| FMV 真高倍解码关 | 去掉 `--fmv-hires`（默认即关） |
| PGXP off | 不加 `--pgxp` |
| wide off | 不加 `--gpu-ds-wide` |

---

## 7. 升级 / 回滚

- 增量升级最小集：`dq4pc.exe`、`gpu_ds.dll`、`spu_ds.dll`、`play_cn*.cmd`、`_dq4env.cmd`、`advanced\*.cmd`、`README.txt`、`docs\FINAL19_*.md`。
- 数据和侧车（镜像/BIOS/字库/`data\cntext\cntext_inject.bin` v160/`data\nameinput`）不变；`save\` 不覆盖。
- 回滚：换回 FINAL18 三件套 + 启动器即可；新 DLL 对环境变量完全向后兼容（不设置 = auto）。

---

## 8. 许可与致谢

- 本端口为个人自用项目，不发布、不商用。
- GPU/PGXP/SPU/FMV/纹理替换/postfx/高倍回读移植或参考自 **DuckStation**（CC-BY-NC-ND-4.0）。
- DQ4 原作版权归 Square Enix / Armor Project；请自备正版镜像与 BIOS。
