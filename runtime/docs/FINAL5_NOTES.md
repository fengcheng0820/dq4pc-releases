# FINAL5 (2026-12-06) 正式版说明

- exe: build\test\dq4pc_20261206_final5.exe（1,553,408 B，sha256 E115CE43E37CF5E3A21DD26082F89F9C6B7BAE4CE8C811D206546A6BCC69F511）
  （代码与 FINAL4c 相同；本版主要更新中文文本）
- 中文侧车：build\cntext\cntext_inject.bin = **v143**（1,471,693 B，sha256 B7705B5D…）
  - v142 备份：build\cntext\cntext_inject_v142.bin（A7FCF9D8…）
- 独立包：D:\DQ4_PC_CN（exe + v143 侧车 + uitranslate.bin + texts/v143 已更新）

## 本版内容：全量逐条精读 + 断行重排

- 17,976 条中文记录全部逐条精读（12 个并行处理者），详见 docs\TEXT_REVIEW_V143.md
- 12,894 条改动（其中仅断行/翻页 10,633；文字级修改 1,449）
- 硬性规则违反 0：行数（日文行数 / −1，必要处 +1 共 136 条并登记）、单行 ≤32 半角、标点后断行、
  行首无收尾标点、行末无开引号、省略号/破折号/专名/金额不拆行、token 完整、固定字表块原样保留
- 术语/译名未动；只修语病/标点/错字/明显误译
- 2 条串行记录已恢复原译

## 回归

- CN 验收 5/5 PASS（软件 + GPU）
- JP baseline 4/4 PASS；标题基线 CB8B13EB… 不变
- 面板 118/118、取名 90/90、金手指 22/22
- 独立包实测加载 v143 侧车正常（entries=17981）

## 已知问题（沿用）

- 标题/序章静态字卡约 2× 偏慢（未处理）
- GPU 仅 Intel 实测，其它 GPU 建议 play_cn_soft.cmd
- 宽屏仅户外有效；真高分对 DQ4 无收益（默认关）
- 只记录未改的术语/译名疑点清单见 docs\TEXT_REVIEW_V143.md 末节
