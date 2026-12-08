# 部署 / 回退（final-ui-all-merge）

本包只做交付，**本次未部署 live `D:\DQ4_PC_CN`**。下面是部署与回退步骤（部署由 lead/用户执行）。

## 1. 包内容

```
bin\final\
├─ dq4pc.exe                        sha256 53B5833CA5BD3E0CE01812F86929B024E9E4CD4C2CC87732F95F66225B71A538
├─ data\                            fontdb / font1_8x14 / cntext 金币侧车 / nameinput（与合并前基座逐字节相同）
├─ gpu_ds.dll / spu_ds.dll / System.Text.Encoding.CodePages.dll / uitranslate.bin
├─ play_cn*.cmd / _dq4env.cmd       启动脚本（与基座相同）
├─ save\dq4_cn.mcr / dq4_cn2.mcr    附带存档（与基座包相同）
├─ docs\ / shots\ / evidence\ / patch\ / rollback\
```

## 2. 部署（覆盖式）

1. 关闭正在运行的游戏（`dq4pc.exe`）。
2. 先把 `D:\DQ4_PC_CN\dq4pc.exe` 备份（或直接用本包 `rollback\` 里的 819DC04E exe 兜底）。
3. 把本包 `bin\final\` 下的内容覆盖到 `D:\DQ4_PC_CN\`：
   - 只有 `dq4pc.exe` 变化（sha 819DC04E… → **53B5833C…**）；
   - `data\`、dll、cmd、uitranslate.bin 与合并前逐字节相同，可覆盖也可不覆盖。
4. 启动：`play_cn.cmd`（1x）或 `play_cn_8x.cmd` / `play_cn_ds.cmd` / `play_cn_quality.cmd`。

> 无需改配置/存档/侧车/字库。`uitranslate.bin`、`cntext_inject.bin`、`fontdb_font2.bin` 未变。

## 3. 回退

### 3.1 整包回退（一键）

用 `rollback\dq4pc_final-lite_819DC04E.exe` 覆盖回 `D:\DQ4_PC_CN\dq4pc.exe`：

```
sha256 819DC04E99376BD528A0BF9C8505B53AEF91725B7641B4409F5548059A0AB8E2  (166,131,814 B)
```

`data\` 不变，无需其它操作。这就是合并前的 live 状态（final-lite-merge 包）。

### 3.2 单功能回退（不换 exe，环境变量）

| 功能 | 回退 |
|---|---|
| CN 文本槽位 pin / 同记录复用 | `DQ4_CNTEXT_PIN=0` / `DQ4_CNTEXT_DEDUP=0` |
| font1 图集 hold / heal | `DQ4_FONT1ATLAS_HOLD=0` / `DQ4_FONT1ATLAS_HEAL=0` |
| 强度页列表左对齐 | `DQ4_NAMELISTALIGN=0` |
| 全部名字行处理 | `DQ4_NAMECENTER=0` |
| Windows 系统菜单守卫 | `DQ4_SYSMENU_GUARD=0` |
| font2 窗口切换全关 | `DQ4_F2MENU12=0` |
| 教堂服务菜单 S10 / 性别窗 G1 | `DQ4_F2MENU12_CHURCH=0` / `DQ4_F2MENU12_GENDER=0` |
| 全部 CN toast / F8 语言提示 / 即时存档提示 / 设置确认弹窗 | `DQ4_TOAST_FONT2=0` / `DQ4_LANGTOAST_FONT2=0` / `DQ4_QUICKNOTICE_FONT2=0` / `DQ4_PANEL_CONFIRM_FONT2=0` |

（这些开关的等价性由 6 个候选各自实测；本包最小 smoke 未逐项重跑 A/B。）

### 3.3 源码回退

```
patch\final-ui-all-merge_vs_819DC04E.patch   本次 9 个文件的 diff（含 .manifest.json）
cand_*.patch                                 6 个候选原始补丁
```

在 819DC04E 源码树上反向应用 `final-ui-all-merge_vs_819DC04E.patch` 即回到基座源码。

## 4. 验收自查（部署后可选）

```
dq4pc.exe --bios <Scph1001.bin> --image <DQ4_JP.img> --no-config \
  --load-state <p0 state townC> --frames 900 --shot <dir> --shot-every 20 \
  --press 20:13:10 --press 80:6:8 --press 140:6:8 --press 200:13:8 \
  --cn --cntext data\cntext\cntext_inject.bin --fontdb data\fontdb\fontdb_font2.bin --gpu-soft
```

- 强度页标题「强度」应稳定、列表（成员名 + 全员）左对齐 x=28；
- F10 打开设置面板后按 Down 只切页，不出现标题栏系统菜单；
- F8 语言提示为 12×13 font2 点阵；教会服务菜单为 12×13；金币显示 `Ｇ`。
