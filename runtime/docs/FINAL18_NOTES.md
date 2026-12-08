# DQ4 PC 重译版 FINAL18 发布说明

- 版本：**FINAL18**（2026-12-06）
- 基线：FINAL17 合并树（exe `52FED4EB…` / DLL `A894423F…`）+ FINAL16 已发布内容
- 性质：**个人自用** PC 原生重编译端口；JP 原版镜像 + 运行时中文注入，不是汉化镜像
- 本说明同步放在包内 `docs\FINAL18_NOTES.md`；逐文件数据以发布目录 `SIZES.csv` 为准

> 一句话：FINAL18 = 把 DuckStation 源码移植线（GPU 真 2/4/6/8x、PGXP、native SPU、
> FMV/24bit/480i 显示层、纹理替换/postfx、取名流程）合并进 FINAL16 的 PC 端口，
> 默认仍为 **GL 1x、零 opt-in、逐字节不变** 的路径；高倍/宽屏/FMV/SPU 均有回退开关。
> **FINAL18 发布切 B 方案：默认 native DuckStation SPU（spu_ds.dll v2）**。NativeState 已升级
> v2（指针无关），跨进程读档 120/120 0 AV；`--spu-compat` / advanced\play_cn_legacy_spu 回退 legacy。
> 详见 §1.1 与 §5 已知限制。

---

## 1. 本版要点

| # | 模块 | 最终行为 |
|---|---|---|
| 1 | GPU 核心 | DuckStation `GPU_HW` 源码直移进 `gpu_ds.dll`：真 2x=512×480、4x=1024×960（256 宽）/1280×960（320 宽）、6x=1536×1440、8x=2048×1920（320 宽时 2560×1920）；ABI 帧上限 **2560×1920**；旧 host 由 `dst_capacity_bytes` 安全拒绝 |
| 2 | wide | `--gpu-ds-wide expand`：每游戏补丁 + 426 宽扫描布局，宽屏 4x=**1704×960**、8x 自动 clamp 6x=**2556×1440**；菜单/战斗/教会/室内/FMV/480i 保持 4:3 |
| 3 | FMV/480i | 24bit FMV 与 480i **显示层**整数放大（24bit 4x=1280×960；480i 4x 最高 2560×1912）；原生解码仍是 1x，不是高倍解码 |
| 4 | PGXP | DuckStation `cpu_pgxp.cpp`/`gte.cpp` 逐函数移植：默认 **off**；开 `--pgxp` 后片头 1px 线伪影相对 FINAL16 基线 **−86%**，town 3D 表面 on/off 变化约 39.2%，文字 0 变化 |
| 5 | native SPU | `spu_ds.dll` v2 = DuckStation `spu.cpp` 源码移植（TimingEvents/DMA/IRQ9/混响/ADPCM）；**FINAL18 切 B：默认 native**（根目录启动器不带 `--spu-compat`）；NativeState v2 跨进程读档 120/120 0 AV，旧 v1 档安全拒绝、重存即 v2；`--spu-compat` / `advanced\play_cn_legacy_spu.cmd` 回退 legacy |
| 6 | 纹理替换/postfx | DuckStation 源码直移；**默认全关**；CN guard 默认开（字体/文字页整页排除）；无随包纹理包；全部 opt-in |
| 7 | 取名 | 沿用 FINAL16 覆盖层取名（名→性别→原生存档链）+ 手柄虚拟键盘（中/英/日）；原生性别窗只能确认不能取消 |
| 8 | 启动器 | 根目录 **9 个**（默认 GL 1x / DS 1x / quality 真4x / soft / framework 必需 + 8x / wide4x / wide6x / FMV 可选）+ `advanced\` 4 个实验档（PGXP 4x / FMV 8x / wide 1x / legacy SPU）；全部支持 `-dry-run`、`-nopause`、单实例、双卡、包/开发双布局 |
| 9 | ABI | 合同 v1.1：帧上限 2560×1920、scanout 1..8、present 1..4、cap19（真 8x）、cap20/21（postfx/纹理替换）、option 14..19、SPU 合同 ratify + 3 个 additive 导出（host time / rebase / DMA callback） |
| 10 | 字体侧车补入 | `data\fontdb\font1_8x14.bin` + `fontdb_extras.bin` 随包/增量补入（FINAL18 发布目录缺；修复原生名字预览回退 12×13 横压，日志不再 [font1glyphs] not found） |

### 1.1 SPU 默认：FINAL18 切 B（native v2）；legacy 回退

| 方案 | 状态 | 默认 SPU | 根目录启动器 | 另一档 |
|---|---|---|---|---|
| **B** | **发布锁定** | **native DuckStation SPU v2**（spu_ds.dll 1,217,536 B / EF7DBC31…） | 不带 `--spu-compat` | `advanced\play_cn_legacy_spu.cmd` / `--spu-compat` |
| A | 备选（legacy 默认） | legacy C# SPU（FINAL17 逐字节） | 全部带 `--spu-compat` | `advanced\play_cn_native_spu.cmd` |

- **NativeState v2 修复**（dsspufixstate）：v2 payload 指针无关，跨进程读档 **120/120 0 AV、
  120/120 真实恢复**；旧 DLL 40/40 崩已复现对照。旧 v1 native 档会被新 DLL 以
  `SPU_DS_ERROR_STATE_VERSION(-5)` **安全拒绝**（不崩、不丢 RAM/寄存器/游戏进度，仅 SPU 在途
  状态回退）→ 用新 DLL **重存一次即得 v2 档**。
- native ABI additive：`SPUDS_ABI_VERSION 1.0→1.1`，新增 `SpuDs_GetNativeStateFormatVersion()`；
  FINAL18 exe **无需重编**即可用新 DLL。
- 回退：`--spu-compat` / `DQ4_SPU_COMPAT=1` / 删除 `spu_ds.dll`；legacy 档在
  `advanced\play_cn_legacy_spu.cmd`。
- native 混响仍按已披露口径（DS 原版实现；与 legacy 波形差属实现差异，不强制统一）。
- A 方案启动器整套保留在 `staging\launchers_A\`（备查/快速回退，不用于本版发布）。
- 两套只差「根目录启动器是否带 `--spu-compat`」；`dq4pc.exe`/`gpu_ds.dll`/`spu_ds.dll` 相同。

---

## 2. FINAL18 相对 FINAL16 的更新

### 2.1 程序文件

- `dq4pc.exe`：FINAL18 合并构建（自包含 .NET8 x64 单文件）。含 FINAL17 + 本窗口所有 C# 侧合并：
  GPU 动态帧上限/显示信息、PGXP 移植、SPU native adapter 接线（`spu_native.cs` +
  `savestate.cs BeginStateLoad` + `--spu-compat`）、nameflow 取名、FMV/wide C# 适配。
- `gpu_ds.dll`：GPU 核心（真 2/4/6/8x + wide clamp + PGXP 桥）+ FMV/24bit/480i 显示层 +
  纹理替换/postfx（7 个新导出、748 B `GpuDsTexturePostFxInfo`、caps bit20/21、option 14..19）。
- `spu_ds.dll`（新增）：native SPU **v2**（FINAL18 默认 native；NativeState 跨进程读档已修复，旧 v1 安全拒绝/重存升级）。
- 启动器：`play_cn*.cmd` 全部重写（cd、双卡、单实例、CodePages/v160/native-SPU 探测、
  `-dry-run`）；根目录 9 个（含新增 `play_cn_8x.cmd`、`play_cn_wide4x.cmd`、
  `play_cn_wide6x.cmd`、`play_cn_fmv.cmd`）+ `advanced\` 4 个实验档。
- 数据/侧车/镜像/BIOS/字库：**未改**，沿用 FINAL16（含 `cntext_inject.bin` v160）。
- **包内数据补齐（打包修复）**：FINAL18 发布目录 `data\fontdb\` 缺 `font1_8x14.bin` 与
  `fontdb_extras.bin`（原生名字预览会回退 12×13 横压、更糊）；本包从 D 包同名文件补入
  （内容逐字节相同，SIZES 记为 new / 增量包强制打包）。补入后名字预览日志
  `[font1glyphs] loaded ... glyphs=2869 bpp=1 bytes=51666`，不再出现 fallback。

**FINAL18 定版三件套**（`dsintegration\bin\final18` exe/gpu + `spu_ds.dll` v2 定版，2026-12-06 21:45）：

| 文件 | 字节 | sha256 |
|---|---:|---|
| `dq4pc.exe` | 165,243,017 | `6B9FB9EF7886DFA24C549510F1A2837ADFC5FC85B94F226E9BD9EE79E5C2A738` |
| `gpu_ds.dll` | 2,199,040 | `F9A988A51162E10CB53ED0EE592A9D66B444DCA20754BEDC13B77BCE0763EB16` |
| `spu_ds.dll` v2 | 1,217,536 | `EF7DBC310F2982A64CC94C5E47694D5E24EA6E69BAED55B74A59B624329F1767` |

### 2.2 与 FINAL16 的行为差异

| 项 | FINAL16 | FINAL18 |
|---|---|---|
| 默认启动 | GL 1x | GL 1x（不变，逐字节回归门禁） |
| quality 档 | 4x SSAA → 2x scanout（512×480） | **真 4x scanout（1024×960 / 1280×960）** |
| 8x | 无 | 可选真 8x（2048×1920 / 2560×1920） |
| wide | 无 | 可选 wide 16:9 + 4x（1704×960；8x→6x clamp） |
| FMV/480i | 1x | 可选显示层 4x 放大 |
| PGXP | FINAL16 自写近似（默认 off） | DuckStation 源码 PGXP（默认 off；片头干净 86%） |
| SPU | C# legacy | **B：native 默认**（spu_ds.dll v2，跨进程读档已修复）；`--spu-compat` / advanced legacy 档回退 |
| 纹理替换/postfx | 无 | 有，但默认全关 |
| 帧上限 | 1280×960 | 2560×1920 |

---

## 3. 验收与证据（摘要）

> 最终门禁由 dsfinalqa 对 **dsintegration 无冲突树 publish 的 final18** 执行；本目录
> 打包时引用其结论。以下为合并/移植线已提交的证据摘要（来源见各 agent 报告）。

- **默认 1x 零回归**：候选 vs FINAL17，town 7/7 PNG、序章/片头 21/21 PNG、RAM 逐字节相同
  （`dsmergeaudit`）；97/97 CN PNG 与 FINAL17 相同（FINAL17 基线）。
- **尺寸矩阵**：1x 256×240 / 4x 1024×960 / 6x 1536×1440 / 8x 2048×1920 /
  wide1x 426×240 / wide4x 1704×960 / wide8x 2556×1440（F2/final.png 实测，`dsqaref`）。
- **CN 5/5**：prologue/church/menu/churchsave/battle 五场景结束帧 10301/8321/8762/8100/10928，
  DS 默认、4x、8x、PGXP、native/legacy SPU 组合均 PASS（`dsqaref`/`dsfinalqa`）。
- **PGXP**：片头 0–2400 帧伪影 345（FINAL16 部署基线 2572）；G8 用合并 DLL 重签 PASS；
  churchsave 在 DS 精确 NCLIP 下通过。
- **SPU**：native Golden 53/53（refspu 原测试文件）+ 1 秒 mixer WAV 与 DS 参考移植逐字节相同；
  C# 165/165；无 DLL 回退 WAV = FINAL17 基线逐字节；F5/F9 NativeState 往返字节相同；
  60 s 窗口 soak `underruns=0 ringdrops=0`。
- **ABI/契约**：abi_scanout_guard PASS（2560×1920 上限、cap19、option 1..8、64 B 缓冲返回 -9
  不越界）；`abi_v1_test` PASS；旧 host/新 DLL 兼容矩阵 PASS。
- **性能（dsperf FINAL18，真实窗口、并发负载，Intel Arc 155H iGPU，保守值）**：
  1x ~56 fps / 2x 52 / 4x+PGXP 47 / 6x 35 / 8x 26；干净环境 4x 可接近 60，但低端 iGPU
  不保证锁 60。共享显存 98/111/162/247/367 MB（1x/2x/4x/6x/8x），PGXP 4x 额外约 +110 MB。
  8x 定为 F2/截图档；wide4x/6x 面向中高端；低端推荐 2x、4x 质量档。

---

## 4. 升级 / 回滚

### 4.1 从 FINAL16 / FINAL14e 升级（推荐增量包）

```powershell
# 预演（不写目标包）
powershell -ExecutionPolicy Bypass -File FINAL18_inc\apply.ps1 -Target D:\DQ4_PC_CN -WhatIf
# 正式安装（自动备份旧文件）
powershell -ExecutionPolicy Bypass -File FINAL18_inc\apply.ps1 -Target D:\DQ4_PC_CN
# 可选：顺带把旧实验/日志/截图移到备份目录（不删玩家数据）
powershell -ExecutionPolicy Bypass -File FINAL18_inc\apply.ps1 -Target D:\DQ4_PC_CN -Cleanup
```

- 增量包只含程序/启动器/文档（不含 351 MB 镜像、BIOS、字库、侧车），约 157 MiB。
- `apply.ps1`：校验本包 sha → 把被替换/删除的旧文件移到
  `<包根>\_backup_FINAL18_<时间戳>\` → 覆盖/新增 → 逐文件复核 sha。
- **回滚**：运行增量包内 `rollback.ps1 -BackupDir <备份目录> -Target <包根>`（或手工按相对路径拷回）。
- 未改动文件（不在增量包内）：镜像、BIOS、`data\fontdb\*`、`data\cntext\cntext_inject.bin`、
  `System.Text.Encoding.CodePages.dll`、`uitranslate.bin`、`dq4pc_framework.exe`、`data\nameinput\*`。
- `save\` 从不覆盖（记忆卡/即时存档/设置属于玩家）。

### 4.2 手动更新（最小集）

只替换 `dq4pc.exe`、`gpu_ds.dll`、`spu_ds.dll`、`play_cn*.cmd`、`_dq4env.cmd`、`README.txt`
即可获得 FINAL18 全部程序行为；新增 `docs\FINAL18_NOTES.md` 为说明。

---

## 5. 已知限制（发布口径）

1. **wide 黑边**：宽屏只扩展 3D 场景区；菜单/战斗/教会/室内/标题/FMV/480i 保持 4:3 黑边；
   世界地图两侧空白；场景边界偶发 1–2 帧宽屏。不是整屏拉伸。
2. **性能 / 显存（dsperf FINAL18 实测，真实窗口、并发负载下保守值）**：
   - 帧率：1x ~56 fps、2x 52、4x+PGXP 47、6x 35、8x 26；干净环境 4x 可接近 60，但低端
     iGPU **不保证锁 60**（不要承诺“4x 锁 60”）。
   - 共享显存：1x 98 MB / 2x 111 / 4x 162 / 6x 247 / 8x 367；PGXP 4x 额外约 +110 MB。
   - 定档：**8x = F2/截图档**，不宜日常；wide4x/wide6x 面向中高端；低端推荐 2x（可用
     `play_cn_ds.cmd` 加 `--gpu-ds-res 2 --gpu-ds-scanout 2`），4x 作质量档。
   - native SPU 性能 ≈ legacy（最坏 +0.5 ms/帧）；B 方案下 native 为默认（v2 已修复读档）。
3. **FMV 显示层 upscale**：源码始终 native 24bit 解码，只在显示层整数放大；不是高倍解码；
   实机触发点主要是结局 staff roll / BIOS 480i logo。
4. **原生性别窗不可取消**：覆盖层交出名字后，游戏原生性别窗只能确认（×/Start/Select 无效），
   Esc 只在覆盖层内有效；这是原版流程限制。
5. **native SPU（默认，spu_ds.dll v2）**：
   - **跨进程读档已修复**：NativeState v2 指针无关 payload，120/120 跨进程 0 AV、真实恢复；
     旧 v1 native 档会被新 DLL 安全拒绝（回退、不崩、不丢 RAM/寄存器/进度），重存一次即 v2；
   - 复核结论：此前 qaref 的「native/legacy 关混响」差异为条件错配，**native 混响正常**
     （DuckStation 原版实现）；legacy C# 混响是近似实现，波形不同属实现差异，不是 native 缺陷；
   - FINAL18 切 B=native 默认；要 FINAL17 逐字节声音用 `--spu-compat` / `DQ4_SPU_COMPAT=1` /
     `advanced\play_cn_legacy_spu.cmd`，删除 `spu_ds.dll` 亦回退 legacy；
   - 性能：native SPU ≈ legacy（最坏 +0.5 ms/帧）；**不会为对齐 legacy 改 native DSP。**
6. **PGXP**：仅 3D 表面；`pgxp_cpu` 全指令模式不支持（静态重编译 CPU）；cull/顶点缓存默认 off；
   少量图元按 native 回退。
7. **纹理替换/postfx**：默认全关，无随包纹理包；开启属进阶实验（CN guard 默认开）。
8. **Framework 回退**：FINAL13a 旧程序，无 native SPU/双卡/4x/新取名弹窗。
9. **首次启动**：.NET8 单文件解压到 `%TEMP%`；`%TEMP%` 或安装目录不可写会失败。
10. **gpu_ds.dll / spu_ds.dll 必须与 dq4pc.exe 同目录**（`--gpu-ds-dll`/`DQ4_SPU_DLL` 可指定，
   但同目录同名优先）。
11. **savestate 变化**：FINAL18 档比 FINAL17 大（含 SPU NativeState 等字段），旧档可读；
   不保证旧版反读 FINAL18 档。
12. **验收范围**：headless + 真实窗口混合验收，未做全流程通关长测；个人自用。

---

## 6. 回退开关速查

| 场景 | 开关 |
|---|---|
| 默认 1x（零 opt-in） | `play_cn.cmd` / 无 `--gpu-ds-*` |
| 声音 = FINAL17 逐字节（legacy） | `--spu-compat` / `DQ4_SPU_COMPAT=1` / `advanced\play_cn_legacy_spu.cmd` |
| PGXP off（默认） | 不加 `--pgxp` |
| wide off（默认） | `--gpu-ds-wide off` |
| FMV 显示层放大 off（默认 1x） | 去掉 `--gpu-ds-res/--gpu-ds-scanout` |
| 纹理替换/postfx off（默认） | 不配置；或 `gpu_ds_gfx.ini` 全 off |
| DS 高倍回退 | `--gpu-ds-scanout 1`、`DQ4_DS_SCANOUT_SCALE=1` |
| 纹理替换禁用 | `--gpu-ds-texture-replacement off` / id16=0 |

---

## 7. 变更文件（相对 FINAL16，权威清单见 SIZES.csv）

| 文件 | 动作 | 说明 |
|---|---|---|
| `dq4pc.exe` | 替换 | FINAL18 合并主程序（约 157.6 MiB） |
| `gpu_ds.dll` | 替换 | FINAL18 GPU 核心（约 2.10 MiB） |
| `spu_ds.dll` | **新增** | native SPU v2（1.16 MiB；B 方案默认 native，跨进程读档已修复） |
| `play_cn.cmd` / `_dq4env.cmd` | 替换 | 默认启动器 + 共用环境（新增 v160/CodePages/SPU 探测） |
| `play_cn_ds.cmd` / `play_cn_quality.cmd` / `play_cn_soft.cmd` | 替换 | 必需五个中的其余三个 |
| `play_cn_framework.cmd` | 替换 | 旧回退启动器 |
| `data\fontdb\font1_8x14.bin` | **新增（补入）** | 8×14 名字/菜单侧车；FINAL18 发布目录缺，原生名字预览需要 |
| `data\fontdb\fontdb_extras.bin` | **新增（补入）** | ♪/〜 补充字模；FINAL18 发布目录缺 |
| `play_cn_8x.cmd` / `play_cn_wide4x.cmd` / `play_cn_wide6x.cmd` / `play_cn_fmv.cmd` | **新增** | 可选四档启动器 |
| `advanced\play_cn_{pgxp,fmv8x,wide1x,legacy_spu}.cmd` | **新增** | advanced 实验档（可选；legacy SPU 回退档） |
| `README.txt` | 替换 | FINAL18 说明 |
| `docs\FINAL18_NOTES.md` | **新增** | 本说明 |
| `data\cntext\cntext_inject.bin` | 不变 | v160（如目标包不是 v160，增量包会替换） |
| 镜像/BIOS/字库/CodePages/uitranslate | 不变 | 沿用 FINAL16 |

---

## 8. 许可与致谢

- 本端口为个人自用项目，不发布、不商用。
- GPU/PGXP/SPU/FMV/纹理替换/postfx 移植或参考自 **DuckStation**（CC-BY-NC-ND-4.0）。
- DQ4 原作版权归 Square Enix / Armor Project；请自备正版镜像与 BIOS。
- 详细的逐 agent 契约、合入门禁与证据：`build\tmp\dsabiint\`、`dsgpuport\`、`dspgxpport\`、
  `dsspuport\`、`dsspunative\`、`dsfmvport\`、`dswidefmvport\`、`dstexturepost\`、`dsqaref\`、
  `dsmergeaudit\`、`dsfinalqa\`、`dsintegration\`。
