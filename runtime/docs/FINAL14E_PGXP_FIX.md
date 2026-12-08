# FINAL14e：PGXP 片头伪影修复

## 根因

1. 片头云层/字幕是 CPU 构造的屏幕空间 16×16 tile 四边形，并非 GTE 输出；
   旧 PGXP 桥把 11-bit 屏幕位置缓存当常开 fallback，将它们误关联到同位置的 3D GTE 顶点，
   产生矛盾的 w 和 0–1.2px 位移 → 相邻 tile 1px 白线/折线、tile 内纹理块接缝、拉伸纹理列。
2. 默认投影精度与 DuckStation 不一致：旧实现使用未移位 MAC 点积（DuckStation 的 opt-in 高精度路径），
   默认应为整数 IR1/IR2/SZ3 + 浮点 H/max(H/2,SZ3)。

## 修复

- `src/gte.cs` / `src/pgxp.cs` 6 hunk：
  - 顶点 position cache 默认关闭（`DQ4_PGXP_VERTCACHE=1` 可回开）；
  - 默认投影改为 DuckStation 整数路径（`DQ4_PGXP_HIGHPROJ=1` 回旧高精度）。
- `pgxp=off` 路径零改动；`pgxp=on` 片头恢复正常，游戏内透视修正保留。

## 验证

- 用户同帧 F2 伪影像素亮度恢复正常；天空区长 1px 深色线段旧行为 0–6 条/帧 → 候选全 0；
- `pgxp=off` 候选 vs FINAL14c **238/238 帧逐字节相同**；
- CN 5/5：soft/GL/DS × pgxp off/on 全 PASS；
- 窗口 32 张 F2、F5/F9、60fps、quickstate FAILS=0。

## 默认

- D 包 `save\dq4pc.ini` 恢复 `pgxp=on`；需要关闭可在设置里改。