# PGXP 默认关闭（片头伪影修复）

## 结论

用户实测：片头的 1px 白色折线、龙身/翅膀方块接缝在关闭 PGXP 后消失。
同相位 DuckStation 参考图也没有这些伪影。

PGXP 的精确顶点/线段处理与本作片头 3D 龙不兼容，属 PGXP 在该场景的伪影；
不是 MDEC、不是窗口呈现、不是 nextcpu。

## 处理

- D 包 `save\dq4pc.ini` 默认改为 `pgxp=off`。
- 设置里的 PGXP 保留为实验项；开 PGXP 时片头仍可能出现伪影。
- `test_opening_pgxp_off.cmd` 可单独验证。
- 后续如需在游戏内使用 PGXP，建议只在中后期场景开，片头/过场保持关闭。