# DQ4 PC 汉化版 · GitHub Release 仓库

这个仓库只做一件事：**推 tag 后自动打包 DQ4 PC 运行时 + 启动器，生成 `latest.json`，创建 GitHub Release 并上传资产。**
不做构建（`dq4pc.exe` / 启动器由本地构建后同步进来），不包含游戏镜像、BIOS、存档。

> 建议仓库设为 **private**：`gpu_ds.dll` 为 DuckStation 派生（CC BY-NC-ND），游戏数据不宜公开分发；
> 本仓库与流水线只用于个人/内部发布。公开分发前请自行确认许可证与素材授权。

## 1. 发布物（Release assets）

| 资产 | 固定命名 | 内容 |
|---|---|---|
| 游戏运行时 zip | `DQ4PC_runtime_<version>.zip` | `dq4pc.exe`、`gpu_ds.dll`、`spu_ds.dll`、`System.Text.Encoding.CodePages.dll`、`uitranslate.bin`、`_dq4env.cmd`、`data\`、`docs\`、`advanced\` 发布 CMD |
| 启动器 | `DQ4Launcher.exe` | 启动器主程序（固定名） |
| 启动器配置 | `DQ4Launcher.exe.config` | 启动器 .NET Framework 配置 |
| 更新元数据 | `latest.json` | 供自动更新客户端读取，见 §4 |
| 校验和 | `SHA256SUMS.txt` | 上述资产的 sha256（`sha256sum -c` 兼容） |

运行时 zip **不包含**：`game\`、`save\`、`launcher.ini`、`textures\`、`screenshots\`、`logs\`、`backup\`、`texts\`、`work\`；
`advanced\` 只打包发布 CMD（当前 32 个），研发用 `play_cn_debug*` 被排除。`launcher.ini` 由启动器首次运行时自行生成，升级不覆盖。

## 2. 仓库结构

```
.github/workflows/release.yml   # tag / 手动触发；打 zip、算 hash、生成 latest.json、建 Release
scripts/package.ps1             # 打包 + latest.json + SHA256SUMS + release-manifest + 自检
scripts/verify-release.ps1      # 本地/远端资产 sha256+size 一致性校验（失败即失败）
scripts/resolve-release.ps1     # tag/version/notes 解析（tag 模式与手动发布共用）
scripts/sync-runtime.ps1        # 从 live 包同步 runtime/ 白名单文件（默认 dry-run）
scripts/lib/ReleaseLayout.ps1   # 白名单/排除规则唯一来源
runtime/                        # 运行时源文件（建议 Git LFS；也可改用下方方案 B/C）
release-notes/                  # 每个版本的发布说明：<version>.md
VERSIONING.md                   # 版本/tag/notes/手动发布规则
VERSION_NOTES.md                # 脚手架版本说明 + 每版 notes 约定
```

## 3. 首次建仓 / 推送 / 打 tag

前置：Windows + PowerShell 5.1/7、Git、[Git LFS](https://git-lfs.com/)、GitHub CLI（可选但推荐）。
`runtime/` 里不要放 `save\`、`game\` 等；同步脚本已强制白名单。

### 3.1 初始化仓库

```powershell
cd D:\dq4-kit\dq4-port\pcport\build\tmp\github-release-ci\repo
git init
git lfs install

# 方案 A：把 D:\DQ4_PC_CN 的发布载荷同步到 runtime\（默认 dry-run，先看一眼）
.\scripts\sync-runtime.ps1 -Source D:\DQ4_PC_CN
.\scripts\sync-runtime.ps1 -Source D:\DQ4_PC_CN -Apply -Force

# 检查计划/排除项正确后再提交；dq4pc.exe 约 166MB，必须走 LFS（.gitattributes 已配置）
git add .
git commit -m "DQ4 PC release scaffolding + runtime payload"
```

在 GitHub 新建仓库（建议 private），然后：

```powershell
git branch -M main
git remote add origin https://github.com/<owner>/<repo>.git
git push -u origin main
```

### 3.2 第一次发布

```powershell
# 1) 写版本说明（推荐）：release-notes/1.2.3.md
#    也可用 annotated tag 正文；workflow_dispatch 也支持 notes 输入。
# 2) 提交
git add release-notes/1.2.3.md
git commit -m "release notes 1.2.3"
git push

# 3) 打 annotated tag 并推送（push tag 才是自动发布触发点）
git tag -a v1.2.3 -m "DQ4 PC v1.2.3 ..."
git push origin v1.2.3
```

或使用手动发布（不依赖本地 tag，workflow 会在目标 commit 上创建 tag）：

```powershell
gh workflow run release.yml --repo <owner>/<repo> -f version=1.2.3 -f notes="DQ4 PC v1.2.3 ..."
```

### 3.3 之后的每次发布

1. 更新 runtime 文件（重新跑 `sync-runtime.ps1 -Apply -Force`，或用方案 B/C 换源）；
2. 写 `release-notes/<new-version>.md` 并提交；
3. `git tag -a v<new-version> -m "..." && git push origin v<new-version>`。

## 4. latest.json 契约（严格 4 个顶层字段）

```json
{
  "version": "1.2.3",
  "notes": "DQ4 PC v1.2.3 ...",
  "launcher": {
    "url": "https://github.com/<owner>/<repo>/releases/latest/download/DQ4Launcher.exe",
    "sha256": "<64位小写hex>",
    "size": 123
  },
  "game": {
    "url": "https://github.com/<owner>/<repo>/releases/latest/download/DQ4PC_runtime_1.2.3.zip",
    "sha256": "<64位小写hex>",
    "size": 123
  }
}
```

- `version`：无 `v` 前缀的 `x.y.z`；tag 为 `v<version>`。
- `sha256`：小写 64 位 hex；`size`：JSON number（字节）。
- 只有 latest 稳定通道，没有 channel/platform/signature/min_launcher_version 字段。
- `latest.json` 固定从 `releases/latest/download/latest.json` 获取；发布流程会确认本版本确为仓库 latest 后才算成功。
- 本地打包脚本会回读 `latest.json` 并校验每个 sha256/size 与实际文件一致；workflow 上传后还会通过 GitHub API 的 asset size/digest 复核（无 digest 时下载资产重算 sha256），不一致直接失败。

## 5. 运行时源（三选一）

CI 打包需要 `dq4pc.exe` 等源文件，按仓库变量/ runner 选择：

| 方案 | 设置 | 说明 |
|---|---|---|
| A. LFS（默认） | 无 | `runtime/` 提交载荷，checkout 时 `lfs: true`。LFS 有存储/带宽额度，频繁发布可考虑 B。 |
| B. 源 Release 资产 | 仓库 Variables：`SOURCE_RELEASE_TAG`、`SOURCE_RELEASE_ASSET` | 用一个已上传的运行时 zip 作为主源；workflow `gh release download` 解压，并尝试从同一 Release 取 `DQ4Launcher.exe` / `.config`（取不到则回退到仓库 `runtime\` 中版本管理的这两个小文件）。可避免 LFS 带宽。 |
| C. Self-hosted runner | Variables：`RUNNER_LABEL`（runner label）、`SOURCE_DIR`（如 `D:\DQ4_PC_CN`） | 直接读运行机上的 live 包；需自建 Windows runner，默认 `runs-on` 走 `windows-latest`。 |

方案 B 首次引导：先在本地打包/整理一个基线运行时 zip，手工建一个 **source release** 并上传该 zip，
把两个变量指向它。运行时 zip 根目录必须是包根（含 `dq4pc.exe`）。
启动器资产无版本依赖，推荐把 `DQ4Launcher.exe` + `DQ4Launcher.exe.config` 也上传到同一个 source release，
或继续提交在 `runtime\`（workflow 会自动回退读取）；两者都没有会明确失败。

## 6. 流水线行为与失败语义

`push tag v*.*.*` 或 `workflow_dispatch`：

1. 解析 version/tag/notes：tag 模式强制 tag=`v<version>`；手动输入带不带 `v` 都接受，但必须与 tag/notes 一致。
2. 读源并打印白名单 preflight（文件数、字节数、关键文件 sha256、advanced 发布 CMD 数）。
3. `scripts/package.ps1`：staging → zip → sha256/size → `latest.json` → `SHA256SUMS.txt` → `release-manifest.json`，内部逐项自检。
4. `scripts/verify-release.ps1` 本地深度校验：`latest.json` 字段/URL 形状、资产 hash/size、zip 全量解压比对每个文件 sha256、排除项检查。
5. 上传 workflow artifact（14 天）备查。
6. `gh release create --draft` + 上传 5 个资产；随后通过 GitHub API 逐资产比对 size/sha256 digest；失败则停留在 **draft**（未公开）并让 workflow 失败。
7. 校验通过才 `gh release edit --draft=false` 发布；再确认本版本是仓库 latest，否则失败。
8. 已发布 release 不会被覆盖：同 tag 重跑若发现已发布会直接报错，要求升版本；未发布 draft 会被删除重建。

## 7. 安全 / 不能做的事

- 流水线不使用第三方发布 Action，只用 `GITHUB_TOKEN` + 官方 `checkout` / `upload-artifact`。
- 不实际接触 `D:\DQ4_PC_CN` 写操作：CI 只读 checkout/下载源，输出全部在 runner 的 `dist/`。
- 不要在 workflow 里放 PAT；默认 token 权限 `contents: write` 足够。
- 不要公开分发包含 `gpu_ds.dll` 与游戏运行时数据的仓库/Release（除非已获授权）。
- 发布前请确认仓库 Settings → Actions → Workflow permissions 允许 read/write（workflow 内已声明 `permissions: contents: write`）。

## 8. 排错

| 现象 | 处理 |
|---|---|
| `Runtime source ... missing dq4pc.exe` | 运行 `sync-runtime.ps1 -Apply`；或配置方案 B/C 的变量。 |
| `advanced release CMD count ... expected 32` | 发布 CMD 有增删；同步更新 `scripts/lib/ReleaseLayout.ps1` 的期望值与文档。 |
| `sha256 mismatch` / `size mismatch` | 源在打包过程中被改，或资产被替换；重新打包，别手工改 latest.json。 |
| `releases/latest` 不是本 tag | 发布顺序/最新版本不对；修复后重发更高版本（已发布 release 不会回退 latest 指针）。 |
| tag 已存在但不是当前 commit | 手动发布时检查 tag 指向；删除并重建 tag 后重跑。 |

更多版本规则见 [VERSIONING.md](VERSIONING.md)。
