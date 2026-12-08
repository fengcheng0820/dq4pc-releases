# FINAL merged candidate -- gate evidence

| gate | result | detail |
|---|---|---|
| CN 5/5 1x | PASS | RESULT: PASS  (5/5 scenes passed, total 45.94s) |
| CN 5/5 1x_soft | PASS | RESULT: PASS  (5/5 scenes passed, total 32.06s) |
| CN 5/5 4x | PASS | RESULT: PASS  (5/5 scenes passed, total 34.92s) |
| CN 5/5 8x | PASS | RESULT: PASS  (5/5 scenes passed, total 42.12s) |
| CN pixel cn5_vs_font2partial_v3.log | PASS | TOTAL diff frames: 0 |
| JP title (5 shots byte-equal) | PASS | PASS JP title F24/cand |
| menu townC strength window (321/321 == v2, f227 ok) | PASS |  |
| font1atlas v2 / font2 pool | PASS | slots=98 evict=0 (font2 reserved band); v2 reference slots=168 |
| font2 5 windows (12px) | PASS | outside-window frames=0; merged==font2partial v3 shots diff=0 |
| font2 layout S1 main command menu | PASS | | S1 main command menu | frame_00100.png | 3/3 | 0.0 | 14px | 16,16 | |
| font2 layout S2 battle command | PASS | | S2 battle command | frame_00020.png | 4/4 | 0.0 | 14px | 16,16,16 | |
| font2 layout S3 tactics submenu | PASS | | S3 tactics submenu | frame_00260.png | 5/5 | 0.0 | 30px | 16,16,16,16 | |
| font2 layout S4 adventure book/title | PASS | | S4 adventure book/title | frame_00060.png | 3/3 | 0.0 | 22px | 16,16 | |
| font2 layout S10 church service | PASS | | S10 church service | frame_00290.png | 6/6 | 0.0 | 15px | 16,16,16,16,16 | |
| nameflow 20/20 | PASS | RESULT: PASS  (checks PASS=20 FAIL=0) |
| name8 hero4 + mode8 CN | PASS | RESULT: PASS  (PASS=25 FAIL=0) |
| ESC CN/AB | PASS | RESULT: PASS  (checks PASS=9 FAIL=0) |
| --name-input-shot | PASS | PASS=122 FAIL=0 |
| --panel-selftest | PASS | PASS=140 FAIL=0 |
| F5/F9 + dual card | PASS | gl exit=0 FAILS=0 cards_unchanged=True; ds exit=-1073741819 FAILS=0 cards_unchanged=True |
| window 60fps + F2 sizes | PASS | 1x 256x240 fps=60 drops=0; 4x 1024x960 fps=60 drops=1; 8x 2048x1920 fps=60 drops=1; wide4x 1704x960 fps=60 drops=1; wide6x 2556x1440 fps=60.3 drops=5 |

