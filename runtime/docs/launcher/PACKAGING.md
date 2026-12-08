# 打包与部署（launcher-config / 内部说明）

本文件随发布包放在 `docs\launcher\PACKAGING.md`，也可在仓库
`build\tmp\launcher-config\docs-src\PACKAGING.md` 查看源版本。

## 0. 产物

| 产物 | 位置 | 说明 |
|---|---|---|
| 配置契约 | `spec\launcher-config-spec.md` | 启动器配置/迁移/打包规格 |
| 默认配置模板 | `spec\launcher.ini` | 80 键，launcher 独占 |
| 映射表 | `spec\mapping-profiles.csv` / `mapping-settings.csv` / `mapping-args.csv` | profile→CLI、设置项矩阵、exe CLI 全表 |
| 生成脚本 | `tools\gen-mapping.ps1` | 从 `spec\catalog-data.json` 重新生成上述产物 |
| 参考解析器 | `tools\resolve-command.ps1` | launcher.ini → argv/env/CWD/INI merge（默认 dry-run） |
| 验收脚本 | `tools\verify.ps1` | 结构/旧 CMD 对照/参数/解析/打包清单 |
| 打包 | `tools\package.ps1` | 从 live 包生成 `dist\pack-root\` + MANIFEST/SHA256SUMS/VERSION |
| 部署/回滚 | `tools\deploy.ps1` | 默认 dry-run；`-Apply` 才写；备份 + manifest 可回滚 |
| 快捷方式 | `tools\make-shortcuts.ps1` | 桌面/开始菜单，默认 dry-run |

## 1. 打包（维护者）

```powershell
cd build\tmp\launcher-config
# 1) 生成/刷新映射与模板（改了 catalog-data.json 后必须重跑）
.\tools\gen-mapping.ps1
# 2) 独立验收（26 项，必须全 PASS；不会写 live）
.\tools\verify.ps1
# 3) 生成发布 staging（源目录只读）
.\tools\package.ps1 -Source D:\DQ4_PC_CN -LauncherExe <launcher-core 产出的 DQ4Launcher.exe>
#    可选：-IncludeGame（带 BIOS/镜像，体积大） -Zip（打 zip）
# 4) 校验 staging 清单
.\tools\verify.ps1 -PackageDir .\dist\pack-root
```

`dist\pack-root\` 布局 = 目标包根布局（见 spec §9.1）。`MANIFEST.csv` 记录每个文件的
`path,role,source,size,sha256`；`SHA256SUMS.txt` 可直接 `sha256sum -c` 校验。

打包脚本护栏：
- 输出目录必须解析到 `build\tmp\launcher-config\` 之下，否则拒绝（防误写 live）；
- 默认**不包含** `save\`、`game\`、`screenshots\`、`logs\`；`game\` 仅 `-IncludeGame`；
- 源目录任何文件都不修改；`launcher.ini` 若 staging 已存在则保留（不覆盖作者配置）。

## 2. 部署（维护者/用户可选）

```powershell
# 只看计划（默认，不写目标）
.\tools\deploy.ps1 -PackageRoot .\dist\pack-root -Target D:\DQ4_PC_CN
# 真正部署（自动备份到 <Target>\backup\deploy-<时间>\）
.\tools\deploy.ps1 -PackageRoot .\dist\pack-root -Target D:\DQ4_PC_CN -Apply
# 回滚
.\tools\deploy.ps1 -RollbackManifest D:\DQ4_PC_CN\backup\deploy-20261208-130000\deploy-manifest.json -Apply
```

部署规则：
- 游戏/启动器运行中拒绝部署（除非 `-Force`）；
- 只覆盖 MANIFEST 白名单：exe/dll/uitranslate/_dq4env.cmd/advanced\*.cmd/data\*/docs\launcher\*；
- **不写** `launcher.ini`（目标已存在时）、`save\*`、`game\*`（`-IncludeGame` 例外）、`screenshots\`、`logs\`；
- 每个被覆盖文件先复制到备份目录；失败按 manifest 自动回滚；
- 目标不存在或不是 DQ4 包根（无 `dq4pc.exe`/`launcher.ini`/`advanced`）时要求 `-Force`。

## 3. 快捷方式

```powershell
.\tools\make-shortcuts.ps1 -Target D:\DQ4_PC_CN            # dry-run 打印将创建的 .lnk
.\tools\make-shortcuts.ps1 -Target D:\DQ4_PC_CN -Apply     # 真正创建
```

桌面 `DQ4 汉化版.lnk`、开始菜单 `DeepSeek\DQ4 汉化版.lnk`，WorkingDirectory=包根，
图标优先 `assets\dq4launcher.ico`，否则用启动器 exe 内嵌图标。只创建/覆盖本工具管理的快捷方式。

## 4. 升级注意

- 升级只换程序与数据，`launcher.ini`/`save\`/`game\` 不动；
- 旧 `advanced\` CMD 随包更新（内容应与旧包逐字节一致，仅当维护者明确改过）；
- 每次部署后建议跑一次 `tools\verify.ps1 -PackageDir <staging>` 与游戏内门禁：
  `dq4pc.exe --panel-selftest`（PASS=172 FAIL=0）、`--keybind-selftest`（PASS=72）。

## 5. 已知前置（exe 侧）

- 即时存档目录覆盖需要 exe 新增 `DQ4_STATE_DIR`（当前未实现；`[compat] state_dir_env=0` 时启动器只读展示）；
- 游戏内设置面板缩减为 语言/开发菜单/作弊 是另一任务；完成前两处都能改设置（以启动器启动时值为准）；
- 面板删页后需同步 `--panel-selftest` 期望值。
