# 版本说明

- **脚手架版本**：repo-v1（2026-12-08），包含 `.github/workflows/release.yml`、`scripts/package.ps1`、`scripts/verify-release.ps1`、`scripts/resolve-release.ps1`、`scripts/sync-runtime.ps1`。
- **产品版本规则**：SemVer `x.y.z`，tag 为 `v<x.y.z>`；详见 [VERSIONING.md](VERSIONING.md)。
- **每版发布说明**：放 `release-notes/<version>.md`；tag 推送时自动作为 Release 正文与 `latest.json.notes`。格式模板见 [release-notes/README.md](release-notes/README.md)。
- **latest 通道**：仅一个稳定通道；`latest.json` 永远从 `releases/latest/download/latest.json` 获取。`latest.json.version` 不带 `v`。
- **首次发布建议**：先从一个明确的版本（例如 `v1.2.3`）开始；`release-notes/1.2.3.md` 提交后再打 annotated tag，这样 Release 正文不依赖本地未提交内容。
- **不可变**：已发布版本的 tag/Release 不被流水线覆盖；需要修正就发新版本，`latest` 指针随新发布前移。
