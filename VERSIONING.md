# 版本与发布规则（VERSIONING）

## 1. 版本号

- 仅支持 SemVer 三段式 `x.y.z`（无 pre-release / build metadata）；`tag = v<version>`。
- `latest.json.version` 永远不带 `v`。
- 已发布版本**不可复用**：同一个 tag 的 Release 一旦发布，流水线拒绝覆盖（要求升版本）。
- 建议：
  - `z`：修复 / 文本或数据小改；
  - `y`：启动器/游戏功能批次；
  - `x`：不兼容的运行时布局或数据契约变化（需要客户端迁移）。

## 2. 触发方式

| 方式 | 版本来源 | Notes 来源（优先级从高到低） |
|---|---|---|
| `push` tag `v*.*.*` | tag 名 | 1) 无手动输入；2) `release-notes/<version>.md`；3) annotated tag 正文；4) 自动兜底 |
| `workflow_dispatch` | 输入 `version`（可带/不带 v） | 1) 输入 `notes`；2) `release-notes/<version>.md`；3) annotated tag 正文；4) 自动兜底 |

- tag 运行时如果给了 `version` 输入且与 tag 不一致，直接失败。
- 手动发布时如果目标 tag 已存在但不在当前 commit，直接失败，避免发错提交。
- 如果同名 Release 已存在：
  - draft（未发布）→ 删除并重建；
  - published（已发布）→ 失败，要求升版本。

## 3. Release notes 文件约定

- 路径：`release-notes/<version>.md`，UTF-8。
- 建议内容：版本摘要、变更点、已知问题、需要用户注意的升级/回滚说明。
- 仓库里没有该文件时：tag 模式退化用 annotated tag 正文；手动模式用 `notes` 输入。
- 多行 Markdown 直接写文件即可；workflow 会作为 Release 正文，并写入 `latest.json.notes`。

示例：

```markdown
## DQ4 PC v1.2.3

- 修复：...
- 变更：...
- 已知问题：...
```

## 4. 校验门禁（流水线内，任一失败即失败）

1. tag/version 一致性；notes 非空。
2. 白名单载荷完整性（`dq4pc.exe`、`gpu_ds.dll`、`spu_ds.dll`、CodePages、`uitranslate.bin`、`_dq4env.cmd`、`data/`、`docs/`、advanced 发布 CMD）。
3. 禁止项检查（`game/`、`save/`、`launcher.ini`、`textures/`、`screenshots/`、`logs/` 等）。
4. zip 内每个条目按源文件 sha256 全量复核；`latest.json` 的 sha256/size 与真实资产一致。
5. 上传后通过 GitHub API 核对每个 Release asset 的 size 与 sha256 digest（缺 digest 时下载复核）。
6. 发布后确认 `releases/latest` 指向本 tag（保证 `latest.json` 的 latest 下载 URL 语义正确）。

## 5. 升级操作清单

1. 更新 `runtime/` 源（`sync-runtime.ps1 -Apply -Force` 或配置源 Release）。
2. 本地自检（推荐）：
   ```powershell
   .\scripts\package.ps1 -Source .\runtime -OutDir dist -Version 1.2.4 -Repository <owner>/<repo> -NotesFile .\release-notes\1.2.4.md
   ```
3. 提交 runtime 与 notes。
4. `git tag -a v1.2.4 -m "..."`，`git push origin v1.2.4`。
5. 看 Actions 日志/摘要：draft 校验通过后自动发布。
