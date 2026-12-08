# FINAL-UI 部署 / 回退说明（D:\DQ4_PC_CN）

**纪律：本说明由 `final-ui-merge` 编写；该 agent 只写
`build\tmp\final-ui-merge\`，未改 live `D:\DQ4_PC_CN\`、未改 `pcport\src` / `pcport\build\dq4pc.exe`、
未改其它 agent 目录。替换动作由 lead/用户执行；替换前先备份。**

包：`build\tmp\final-ui-merge\bin\final-ui\`（可运行完整包，84 文件）
= nameui-clean C65 包骨架（76 个非 exe/SHA 文件，data/fontdb/cntext/save/textures/启动器与 FINAL24 相同）
+ 新 `dq4pc.exe` + 重生成 `SHA256SUMS.txt` + 新增 3 份 `docs\FINAL_UI_*` 文档与 3 个 patch。

## 0. 指纹（以本包 `SHA256SUMS.txt` 实测为准）

| 文件 | SHA256 | 大小 |
|---|---|---|
| `dq4pc.exe`（本候选） | `709EF3AE427E5E140EA9CCD40B85061DAD9937817EF4ADFCA7803CECF3367686` | 165,914,733 B |
| 上一版（C65 / nameui-clean） | `C65AAD13E20E6126B2EED11AF3A8996BE33FF38E5B93C807278404AE0B0DA827` | 165,877,876 B |
| FINAL24 官方 exe | `085D4B5F059720065AEDB0B9D9F54DCA75F15F9940ECAA30E8B9490720D22FF3` | 165,828,717 B |
| `gpu_ds.dll`（未改） | `EC62753439237D2B82E121D0AD7CE781E033B7726BA943D85816B6AB5D75F4B3` | 2,267,648 B |
| `spu_ds.dll`（未改） | `EF7DBC310F2982A64CC94C5E47694D5E24EA6E69BAED55B74A59B624329F1767` | 1,217,536 B |
| `System.Text.Encoding.CodePages.dll`（未改） | `3B02D69231C817DB6EDA008BCC42D53AED022DFBF4BF2F399FEE42933F704CB7` | 861,992 B |
| `uitranslate.bin`（未改） | `7E22C1CBF5459D89DE9EB1FC74A98FF354F0F0E40220AABF8D25F8FDCDE087D8` | 376 B |
| `data\fontdb\fontdb_font2.bin`（未改） | `117E230033194BDCEF569BEA1F0FD9FE8B9A5B9FB96F0E0CCA2DA1E7D7C79D93` | 1,197,177 B |
| `data\cntext\cntext_inject.bin`（未改，v160） | `94876D873E0FF2ED60C440FA96A3EC679462D3DE11B7934E60FB36487E1FEF11` | 1,485,766 B |

> 本候选只重新构建了 C# exe；`gpu_ds.dll` / `spu_ds.dll` / `data\` / `save\` / `textures\` /
> 启动器与 FINAL24（以及 namefont/nameui C65 包）逐字节相同。

## 1. 部署（最小替换）

前提：目标目录当前为 FINAL24 / namefont / nameui-clean 包之一（data 为 v160，DLL 为
`EC627534… / EF7DBC31…`）。若目标不是这些包，请整包部署到新目录，只迁移 `save\` 存档。

1. 备份当前 exe（必须）：
   ```bat
   mkdir D:\DQ4_PC_CN\_backup_preFINALUI
   copy /Y D:\DQ4_PC_CN\dq4pc.exe D:\DQ4_PC_CN\_backup_preFINALUI\
   ```
2. 用本包 `dq4pc.exe` 覆盖目标同名文件：
   ```bat
   copy /Y <final-ui包>\dq4pc.exe D:\DQ4_PC_CN\dq4pc.exe
   ```
   - `gpu_ds.dll` / `spu_ds.dll` / `data\` / `save\` / `textures\` / `.cmd` 均**无需**替换；
   - 若目标缺根级 `uitranslate.bin` / `data\cntext\cntext_inject_v160.bin` 等 FINAL24 侧车，
     按本包补齐（或直接用本包整体替换目录）。
3. 启动：`play_cn_quality.cmd`（DS 4x）或 `play_cn.cmd`（默认）。
4. 设置保存在 **`<游戏根>\save\dq4pc.ini`**（第一次关闭面板/退出时生成）。旧 INI 可直接沿用；
   旧版不认识的键会被忽略，新候选会把完整键写回。
5. 快速确认（真机）：
   - 标题/菜单/对话中文正常；菜单→强度窗口首帧项名正确（不再「全员=敏捷」串字）；
   - 新建冒险之书取名：空名提交后性别窗背景为干净 CN 底图；男/女为「索罗/索菲亚」；
     取名 ESC 不再回原生假名格（`DQ4_NAMEINT_ESC_NATIVE=1` 可 A/B 旧行为）；
   - 移民町 8 字取名（若拿到真实事件）：CN 覆盖层 8 槽、16B 写入、7 字拒绝；
   - 按 **F10** 打开设置面板：页序 显示/画面/声音/操作/游戏/作弊（「关于」已删、「金手指」→「作弊」并最后）；
   - 改任一项 → ESC → 弹「保存更改？」是/否/取消；否=回滚并关闭，取消=留面板；
   - 游戏页「恢复默认」+ 四个动作行（立即存档/读取存档/恢复默认/全部关闭作弊）均先弹独立确认。

## 2. 回退

### 2.1 单文件回退（推荐，无需重编）
- 恢复备份 exe（若原为 FINAL24 即 `085D4B5F…`；若原为 nameui-clean 即 `C65AAD13…`）；
  只换 exe 即可，data/DLL 不变。
- 上一版候选 exe 位于 `build\tmp\nameui-clean\bin\sc\dq4pc_nuiclean.exe`（`C65AAD13…`）。
- FINAL24 官方 exe 位于 `build\tmp\final24merge\bin\final24\dq4pc.exe`（`085D4B5F…`）。

### 2.2 面板/设置运行期回退
| 方式 | 作用 |
|---|---|
| 删除/改名 `<根>\save\dq4pc.ini` | 设置全部回默认（不改 exe） |
| 面板内「恢复默认」动作 | 本次会话值回默认（关闭时仍需确认保存/丢弃） |
| `DQ4_F2MENU12=0` | 关 font2 12px 窗口 → 逐像素等于 menu-stale v2 |
| `DQ4_NAMEINT_ESC_NATIVE=1` | 取名 ESC 回 FINAL24 原生假名行为（A/B） |
| `DQ4_NAMEINT_SUPPRESS_MODE8=1` | 移民町 8 字改回原生命名（不弹 CN 覆盖层） |
| `DQ4_FONT1ATLAS_DUAL=0` / `DQ4_FONT1ATLAS_RECLAIM=0` | 回 font1atlas 旧行为（串字 bug 回来） |
| FINAL24 既有回退项 | `DQ4_DS_BIT26=0` / `DQ4_GPU_LEGACY=1` / `DQ4_ZEROCOPY=0` / `DQ4_ADAPTIVE=0` / `DQ4_F5GUARD=0` / `DQ4_GLYPH_REPLAY=0` / `DQ4_AUDIO_BACKEND=waveout` 等，见 `docs\FINAL24_DEPLOY_ROLLBACK.md` |

## 3. 存档 / 记忆卡兼容

- 即时存档（`save\states\slotN.bin`）格式未变（FINAL24 起 payload 结构未改）。
- 记忆卡格式未改（测试全部使用私有副本，未写用户卡）。
- 设置 INI 只增键不改旧键语义；`[ui] hud/fps/panel_key_f10`、`[control]`、
  `[game] ff_* / quick_slot / autosave_exit`、`[cheats]`、`[graphics]` 等旧键均可被新代码读取。

## 4. 注意 / 已知既有问题（非本候选引入，未改）

1. **语言 INI 持久化**：启动带 `--cn` 时会把 `language` 回写成 `jp`（FINAL24 既有语义）；
   运行中 F8 切换有效，但“启动默认语言”以 INI/启动器为准。
2. **退出自动存档**：转场期会被 `transition_quiet` 静默跳过（FINAL24 既有行为）。
3. **面板改键只写单键**：原绑定第二键在面板内重绑后会丢（INI 手工可多键；按键引擎未改）。
4. **F10 文档与代码不一致**：`docs\USAGE.md` 写默认关，代码/面板默认开（文档不在本次写入范围，未改）。
5. 16:9/纹理/后处理功能按 lead 指示**暂停**：未新增宽屏功能，仅设置面板行表按 settings-audit 精简，
   被移出行底层 INI/CLI/env 能力全部保留。
6. 不要混用不同版本 exe/DLL：本候选只改 C#（exe），`gpu_ds.dll`/`spu_ds.dll` 保持 FINAL24。
7. DS 渲染下 F5/F9 quickstate-test 退出码为 `0xC0000005` 是 **FINAL21-24 基线既有**现象
   （`FAILS=0`、双卡 sha 不变）；非本候选引入。
