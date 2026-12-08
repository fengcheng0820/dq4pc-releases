# church-font2-all STATUS（交付摘要）

- 日期：2026-12-08；唯一写入范围 `build\tmp\church-font2-all\`；**未部署 D**，结束时 live D exe 仍 `819DC04E…`。
- 候选 exe：`bin\final\dq4pc.exe` sha256 `C1E7D7302D1E7746C78F1A159B59AE3A776340464D90F0CCF8926F2A9C341B38`
  （166,131,814 B，SC/R2R；相对基座仅 `f2menu12.cs` 1 文件改动）。
- 改动：S10 教会服务菜单门控由「原点 (168,40)+map 0xEB」改为「原点 (168,40)+窗宽 80+sprite 矩形」
  （地图无关）；新增单项回退 `DQ4_F2MENU12_CHURCH=0`。
- 验证：换地图号 6 变体（含 0x77/0xF1/0x1C4/0x6C/0x1234）候选全部 font2、base 仅 0xEB；
  本地 3 个教堂 state 均命中 44 字；1x/4x 排版左对齐/行距不变、右余 14px；
  非教会窗口与「只关 S10」对照 0 像素差；JP 28 帧 0 差；CN 5/5 PASS（26.82 s）。
- 限制：本地无第 2 章后存档，“不同章节教堂”用地图号改写矩阵+窗口结构一致证明；详见 REPORT.md §11。
- 复跑：`tools\build_cand.ps1` / `run_mapvar.ps1` / `run_matrix.ps1` / `audit_windows.ps1` / `run_cn_accept.ps1`。
