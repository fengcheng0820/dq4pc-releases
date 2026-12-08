# FINAL13a 热修：取名界面中文点阵

## 现象

.NET8 self-contained 单文件版进入取名界面时，所有中文标签/候选/按钮显示为橙色点阵方块；
数字/ASCII 正常。Framework 回退版正常。

## 根因

- 取名覆盖层 `NameGlyphs.BuildCjk` 用 `Encoding.GetEncoding(936)` 把汉字转 GBK 码，再查 `fontdb`。
- .NET8 single-file 打包运行时没有把 `System.Text.Encoding.CodePages` 注册进来，`Encoding.GetEncoding(936)`
  抛异常后被 catch，`gbk=null`；所有 CJK 字符走不到 fontdb，于是画缺失字形点阵。
- `uitranslate.cs` 的 Shift-JIS 解码同理。

## 修复

- 发布版 exe 旁边带 `System.Text.Encoding.CodePages.dll`；
- `Net8Compat.Init()` 启动时先注册 `CodePagesEncodingProvider`，若 single-file 内解析失败，
  从 exe 同目录 `Assembly.LoadFrom` 侧车并反射注册；
- Framework 回退版不受影响。

## 验证

- `--name-input-shot`：PASS=90/0；`01_empty.png` 与 Framework 版**同尺寸/同内容**（之前 33314→34470）。
- 游戏内 `entry2.bin` + `--nameint-autotest`：覆盖层正常显示中文，候选/确认/写入通过；
  截图 `overlay_open_4x.png` / `overlay_filled_4x.png`。
- D 包 exe：164,870,232 B，sha256 `E6EFD193…`；侧车 `System.Text.Encoding.CodePages.dll` 861,992 B。