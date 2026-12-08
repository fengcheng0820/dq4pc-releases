# 最终候选部署 / 回退说明

候选包：`build\tmp\namefont-merge\bin\cand\`
- `dq4pc.exe` = **sha256 `E03741EABE2F9E0411603302673459AC70D5B1D608548CE43C15AAA256DF1ED7`，165,869,677 B**
  （= FINAL24 + namefix + name8 + font1atlas v2 + font2partial v3）
- `gpu_ds.dll` = FINAL24 `EC62753439237D2B82E121D0AD7CE781E033B7726BA943D85816B6AB5D75F4B3`（未重编）
- `spu_ds.dll` = FINAL24 `EF7DBC31…`（未重编）；`data\`/`save\`/`textures\` 与 FINAL24 相同
- `SHA256SUMS.txt` 覆盖包内全部文件；包自检 0 错误

回退包：`build\tmp\namefont-merge\bin\fallback_pkg\`（无 font2，exe = `8160D8F2D1CDB5…98D3FE`，门禁同样全绿）。

## 1. 部署（由 lead/用户执行；本 agent 未改 D/live）

前提：目标目录当前为 **FINAL24 包**（exe `085D4B5F…` / gpu_ds `EC627534…` / data 为 v160）。
若不是 FINAL24 包，请整包部署到新目录并只迁移 `save\` 存档。

1. 备份：把目标目录的 `dq4pc.exe` 改名为 `dq4pc.exe.pre-final-namefont.bak`（或复制到安全位置）。
2. 覆盖：把 `bin\cand\dq4pc.exe` 复制到目标目录（同名覆盖）。
   - `gpu_ds.dll`、`spu_ds.dll`、`data\`、`save\`、`textures\`、启动器 `.cmd` 均**不需要**替换；
   - 若目标缺根级 `uitranslate.bin`/`data\cntext\cntext_inject_v160.bin` 等 FINAL24 侧车，按 `bin\cand` 补齐。
3. 启动：用 `play_cn_quality.cmd`（DS 4x）或 `play_cn.cmd`（默认）。
4. 快速确认：
   - 标题/菜单中文正常；主菜单→强度窗口首帧项名正确（不再「全员=敏捷」串字）；
   - 新建冒险之书取名：空名提交后性别窗背景为干净 CN 底图；选男/女最终名字分别为「索罗/索菲亚」；
   - 取名覆盖层按 ESC 不再回原生假名格（`DQ4_NAMEINT_ESC_NATIVE=1` 可恢复旧行为做 A/B）；
   - 移民町 8 字取名：CN 覆盖层 8 槽（如拿到真实事件）。
5. 建议实测项（真机）：第 5/6 章移民町命名事件、4 人队伍「全员」窗口、长会话菜单、ESC 行为、F5/F9 双卡。

## 2. 回退

### 2.1 整包/单文件回退（推荐，无重编）
- 恢复备份的 `dq4pc.exe`（若当时为 FINAL24，即 `085D4B5F…`）。
- 或使用 `bin\fallback_pkg\dq4pc.exe`：= 本合并树去掉 font2partial 的候选（`8160D8F2…`；
  FINAL24 + namefix + name8 + font1atlas v2，门禁全绿），覆盖 exe 即可。
- 需要更彻底回到 FINAL24：覆盖回 FINAL24 官方 exe（`085D4B5F…`），data/DLL 不变。

### 2.2 运行期开关（无需替换 exe）

| env | 默认 | 作用 |
|---|---|---|
| `DQ4_F2MENU12=0` | 开 | 关闭 font2 12px 窗口切换 → 逐像素等于 menu-stale v2 候选（321/321 帧已验证） |
| `DQ4_F2MENU12_WINS=S1,S2,S3,S4,S10` | 全开 | 只启用部分 12px 窗口 |
| `DQ4_F2TRACE=1` | 关 | font2 逐字窗口探针日志 |
| `DQ4_NAMEINT_ESC_NATIVE=1` | 未设 | 恢复 FINAL24 CN ESC→原生假名（A/B） |
| `DQ4_NAMEINT_GENDER_BACKDROP=0` | 2 | 关闭取名性别窗干净 CN 底图（回原生背景） |
| `DQ4_NAMEINT_SUPPRESS_MODE8=1` | 关 | 移民町 8 字时改回"不弹 CN 覆盖层、原生命名"兜底 |
| `DQ4_NAMEINT_TRACE=1` / `DQ4_NAMEINT_AUTO_ESC=1` | 关 | 取名调试/测试 |
| `DQ4_FONT1ATLAS_DUAL=0` | 开 | 回单 plane（84 slot 语义） |
| `DQ4_FONT1ATLAS_RECLAIM=0` + `DQ4_FONT1ATLAS_FRAME_LRU=0` | 开 | 回 FINAL24 font1atlas 行为（串字 bug 回来） |
| `DQ4_FONT1ATLAS_CAP=<n>` / `DQ4_FONT1ATLAS_LOG=1` | 关 | 压池/逐次日志（验收用） |
| `DQ4_DS_BIT26=0` / `DQ4_GPU_LEGACY=1` / `DQ4_ZEROCOPY=0` / `DQ4_ADAPTIVE=0` | 见 FINAL24 文档 | FINAL24 既有回退项 |

## 3. 注意
- 不要混用不同版本 exe/DLL：本候选只改了 C#（exe），gpu_ds/spu/data 保持 FINAL24。
- 本候选不改译文/字库/侧车内容。
- 部署前请保持 `save\`、`textures\`、`data\` 原样；回退只需 exe。
