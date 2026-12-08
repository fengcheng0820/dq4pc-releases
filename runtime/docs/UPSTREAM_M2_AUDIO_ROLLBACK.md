# M2 声音稳定�?设备兼容 —�?回退说明（candidate: dq4pc_audiom2�?
本候选只�?C# �?4 个源文件（audio.cs / audio_wasapi.cs / settings.cs / spu.cs），
**不修�?* gpu_ds.dll / spu_ds.dll / data / 译文 / 字库；基座与 live `D:\DQ4_PC_CN` 当前
`dq4pc.exe`（sha256 709EF3AE…，�?final-ui-merge 15:40 版）同源�?
## 1. 正常回退（最快）

直接用部署前备份�?`dq4pc.exe` 覆盖即可（本候选不改任何配置文件格式；INI 向后兼容）：

```powershell
copy /Y D:\DQ4_PC_CN\dq4pc.exe.bak D:\DQ4_PC_CN\dq4pc.exe
```

或使�?final-ui 包内�?exe�?
```
build\tmp\final-ui-merge\bin\final-ui\dq4pc.exe
sha256 709EF3AE427E5E140EA9CCD40B85061DAD9937817EF4ADFCA7803CECF3367686
```

## 2. 运行时开关回退（不用换 exe�?
| 开�?| 效果 |
|---|---|
| `DQ4_AUDIO_OUTPUT=legacy` | 整体回到 FINAL21/23 �?waveOut 同步提交路径（也是历史故障回退开关） |
| `DQ4_AUDIO_BACKEND=waveout` | 强制 waveOut 后端（不�?WASAPI�?|
| `DQ4_AUDIO_BACKEND=wasapi` / `wasapi-exclusive` | 强制 WASAPI；失败默认仍回退 waveOut（安全） |
| `DQ4_AUDIO_STRICT_BACKEND=1` | M2 新增：显�?backend 失败�?*不回退**（严�?A/B 用，可能导致静音�?|
| `DQ4_AUDIO_RING_MS=<46..1000>` | 覆盖 ring 目标水位（外�?env 优先�?INI buffer_ms�?|
| `DQ4_AUDIO_LATENCY_MS=<5..1000>` | 覆盖 WASAPI 设备缓冲（外�?env 优先�?INI buffer_ms�?|
| `DQ4_AUDIO_BUFFERS=1..4` | waveOut 队列深度（原语义不变�?|
| `DQ4_AUDIO_SIM_NODEV_MS` / `DQ4_AUDIO_SIM_NODEV_FROM_MS` | M2 新增测试钩子：模拟无设备 / 运行中拔出（正常游玩不要设置�?|
| `DQ4_AUDIO_STATS=0` / `DQ4_AUDIO_DIAG_FILE=<path>` | 关闭统计 / 指定诊断文件 |

注意：`[audio] buffer_ms` 只有�?**�?00** 时才�?env（保持默认行为不回归）；
外部已设置的 `DQ4_AUDIO_RING_MS`/`DQ4_AUDIO_LATENCY_MS`/`DQ4_AUDIO_BUFFERS` 永远优先�?
## 3. 源码回退

```powershell
# �?final-ui-merge 树副本上不要应用 patch 即可；已应用则反向应用：
python build\tmp\audio-m2-fix\tools\apply_patch.py <基础src> <输出src> <patch>   # 正向
# 反向：用 patch 前备份的 src 覆盖，或直接删掉�?4 个文件的改动（推荐用备份/版本管理�?```

patch 文件：`build\tmp\audio-m2-fix\patch\audio_m2_vs_final-ui-merge.patch`�?9,7xx B�? 文件 / 52 hunk）�?已验证在 final-ui-merge 树副本上重放�?4 文件 sha256 与原候选源码逐字节一致（REPLAY PASS）�?
## 4. 风险与回退触发条件

如出现以下情况请立即回退 exe 并保�?`save\audio_diag.txt`�?- 进入游戏后持续无声（先看 diag `backend:`/`effective:` �?`[audio]` 日志）；
- 切设�?插拔耳机后卡顿或爆音（看 `sw=`/`reap=`/`losses=` 计数）；
- 退出游戏超�?~5 秒（看门�?close 响应问题则回退）�?
已知既有基线问题（非本候选引入、未修）：DS quickstate 退出码 0xC0000005、语言 INI 持久化�?`[memcard] path` 死键、面板改键单键等，详�?final-ui-merge REPORT�?