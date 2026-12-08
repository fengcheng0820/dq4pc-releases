# FINAL24 部署 / 回退说明（D:\DQ4_PC_CN）

**纪律：本说明由 `final24merge` 编写，但该 agent 未改 live `D:\DQ4_PC_CN\`。**
替换动作由 lead/用户执行；替换前先备份。

## 0. 指纹（以 `bin\final24\SHA256SUMS.txt` 与 `SHA256SUMS.txt` 实测为准）

| 文件 | SHA256 | 大小 |
|---|---|---|
| `dq4pc.exe` | `085D4B5F059720065AEDB0B9D9F54DCA75F15F9940ECAA30E8B9490720D22FF3` | 165,828,717 B |
| `gpu_ds.dll` | `EC62753439237D2B82E121D0AD7CE781E033B7726BA943D85816B6AB5D75F4B3` | 2,267,648 B |
| `spu_ds.dll` | `EF7DBC310F2982A64CC94C5E47694D5E24EA6E69BAED55B74A59B624329F1767`（FINAL23 原样） | 1,217,536 B |
| `uitranslate.bin`（根级新增） | `7E22C1CBF5459D89DE9EB1FC74A98FF354F0F0E40220AABF8D25F8FDCDE087D8` | 376 B |

（若后续修复后再打包，以最终 `bin\final24\SHA256SUMS.txt` 为准。）

## 1. 部署（最小替换）

1. 备份：
   ```bat
   mkdir D:\DQ4_PC_CN\_backup_preFINAL24
   copy /Y D:\DQ4_PC_CN\dq4pc.exe   D:\DQ4_PC_CN\_backup_preFINAL24\
   copy /Y D:\DQ4_PC_CN\gpu_ds.dll  D:\DQ4_PC_CN\_backup_preFINAL24\
   ```
   D 当前为 P0+P1 候选（exe `D5DBDB45…` / DLL `505DC66D…`）。
2. **成对**替换 exe + DLL（不要新旧混用）：
   ```bat
   copy /Y <final24包>\dq4pc.exe  D:\DQ4_PC_CN\dq4pc.exe
   copy /Y <final24包>\gpu_ds.dll D:\DQ4_PC_CN\gpu_ds.dll
   ```
3. 包级修复（若 D 根仍是旧布局）：
   ```bat
   copy /Y <final24包>\uitranslate.bin D:\DQ4_PC_CN\uitranslate.bin
   ```
   若 D 根缺 FINAL23 的 5 个启动器（`play_cn_fmv/framework/soft/wide4x/wide6x.cmd`），
   建议从 `bin\final24\` 补齐（或直接用 final24 包整体替换）——final24 包内 `.cmd` 已统一 CRLF。
4. `spu_ds.dll` / `System.Text.Encoding.CodePages.dll` / `data\` / `textures\` / `save\` 不动。
5. 首次运行建议：`play_cn.cmd`（默认）确认启动/中文/声音，再试
   `play_cn_widebattle_4x.cmd`（战斗真 16:9 4x 1704×960）与 `play_cn_lowend.cmd`（自适应 4x/2x/1x）。

## 2. 回退

### 2.1 运行时回退（不换文件）
- 战斗宽屏：改跑 `play_cn_43control.cmd`（不传 `--gpu-ds-wide expand`）→ 完全 4:3。
- wide 零拷贝：`set DQ4_ZEROCOPY=0`。
- 低端自适应：`set DQ4_ADAPTIVE=0`。
- P0 bit26：`set DQ4_DS_BIT26=0`（旧语义，转场变慢，仅救急/复核用）。
- P1 字形重放：`set DQ4_GLYPH_REPLAY=0`。
- F5 guard：`set DQ4_F5GUARD=0`。
- 音频：`set DQ4_AUDIO_BACKEND=waveout`（回 FINAL23 输出后端）；`set DQ4_AUDIO_OUTPUT=legacy`（完全回旧提交路径）。

### 2.2 完整回退（恢复备份）
```bat
copy /Y D:\DQ4_PC_CN\_backup_preFINAL24\dq4pc.exe  D:\DQ4_PC_CN\dq4pc.exe
copy /Y D:\DQ4_PC_CN\_backup_preFINAL24\gpu_ds.dll D:\DQ4_PC_CN\gpu_ds.dll
```
注意：exe/DLL 必须**成对**回退（P0 bit26 的 ABI 字段/状态语义在新旧 DLL 间不兼容混用；
旧 DLL + 新 exe 会走 win.cs 的旧 DLL 回退启发式，不保证 wide 行为）。

## 3. 存档兼容

- 即时存档（`save\states\slotN.bin`）格式未变（P0F5 只增加 `.tmp`/`.prev` 原子替换与校验）。
  FINAL24 读旧档正常；旧版读 FINAL24 新档也正常（payload 结构未变）。
- 记忆卡未被改动（测试全部用私有副本）。

## 4. 已知差异/注意

- DS 1x/4x 的 CN `churchesave` 截图可能有 1 帧光标相位差（P0 bit26 语义的已知、非功能差异；
  `DQ4_DS_BIT26=0` 时逐字节 0 差）。
- F5 在“转场/读盘/画面切换/刚换图”窗口会被拒绝并提示稍后再存档（设计行为，1.5 s / 多段装载 7.5 s 静默后放开）。
- F5 成功后游戏线程偶发停住的宿主级根因仍未闭环（P0-F5 已披露）；现场复现请用 `DQ4_HANGWATCH=2`，
  把 `hang_diag.txt` 交下一轮。FINAL24 实测 60 s 音频 soak / 窗口门禁未复现。
- “设置面板 → 转场修复 = 关”自 FINAL24 起等价于 `DQ4_DS_BIT26=0`（旧的 CAP 覆盖已被 P0 根因修复取代），
  会回到旧慢速转场，属预期。
