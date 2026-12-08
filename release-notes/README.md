# release-notes

每个发布版本放一个 `<version>.md`（UTF-8），例如 `1.2.3.md`。

- tag 推送时，workflow 优先读取 `release-notes/<version>.md` 作为 Release 正文。
- 如果没有该文件，会退化为 annotated tag 正文；`workflow_dispatch` 也可用 `notes` 输入覆盖。
- 内容会同时写入 `latest.json.notes`。
- 已发布版本的 notes 不建议事后修改；要修正请发新版本。

模板：

```markdown
## DQ4 PC vX.Y.Z

### 变更
- ...

### 修复
- ...

### 已知问题
- ...

### 升级说明
- 覆盖运行时 zip 即可；不会覆盖 `save\`、`launcher.ini`、`game\`。
```
