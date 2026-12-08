# FINAL14 说明（2026-12-06）

## 文件

- `dq4pc.exe`：.NET8 self-contained single-file R2R，165,021,805 B，sha256 `FDB89CEB…`
- `gpu_ds.dll`：2,081,280 B，sha256 `DCE865DF…`（FINAL13 图形选项 + 真 2x scanout + lazy VRAM）
- `System.Text.Encoding.CodePages.dll`：861,992 B（.NET8 取名 GBK/SJIS 必需，不能删）
- `dq4pc_framework.exe`：旧 Framework 回退（无新取名/ESC UI）

## 新交互

1. **取名全流程在拼音覆盖层完成**：名字、性别、最终确认、记忆卡确认都通过覆盖层；
   原生假名网格不再显示给玩家。失败/超时会自动回退原生 UI，不卡死。
2. **手柄**：Xbox 外观 B=确认、A=取消；键盘 X/K 确认、Z/J 取消。
3. **ESC 退出确认**：游戏风格弹框，默认「否」；方向键/WASD 切换，确认键执行；
   面板/取名覆盖层打开时 ESC 归各自状态机，不叠退出框；确认「是」才关闭。

## 画质

- 默认 `play_cn.cmd`/`play_cn_ds.cmd`：1x，与 FINAL13a 逐字节 0 diff。
- `play_cn_quality.cmd`：`--gpu-ds-quality hires`（res2 + 真 2x scanout）→ 512×480；
  中文文字保持 nearest 锐利；24bit FMV/480i 自动回退 1x。

## 性能

- .NET8 + nextcpu 快速路径（平均约 −20~27% CPU）+ 帧节拍自旋关闭（窗口约 −2.5ms/帧）
- DS lazy VRAM 默认开启（画面不变，host 回读约 −99.9%）
- 默认路径与 FINAL13a 97/97 PNG + RAM dump 逐字节相同

## 验证

- CN 5/5 默认软/GL/DS PASS；quality 5/5 PASS
- nextnameui 验收 34/34；`--name-input-shot --pad-style xbox` 96/96
- nextesc 窗口矩阵 84/84（CN/JP 默认「否」原生像素校验、面板/取名 ESC 不叠加、F2/F5/F9）
- JP 4/4；F2 默认 256×240、quality 512×480；F5/F9 正常

## 已知

- 取名确认「是」后的游戏自带存档链（冒险之书槽位/记忆卡检查）仍是原生画面；这不是假名 UI，且不会自动覆盖玩家存档。
- Framework 回退没有新取名/ESC UI；用 .NET8 默认版才有。