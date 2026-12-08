# 回退说明（status-glyph-fix）

候选 exe 是 `final-lite-merge\bin\final\dq4pc.exe`（819DC04E…）的**增量修复版**，包结构/数据文件不变。

## 回退到 final-lite-merge（推荐）

1. 把候选 `deliver\dq4pc.exe` 换回原 exe：
   `D:\dq4-kit\dq4-port\pcport\build\tmp\final-lite-merge\bin\final\dq4pc.exe`
   - sha256 `819DC04E99376BD528A0BF9C8505B53AEF91725B7641B4409F5548059A0AB8E2`（166,131,814 B）
2. data\ / gpu_ds.dll / uitranslate.bin 等无需改动（与候选完全相同，逐字节一致）。

## 不换 exe 的逐项回退（候选包内直接加环境变量）

| env | 作用 | 等价 |
|---|---|---|
| `DQ4_CNTEXT_PIN=0` | 关闭 CN 文本槽位「持久引用」固定 | 文本环形缓冲回到 base 轮转行为 |
| `DQ4_CNTEXT_DEDUP=0` | 关闭同记录槽位复用 | 每条解析都新分配（base 行为） |
| `DQ4_FONT1ATLAS_HOLD=0` | 关闭 hold 抢占（10s 保护） | base 的 FrameLru+LRU 行为 |
| `DQ4_FONT1ATLAS_HEAL=0` | 关闭图集字形自愈 | base 行为 |

四项全 0 时候选 exe 与 819DC04E 在验证场景中**逐像素 0 差异**（见 REPORT §6）。

## 部署边界

本任务**未部署 live D**、未改 `D:\DQ4_PC_CN` 下任何文件；live 仍是 10:18 部署的 819DC04E。
部署到 live 需用户/主 lead 执行（复制 exe + 同一 data 目录；data 与候选一致）。
