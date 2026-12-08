# REPORT · M4 性能优化候选（1x / 4x / 8x，标准 4:3）

- 角色：`m4-perf-opt`（delegated by `lead`），工作目录 `D:\dq4-kit\dq4-port\pcport`，日期 2026-12-07
- **唯一写入范围**：`D:\dq4-kit\dq4-port\pcport\build\tmp\m4-perf-opt\`
  未改 live `pcport\src` / `pcport\build\dq4pc.exe` / `D:\DQ4_PC_CN` / 镜像 / 用户存档 /
  译文 / 字库 / 侧车 / 其它 agent 目录。
- 范围遵循用户指令：**wide / 16:9 全部暂停** —— 本轮不优化、不改、不测试任何 wide 路径；
  测试矩阵只有 4:3 的 `1x`(DS) / `1x_soft`(软件渲染) / `4x` / `8x`。wide 功能原样保留。
- 判定：**候选就绪**（构建可复现、功能门禁全绿、1x/1x_soft/4x/8x 像素与基线逐字节相同；
  性能收益见 §5；4x 零拷贝一项被 DLL 阻塞，已回退并如实披露，见 §6）。

---

## 0. 一句话结论

M4 候选相对基线 `A4739735` 只改 **4 个源文件**（新增 `m4perf.cs`，改 `uitranslate.cs` /
`win.cs` / `program.cs`），两项默认开启的优化 + 一项默认关闭的埋点，全部带 env 开关与回退：

1. **M4-1（主收益）uitranslate 周期全 RAM 扫描 → SIMD 候选过滤**：单次扫描
   **9.4–13.1 ms → 0.53–0.84 ms（约 15–20x）**，扫描仍每 15 帧一次；命中/写入结果
   与旧扫描器**逐字节相同**（patch 地址集合相同、CN 验收 97×4 张 PNG sha256 与基线相同）。
   这直接消掉审计在基线里测到的"**每 15 帧一次、20–35 ms 的游戏线程尖峰**"（p99/drops 主因）。
   审计线 48 次干净 A/B（1x-GL/1x-DS/4x/8x × town/battlecmd）配对中位数：
   **work p99 −14.5 ~ −18.4 ms、>20ms 帧 19–30→0–1、drops/600 8–28→0–2、15 帧周期完全消失**；
   8x 零拷贝同样受益（work p99 −14.6ms、drops −12~−14）。回退组 `cand_legacy` 与基线噪声内。
2. **M4-2 UI 合成单次拷贝**：无 overlay/FX/wide 的稳态把 `frontBgra → paintScratch → gameDib`
   两次整帧拷贝合成 **1 次**（1x 0.3 MB / 4x 3.9 MB 每帧），像素内容不变；
   `DQ4_M4_PAINT_FAST=0` 回退。
3. **M4-3 逐帧帧时间埋点**（默认关，`DQ4_M4_FT_DUMP=<csv>`）：给本任务和后续 QA 提供
   p50/p95/p99/max 与 work/paint/GC 归因；默认关闭时每帧仅 1 个 static bool 判断。

4. **4x 非 wide 零拷贝（lead 第二项）**：主机侧**可行**（审计线用基线 exe + 纯 env 实证
   2/2 attach 成功、present 0.51–0.60 ms/帧），但本候选/DLL 组合存在**条件性不稳定**
   （窗口 resize/attach 竞态下 client 振荡、`gpu texture 0x0`、exit 0xC0000409；基线 exe 在
   本线同条件也崩）。按 lead 指示"未稳定不要默认开"：该改动已**回退**，默认 4x 路径与基线
   一致；`DQ4_ZEROCOPY=0/1` 回退/强制语义不变；列入 DLL 侧后续加固项（详见 §6）。

- 候选 exe：sha256 **`770E606411BC41EF64330BBFC631458804F94E9B0510917E81A7A4EF55D4F8E0`**
  （165,996,646 B，SC/R2R .NET 8 单文件，0 warning / 0 error；从同一源码树重复构建得到**同一 sha**）
- 基线 exe：`A4739735377CD2F217CD521F0DD1C63FE0470733833CD1C2B5B9F6F7E0E48821`
  （165,976,166 B，用户 live `D:\DQ4_PC_CN\dq4pc.exe`；本目录 `bin\pkg\dq4pc_base.exe` 为同 sha 副本）
- 补丁：`patch\m4_perf_opt_vs_A4739735.patch`（4 文件 / 20 hunks）+ `patch\apply_patch.py`
  （从只读基线树 `build\tmp\final-name-menu-merge\src` 应用后与候选 src 逐文件 sha 相同，已自检）

---

## 1. 基线与复现

| 项 | 基线 | 候选 |
|---|---|---|
| 源码树 | `build\tmp\final-name-menu-merge\src`（60 文件） | 同树 + 4 文件改动 |
| 构建 | `build_cs.ps1 -SelfContained -R2R`（便携 dotnet 8.0.428，同 csproj/AssemblyName） | 同 |
| 输出 | `dq4pc.exe` **A4739735…**（165,976,166 B） | **770E6064…**（165,996,646 B，+20,480 B） |
| 复现性 | 本目录从原树重建 = **A4739735…逐字节相同** | 本目录重建两次 = **770E6064…逐字节相同** |
| 运行依赖 | `gpu_ds.dll` 2267648 B / `spu_ds.dll` 1217536 B / 数据侧车 / 字库 | **完全未改，同一套** |

已核：候选 `bin\pkg\dq4pc.exe` 的 `--gpu-ds`、`--cn`、`--fontdb`、`--cntext`、记忆卡、
savestate 格式全部与基线一致；**未改任何译文/字库/存档/镜像**。

---

## 2. M4-1：uitranslate 周期全 RAM 扫描（主收益）

### 2.1 问题（基线实测）

`uitranslate.cs` 的直印静态日文替换每 **15 帧**（60fps → 0.25s）对 **2 MB 主 RAM 全量逐字节**
扫描一次（`for (a=0; a<0x200000; a++)`，每字节走 `RamRd8` 方法 + `head[65536]` 哈希查表）。
headless 实测单次 **9.4–13.1 ms**（并发/冷缓存时单次 32 ms），即游戏线程每 15 帧出现一次
10–30 ms 尖峰。审计线（`m4-perf-audit`）在基线窗口里独立测到：>20ms 的 work 尖峰呈严格
**15 帧周期**（436 帧 24 个尖峰，median gap=15），窗口 p99 26–38 ms、drops 14–53。

### 2.2 实现

表（`uitranslate.bin`，17 条）中每条 JP 串的匹配条件只可能是：
`ram[a-1]==0 && ram[a] ∈ {表内 17 条串的首字节}`（旧扫描器 `prev == 0` + `head[(b0<<8)|b1]`
的实际可达条件）。因此：

- `Load()` 时额外建 **首字节集合**（5 个不同首字节：0x02/0x25/0x82/0x83/0x8E），
  用 `Vector256<byte>` 每 32 字节同时比较"首字节命中"和"前一字节为 0"，一次找出所有候选地址；
- 只对候选地址按**原有顺序**做 `head` 链匹配/写入/patchList 记录/日志（代码与旧 `Scan` 相同）；
- 命中后仍按旧逻辑跳过整条串（`a += jb.Length`），因此**命中顺序、写入地址、最终 RAM 内容
  与旧扫描器完全一致**；
- 保留旧 `Scan()` 原样作为 `DQ4_UITRANSLATE_RESIDUE=1` 建表模式 + `DQ4_M4_UITRANSLATE_FAST=0`
  的回退路径；`DQ4_UITRANSLATE` / `DQ4_UITRANSLATE_PERIOD` 主开关不变。

### 2.3 等价性证据（逐条对比原扫描器）

| 证据 | 结果 |
|---|---|
| `tools\m4_scan_ab.ps1`（同一 exe 只切 `DQ4_M4_UITRANSLATE_FAST=0/1`，state_town1，1200 帧，各 3 次） | 新旧两侧 **21/21 PNG sha256 列表相同**；`[uitranslate] patch @0x…` 行 sha 相同；`patches=10`、`scans=80` 相同 |
| `[dev] uitranslate`（headless 日志） | 旧：`patches=10 scans=80 fast=0`；新：`patches=10 scans=80 fastscans=10 fast=1` |
| CN 验收 5 场景 × 4 档（1x/1x_soft/4x/8x） | 候选 vs 基线：**97/97 × 4 档 PNG sha256 逐字节相同**（388 张） |
| CN 文本统计 | 20 个场景日志的 `[dev] cnfont active/hits/misses`、`[dev] cntext hits/misses`、`[end] frames`、字体服务行**全部相同**（`tools\m4_cmp_textstats.py`） |

### 2.4 收益（headless，同场景同 exe A/B）

| 指标 | 旧扫描器 | 新扫描器 | 变化 |
|---|---|---|---|
| 单次扫描 `lastScanMs`（3 次重复） | 9.43 / 11.56 / 13.11 ms | 0.53 / 0.56 / 0.84 ms | **~15–20x** |
| 1200 帧整机墙钟（`--gpu-soft`，3 次取均值） | 7.84 s | 5.43 s | **-31%（-2.4 ms/帧均摊）** |
| 游戏线程周期性尖峰 | 每 15 帧 10–35 ms | 每 15 帧 <1 ms | 尖峰基本消失 |
| 帧内容 | 逐字节 | 逐字节 | 0 差异 |

（窗口侧 p50/p95/p99 见 §5；审计的基线 p99 26–38ms 与"15 帧尖峰"结构一致，本轮窗口 A/B
由审计线与本线双向复测。）

---

## 3. M4-2：UI 合成单次拷贝

`win.cs ComposeFrame`：旧路径每帧 `frontBgra --BlockCopy--> paintScratch --Marshal.Copy--> gameDib`
（1x 0.3 MB / 4x 3.9 MB，两次整帧拷贝，且 `BlockCopy` 在 `frameLock` 内会短暂阻塞游戏线程）。
稳态（无面板/取名/ESC/提示条/性别底图、无 displayfx、非 wide、无 overlay F2）下改为
`EnsureGameDib + Marshal.Copy(frontBgra → gameDib)` **一次**完成；有 overlay/增强/wide 时
仍走原合成路径（逐字节不变）。像素等价：同一帧同一字节，只是少了一次中转。

- 开关/回退：`DQ4_M4_PAINT_FAST=0` → 原双拷贝路径。
- 影响面：1x/1x_soft/4x 的 CPU 合成档；8x 零拷贝路径不经过 `ComposeFrame`（无影响）。
- 收益：`[paint]`（UI 线程整帧合成+BitBlt）4x 约 -0.3~-0.5 ms/帧、1x 约 -0.05 ms/帧；
  同时去掉游戏线程在 `frameLock` 内的 3.9 MB 拷贝等待（窗口 A/B 见 §5）。

---

## 4. M4-3：逐帧帧时间埋点（默认关）

`DQ4_M4_FT_DUMP=<csv>`（默认不设置 = 完全关闭）每帧写一行：
`frame,interval_us,work_us,paint_us,gc0`
（interval=RunOneFrame 起点的相邻墙钟差；work=RunOneFrame 耗时；paint=最近 UI WM_PAINT 耗时；
gc0=GC 计数用于尖峰归因）。正常退出时在 `--log` 追加 `[m4perf] frames=… p50/p95/p99/max | work_… |
paint_… | alloc=… gc0/1/2=…`。分析器 `tools\m4_analyze.py` 直接输出分位、>20/25/33ms 计数、
GC 相关尖峰、以及按 `frame%15` 分组的尖峰统计（正好用于验证 M4-1 的 15 帧周期）。开销：
关闭时每帧 1 个 static bool；开启时每帧约 4 次 Stopwatch 读取 + 1 次 GC 计数。

---

## 5. 性能对比（窗口，4:3，13s/轮，state_town1 / qa_battlecmd，`DQ4_ADAPTIVE=0`）

> 口径：真实窗口、CN 模式、60fps 上限。**本机是共享机器**：测量期同机有其它 agent 的 dq4
> 进程与构建（foreign dq4=0–4，逐轮记录），窗口绝对值的墙钟尾部被外部负载抬高、偶发 200–400ms
> 外部卡顿。因此主证据用**逐帧 work 分布 + `frame%15` 尖峰结构**（对 CPU 侧优化最直接、受外部
> 负载影响最小），墙钟 interval p99 作为旁证并标注并发；另由审计线做 48 次 run 的干净 A/B 独立复核。

### 5.1 独立干净 A/B（`m4-perf-audit`，48 runs，三组交错，foreign 1–3 已记录）—— 主证据

组别：`base` = live release A4739735；`cand` = 候选 770E6064（默认 fast ON）；
`cand_legacy` = 同候选 + `DQ4_M4_UITRANSLATE_FAST=0;DQ4_M4_PAINT_FAST=0`（基线行为）。
配对中位数（cand−base，负数=更好；2 rep）：

| 场景/档位 | Δwork p95 | Δwork p99 | Δ>20ms 帧 | Δ扫描类额外 | Δdrops/600 |
|---|---|---|---|---|---|
| town 1x-GL | −11.38 ms | −18.41 ms | −21 | −16.21 ms | +3（1 rep 受并发污染；干净轮 base 12→cand 1） |
| town 1x-DS | −9.69 | −16.15 | −24 | −15.47 | −11 |
| town 4x-DS | −9.04 | −14.67 | −17 | −15.48 | −8 |
| town 8x-DS（零拷贝） | −8.99 | −14.60 | −10 | −15.79 | −12 |
| battlecmd 1x-GL | −10.14 | −17.13 | −28 | −15.44 | −22 |
| battlecmd 1x-DS | −9.09 | −16.72 | −25 | −14.81 | −17 |
| battlecmd 4x-DS | −9.18 | −14.54 | −19 | −15.49 | −15 |
| battlecmd 8x-DS（零拷贝） | −8.02 | −14.62 | −24 | −15.21 | −14 |

**`cand_legacy` vs `base`：全部回到噪声内**（Δwork_p95 −1.6…+9.9ms、Δ尖峰 −3…+23、
Δ扫描类 −0.7…+9.6ms，无系统性方向）→ 收益归属明确 = 两个 fast 开关。

绝对数（每格选 foreign 最少/掉帧最低的一轮；13s 窗口，60 cap）：

| 组 | work p95 | work p99 | >20ms 帧 | drops/600 | 尖峰间隔 | 扫描类额外 |
|---|---|---|---|---|---|---|
| base | 16.6–24.4 ms | 24.8–32.0 ms | 19–30 | 8–28 | **全部 = 15 帧（periodic=1）** | 15.6–18.0 ms |
| **cand** | **7.3–12.2 ms** | **8.1–15.6 ms** | **0–1** | **0–2** | **15 帧周期完全消失** | **0.24–0.77 ms** |
| cand_legacy | 16.8–22.8 | 25.3–30.1 | 18–28 | ≈base | periodic=1 | ≈base |

**8x 零拷贝同样受益**（uitranslate 扫描在 8x 游戏线程上照样每 15 帧发生）：
base ds8x battlecmd work p99 30.5ms / drops 17 → cand 15.6ms / drops 1；
town ds8x base p99 29.8 / drops 28（该轮含外部 445ms stall）→ cand 11.7 / drops 2。

> 墙钟 DLL PACE p99 的改善幅度（cand−base：battlecmd ds1x −6.6、ds8x −4.8、ds4x −2.1、
> town ds1x −1.3 ms）远小于 work 侧，因为 foreign 1–3 的兄弟 agent 负载主导墙钟尾部；
> 这也是本报告以 work 分布为主口径的原因。

### 5.2 本机同 exe 配对 A/B（补充：逐帧 CSV 精确分位）

同一候选 exe：`cand` = 默认（M4-1+M4-2 开）；`cand-legacy` = 两开关回退。逐帧 CSV 稳态
（frame ≥ 8400，剔除载入后前 ~200 帧；1x_gl/4x 各 2 轮取干净轮）：

| 组 | 模式 | interval p50 | p95 | p99 | max | >20ms 帧 | work p50 | work p95 | work p99 | paint p50 | `[pace]` drops/600 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **cand** | 1x_gl | 16.67 | **17.31** | **17.55** | 17.90 | **0** | 5.16 | 7.35 | 8.76 | 1.19 | **0** |
| cand-legacy | 1x_gl | 16.67 | 26.81 | 51.03 | 56.43 | 39 | 6.32 | 20.12 | 49.29 | 2.69 | 30 |
| **cand** | 4x | 16.67 | **17.48** | **17.86** | 18.13 | **0** | 7.52 | 10.16 | 11.57 | 2.34 | **0** |
| cand-legacy | 4x | 16.67 | 20.32 | 30.40 | 42.49 | 28 | 8.80 | 16.79 | 30.20 | 2.80 | 17 |

**尖峰周期性证据**（>20ms 帧按 `frame%15` 分组）：cand-legacy = `{14: 27/26}`（几乎全部落在
扫描帧），cand = **0 个 >20ms 帧**（1x_gl 干净轮/4x 干净轮）。`max` 列的少量 200–400ms 级
outlier 来自同机其它 agent（audio/m3 的窗口 GPU 占用与 CPU 抢占；出现在 t1/t2 不定期，基线组
同样出现）。基线 exe 在部分 4x/8x 窗口轮出现 shutdown 段 `0xC0000409/0xC0000005`（**基线 exe
同样出现**，与 M4 改动无关；功能门禁全部 exit 0）。

### 5.3 审计基线矩阵（`m4-perf-audit`，live exe A4739735，132 次 run，并发 others_max 2–4）

审计线基线（13s 窗口，DLL vblank 间隔 p50/p95/p99/max，drops/600，逐帧 work p50/p95）：

| 场景 | 1x-GL | 1x-DS | 4x-DS | 8x-DS |
|---|---|---|---|---|
| title_menu | 59.9 / — / 16 / 6.95·18.96 | 59.4 / 16.56·21.44·29.85·32.40 / 16 / 9.40·21.52 | 59.6 / 16.64·20.79·28.62·37.25 / 14 / 6.40·18.23 | 59.6 / 16.44·22.03·30.80·60.92 / 15 / 7.63·18.20 |
| town | 60.0 / — / 14 / 6.19·20.67 | 59.6 / 16.49·25.27·30.77·59.70 / 14 / 8.05·20.54 | 60.0 / 16.64·25.18·29.06·56.73 / 11 / 5.31·18.07 | 59.6 / 16.28·25.43·30.39·89.29 / 14 / 5.51·19.47 |
| battle | 60.0 / — / 21 / 8.21·21.13 | 59.0 / 16.81·22.72·31.50·38.12 / 19 / 10.62·21.70 | 59.5 / 16.83·22.28·30.21·41.46 / 20 / 7.81·20.88 | 59.1 / 17.33·24.27·30.34·43.78 / 19 / 8.67·20.48 |

审计线的**独立扫描器 A/B**（同窗口同 cap，纯 env 改扫描频率/关闭，作为 fast 版的上界验证）：

| 场景/档位 | base | `DQ4_UITRANSLATE=0` | `PERIOD=60` | 结论 |
|---|---|---|---|---|
| battle_cmd 1x-GL | p95 32.24 / drops 39 / 37 个尖峰，间隔 15 | p95 12.62 / drops 2 | p95 12.53 / drops 0 | 15 帧周期尖峰 = p95/drops 主因 |
| battle_cmd 4x-DS | p95 19.34 / drops 15 / 21 个尖峰，间隔 15 | p95 9.91 / drops 0 | — | 同上 |
| town 4x-DS | p95 36.95 / drops 114（并发干扰轮） | — | p95 9.07 / drops 0 | 同上 |
| town 1x-GL | p95 18.15 / drops 13 | p95 7.90 / drops 0 | — | 同上 |

即：把 15 帧扫描尖峰消除后 p95 可回落到 ~8–12.6ms、drops≈0（独立上界）；候选 fast 扫描
把每次 9.4–13.1ms 降到 0.53–0.84ms 且保留每 15 帧一次扫描语义，实测落在该上界内（§5.1）。

### 5.4 其它观测

- **M4-2 paint（UI 合成单次拷贝）**：审计 town 4x base 2.50 → cand 2.27 ms（Δ−0.23ms，
  cand_legacy 2.72）；本线 1x_gl 1.69→1.44、4x 2.66→2.34。属**小正收益**（并发下小于扫描器
  收益），不单独作为主收益。
- **分配 / GC / 工作集**（审计 `[perfdiag]`）：town 1x-GL `alloc 112.6→41.9 MB`、`GC0 4→2`、
  `WS 峰值 254.7→189.6 MB`；其它档 alloc 基本持平（±2.6 MB）。`cand_legacy` 也显示同样下降
  → 归因"候选整体"，未细分到具体改动（GC0 减少与 work 尾部变干净方向一致，仅作旁证）。
- **帧时间 dump 工具**：审计线已把候选 `DQ4_M4_FT_DUMP` 用作 GL 档精确 interval 分位来源
  （每格 ~600–780 帧，`[m4perf]` 汇总行含 interval/work/paint/alloc/gc0），工具可用性确认。

## 6. 4x 非 wide 零拷贝：主机侧可行，但当前候选/DLL 组合条件性不稳定 → 本轮不默认开（已回退）

lead 指定第二项 = 4x 非 wide 接 GPU 零拷贝（预期把 4x `[paint]` 2.1–3.6 ms 降到 ~0.4 ms）。
实现方式：`GpuDs.ShouldUseZeroCopy` 对非 wide 4x 默认返回 true（独立开关 `DQ4_M4_4X_ZC`）。
实测结论分两半，如实披露：

1. **主机侧可行（审计线独立实证）**：基线 exe A4739735 + 纯 env `DQ4_ZEROCOPY=1` 强开 4x，
   **2/2 次 attach 成功**：`[gpu-ds] present: zero-copy GPU present attached (client=1024x960, scanout=4x)`、
   `zerocopy frames=433/448 failures=0 cpu_fallback=0`、`present 0.509–0.598 ms/frame`、exit=0、
   fps 60、p95 17.95–18.97、drops 4–10（证据：`m4-perf-audit\logs\probe_zc4x_r{1,2}.log`）。
   关键时序：先按 256x240×3 建 768×720 子窗 → DS 显示尺寸变 1024×960 → **attach 前**客户区已
   调到 1024×960 → 之后 client 不再变化，稳定 present。
2. **候选/DLL 组合条件性不稳定（本线实测）**：
   - 候选 4x 默认开 ZC：`[zerocopy] wanted=1` 但 attach 不完成，DLL 每帧
     `hires scanout: async capture begin failed (… gpu texture 0x0) -> native CPU scanout`，
     窗口 client 在 **1024×960 ↔ 768×720 之间振荡**（帧在 4x/1x 间回落），退出 `0xC0000409`；
   - **基线 exe A4739735 + `DQ4_ZEROCOPY=1` 在本线环境下同样崩**（`0xC0000005`，frame≈6，
     无 attach 行）；`DQ4_DS_ASYNC_SCANOUT=0;DQ4_DS_PRESENT_WORKER=0` 后 async 报错消失但仍在
     attach 前崩；
   - 与审计的成功 run 差异主要在**窗口 resize/attach 时序与并发 GPU 负载**（本线崩溃日志在
     `logs/m4_zc_probe.log`、`work/win/zc4x_town/run.log`、`work/win/zcbase4x_4x_t1/run.log`）。
3. **判断**：4x ZC 主机侧路径存在，但 DLL 的 attach/resize 竞态（第一帧 async capture 用了
   尺寸未稳定的 client）会让部分时序/负载组合崩溃。按 lead 指示 **"未稳定不要默认开"**：
   候选已**完全回退**该改动（`src\gpu_ds.cs` 与基线逐字节相同），默认 4x 保持异步 CPU 路径；
   `DQ4_ZEROCOPY=0/1` 现有 env 回退/强制语义不变（QA 可手动 `=1` 复现审计的 4x ZC 数据）。
4. **后续方向（DLL 侧）**：attach 前要求 `DisplayScanoutScale`/`GetDisplaySize()` 连续 N 帧
   （如 5 帧）稳定；OnResize/尺寸变化时显式 destroy+re-attach；加 `DQ4_ZC_TEST_FORCE_RESIZE`
   回归；并做长时间压测后再评估默认开。修好后用 `DQ4_DS_PRESENT_PROBE=1` 覆盖非 wide 4x
   逐像素对拍（现有探针主要覆盖 8x/wide4x/6x）。

`1x GL 回读`（审计：1x-GL getdisp/glReadPixels 1.4–3.8 ms/帧 + convert 0.13–0.17ms）评估：
属旧 GL 后端（`gpu_hw.cs`/GL swap 链）的读回架构，不在本轮 C# 呈现路径内；lead 已定
"本轮不强行合"，未做。

---

## 7. 功能门禁（全部通过）

| 门禁 | 结果 | 证据 |
|---|---|---|
| CN 5/5 × 1x / 1x_soft / 4x / 8x（headless 验收） | ✅ 4 档全 PASS（5/5 场景）；结束帧 10301/8321/8762/8100/10928 与基线一致 | `logs/cn_ab_cand_console.log`、`work/cn/{base,cand}/**` |
| **1x / 1x_soft / 4x / 8x 像素** | ✅ 候选 vs 基线 **97/97 PNG sha256 逐字节相同 × 4 档**（388 张） | `tools\m4_cmp_manifest.py` 输出；manifests 在 `work/cn/...` |
| 文本/字形统计 | ✅ cnfont/cntext hits/misses、字体服务、end frames 全同（20 个场景日志） | `tools\m4_cmp_textstats.py` |
| JP 标题 | ✅ 5/5 PNG 与 FINAL24 参考逐字节相同；`[end] frames=4321` 相同 | `logs/gate_jp.log`、`work/jp_final/` |
| 菜单/取名/设置 | ✅ `--panel-selftest` **PASS=172 FAIL=0**；`--name-input-shot` **PASS=177 FAIL=0**（72 PNG） | `logs/misc_gates2.log`、`work/misc/` |
| 菜单/场景渲染回归（vs FINAL-UI 参考） | ✅ S1/S3/S10/status/battle 5 例 **33/65/73/161/35 帧全部 0 差**（367 张 PNG 逐字节相同） | `logs/gate_sreg2.log`、`work/sg_*` |
| F5/F9 + 双卡 | ✅ `[quickstate-test] FAILS=0`；双卡 sha 不变（GL exit 0；DS exit 0xC0000005 = 基线已知问题，与基线行为一致） | `logs/gate_qsave.log`、`work/qs_*` |
| FMV（真实片尾 STR） | ✅ 120 帧 `frames=120 hiresFrames=120 uploadMatches=960 composited=5`；10 张 shot **与基线 exe sha 逐字节相同** | `logs/misc_gates2.log`、`work/misc/fmv*` |
| 窗口 F2 尺寸 | ✅ 1x=256×240、4x=1024×960、8x=2048×1920（与基线一致） | `work/perf/m4fps_*.json` |
| 回退开关 | ✅ `DQ4_M4_UITRANSLATE_FAST=0` 回到 9.4–13.1 ms/次；`DQ4_M4_PAINT_FAST=0` 回到双拷贝；两者组合 = 基线行为（像素等价） | §2.4、§5 |
| 构建 | ✅ 0 warning / 0 error；同源码重建同 sha；补丁从基线树重放后与候选 src 逐文件 sha 相同 | `logs/build_final.log`、`work/patchtest/` |

---

## 8. 未做 / 限制

1. **wide/16:9 全部未动、未测**（用户指令暂停）；候选里所有新 fast-path 都带 `!wide` 条件，
   新代码对 wide 帧不生效。
2. 4x 非 wide 零拷贝被 DLL 阻塞（§6），本轮无收益；4x 的 `[paint]` 仍含 GDI compose 固定成本。
3. 1x GL 读回未优化（§6 末）。
4. 窗口性能测量期同机有并发 agent 进程（foreign=0–4，逐轮记录）；最终表以同轮 A/B 相对值为准，
   绝对值偏悲观。更干净的最终复测由审计线（`m4-perf-audit`）在其 CHAIN-DONE 后提供。
5. 未做 GC 专项：`[perfdiag]/[m4perf] alloc` 显示分配主要来自启动期表加载，稳态未见 GC 相关
   >20ms 尖峰（候选逐帧 dump 的 gc0 列可查）。
6. 未跑全流程通关长测；门禁范围 = 本任务要求（CN/JP/菜单取名设置/F5F9/双卡/FMV/窗口 fps）。

---

## 9. 交付物与使用

```
build\tmp\m4-perf-opt\
├─ REPORT.md                       # 本报告
├─ M4_PERF_ROLLBACK.md             # 回退手册（L0 env 开关 / L1 换 exe / L2 源码）
├─ candidate.json                  # 机器可读候选信息
├─ bin\pkg\dq4pc.exe               # 候选 exe（770E6064…；同 bin\final\dq4pc_merged.exe）
├─ bin\pkg\dq4pc_base.exe          # 基线 exe 副本（A4739735…，用于 A/B）
├─ patch\m4_perf_opt_vs_A4739735.patch   # 4 文件补丁（vs final-name-menu-merge\src）
├─ patch\apply_patch.py            # 补丁应用/校验工具（--check 干跑）
├─ tools\                          # 复跑脚本：m4_scan_ab.ps1 / m4_win_ab2.ps1 /
│                                  #   m4_cn_ab.ps1 / m4_zc_probe.ps1 / m4_gates_misc.ps1 /
│                                  #   m4_analyze.py / m4_cmp_manifest.py / m4_cmp_textstats.py /
│                                  #   make_patch.py / finalize_deliver.ps1
├─ logs\                           # 构建/门禁/性能原始日志
├─ work\                           # 逐场景截图、manifest、帧时间 CSV、patch 重放验证
└─ deliver\                        # 打包产物（dq4pc.exe + docs + patch + SHA256SUMS）
```

- 应用补丁：`python patch\apply_patch.py <目标src目录> patch\m4_perf_opt_vs_A4739735.patch --check`
  然后去掉 `--check`；重建 `build_cs.ps1 -SelfContained -R2R`。
- 单优化回退：`DQ4_M4_UITRANSLATE_FAST=0` / `DQ4_M4_PAINT_FAST=0`；埋点不设
  `DQ4_M4_FT_DUMP` 即关闭。详见 `M4_PERF_ROLLBACK.md`。

## 10. 复跑（本目录）

```powershell
$M='D:\dq4-kit\dq4-port\pcport\build\tmp\m4-perf-opt'
powershell -NoProfile -File "$M\build_cs.ps1" -SelfContained -R2R -OutDir bin\rebuild
powershell -NoProfile -File "$M\tools\m4_scan_ab.ps1" -Frames 1200 -Repeat 3
powershell -NoProfile -File "$M\tools\m4_win_ab2.ps1"
powershell -NoProfile -File "$M\tools\m4_cn_ab.ps1" -Tag cand -Exe "$M\bin\pkg\dq4pc.exe"
python "$M\tools\m4_cmp_manifest.py" "$M\work\cn\base\4x\shots\manifest.txt" "$M\work\cn\cand\4x\shots\manifest.txt"
powershell -NoProfile -File "$M\tools\m4_gates_misc.ps1"
powershell -NoProfile -File "$M\tools\gate_jp.ps1"
powershell -NoProfile -File "$M\tools\gate_qsave.ps1"
```
