# nameflow-keys 回退说明（ROLLBACK）

本目录所有改动都可回退；未触碰 live 文件/用户存档/镜像/其它 agent 目录。

## A. 整包回退（最快，部署层）

```powershell
# 把候选 exe 换回 FINAL-UI 基线 exe（709EF3AE…）；data / fontdb / cntext / save 不变
Copy-Item "D:\dq4-kit\dq4-port\pcport\build\tmp\nameflow-keys\bin\pkg\dq4pc_baseline_finalui.exe" `
          "D:\dq4-kit\dq4-port\pcport\build\tmp\nameflow-keys\bin\pkg\dq4pc.exe" -Force
```

基线 exe：sha256 `709EF3AE427E5E140EA9CCD40B85061DAD9937817EF4ADFCA7803CECF3367686`，165,914,733 B
（= `build\tmp\final-ui-merge\bin\final-ui\dq4pc.exe`，副本见本目录 `bin\pkg\dq4pc_baseline_finalui.exe`）。
若已部署到 D 包，则把该基线 exe 覆盖回部署包 `dq4pc.exe`，data 无需改动。

## B. 源码回退（合并到 lead 树后）

候选相对 FINAL-UI 树只改 1 个文件：`src\nameinput.cs`。

```powershell
# 1) 用基线文件覆盖回去（改动前 sha256 = 8954BF7A568D4AF42191A18D758CA53ACB7D4BD627B47106625226530C183919）
Copy-Item "D:\dq4-kit\dq4-port\pcport\build\tmp\nameflow-keys\baseline\nameinput.cs" `
          "<lead 树>\src\nameinput.cs" -Force
# 2) 用 lead 的构建脚本重建 exe
```

- 正向/反向 patch：`deliver\nameinput_vs_finalui.patch`（LF，51 hunk，a/nameinput.cs→b/nameinput.cs）。
  已在 LF 归一化基座上用 `build\tmp\final-ui-merge\tools\apply_patch.py` 回放 **51/51 hunk OK**，
  产物与 `deliver\nameinput.cs` 内容逐字符一致（仅换行差异，见 FINAL-UI 既有约定）。
  反向应用用 `patch -R` / `git apply -R` 或直接覆盖 baseline 文件（推荐后者）。
- 另有 `deliver\nameinput_vs_finalui_crlf.patch`（保留 CRLF，供 git/patch 直接打在 CRLF 树上；本机无 git，未实测）。

## C. 若与 nameflow-title 合并后要单独回退本线

1. 只把 `NameInputNative.RequestReturnToTitle()` 的方法体恢复为 nameflow-keys 的 seam 版本
   （见 `deliver\nameinput.cs` 中同名方法），保留 title 线的 `nametitlereturn.cs` / win/program 一行；
2. 或用 B 的 baseline 覆盖（会同时移除 title 线对 nameinput.cs 的方法体改动，title 线文件仍在）。

## D. 测试数据安全

- 所有门禁均使用本目录 `work\...\cards\`、`states\card_name8.mcr` 的私有副本；未传递用户记忆卡。
- 未改 live `pcport\src`、`pcport\build\dq4pc.exe`、`D:\DQ4_PC_CN`、CD 镜像、用户存档。
