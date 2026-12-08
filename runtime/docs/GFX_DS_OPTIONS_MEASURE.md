### A. default-parity / reference

| comparison | frames | mean\|d\|/255 | diffpx % | big(>24) % | worst frame (mean) |
|---|---|---|---|---|---|
| our DLL default vs live DLL (town) | 5 | 0.0000 | 0.00 | 0.00 | final.png (0.0000) |
| DS vs SW (town) | 5 | 0.7737 | 36.34 | 1.37 | frame_00090.png (1.0084) |
| DS vs GL (town) | 5 | 0.7545 | 36.21 | 1.27 | frame_00090.png (0.9845) |
| DS vs SW (prologue) | 5 | 0.5573 | 35.03 | 0.38 | frame_00090.png (0.6986) |
| DS vs GL (prologue) | 5 | 0.5432 | 34.94 | 0.24 | frame_00090.png (0.6810) |
| DS vs SW (menu) | 20 | 0.7887 | 43.89 | 1.16 | frame_00390.png (0.9741) |
| DS vs GL (menu) | 20 | 0.7644 | 43.74 | 1.02 | frame_00390.png (0.9469) |
| DS vs SW (battle) | 5 | 4.0423 | 52.74 | 14.31 | frame_00000.png (17.5927) |
| DS vs GL (battle) | 5 | 4.0343 | 52.67 | 14.25 | frame_00000.png (17.5932) |

### B. town variants vs default

| comparison | frames | mean\|d\|/255 | diffpx % | big(>24) % | worst frame (mean) |
|---|---|---|---|---|---|
| res2 | 5 | 2.7237 | 45.09 | 17.94 | frame_00090.png (3.4094) |
| res4 | 5 | 2.6732 | 52.16 | 16.88 | frame_00090.png (3.3465) |
| filter linear/linear | 5 | 2.0741 | 47.42 | 12.50 | frame_00090.png (2.5996) |
| filter linear/nearest | 5 | 1.3629 | 33.65 | 7.94 | final.png (1.7076) |
| dither psx (unscaled) | 5 | 0.5362 | 37.64 | 0.00 | final.png (0.6708) |
| dither scaled | 5 | 0.5362 | 37.64 | 0.00 | final.png (0.6708) |
| scaled-interlace off | 5 | 0.0000 | 0.00 | 0.00 | final.png (0.0000) |

### C. prologue variants vs default

| comparison | frames | mean\|d\|/255 | diffpx % | big(>24) % | worst frame (mean) |
|---|---|---|---|---|---|
| res2 | 5 | 1.1347 | 30.08 | 5.75 | frame_00090.png (1.4203) |
| res4 | 5 | 1.1327 | 33.33 | 5.34 | frame_00090.png (1.4180) |
| filter linear/linear | 5 | 1.3144 | 27.90 | 4.33 | final.png (2.0292) |
| filter linear/nearest | 5 | 0.3722 | 15.47 | 1.00 | frame_00060.png (0.4659) |
| dither psx | 5 | 0.5502 | 36.06 | 0.00 | frame_00090.png (0.6896) |

### D. menu variants vs default

| comparison | frames | mean\|d\|/255 | diffpx % | big(>24) % | worst frame (mean) |
|---|---|---|---|---|---|
| res2 | 20 | 2.6869 | 49.67 | 17.51 | frame_00090.png (3.0552) |
| res4 | 20 | 2.6443 | 56.98 | 16.26 | frame_00090.png (3.0028) |
| filter linear/linear | 20 | 2.5150 | 52.35 | 12.93 | frame_00420.png (2.8427) |
| filter linear/nearest | 20 | 1.3973 | 37.10 | 7.88 | frame_00030.png (1.5979) |
| dither psx | 20 | 0.6444 | 45.46 | 0.00 | frame_00180.png (0.7136) |

### E. battle variants vs default

| comparison | frames | mean\|d\|/255 | diffpx % | big(>24) % | worst frame (mean) |
|---|---|---|---|---|---|
| res2 | 5 | 1.3199 | 40.21 | 6.94 | final.png (1.6529) |
| res4 | 5 | 1.2963 | 40.89 | 6.59 | final.png (1.6234) |
| filter linear/linear | 5 | 1.3330 | 36.42 | 5.29 | frame_00060.png (1.8376) |
| filter linear/nearest | 5 | 0.6699 | 31.24 | 2.11 | final.png (0.8401) |
| dither psx | 5 | 0.3847 | 27.11 | 0.00 | final.png (0.4822) |

### F. CN white-text metrics (final frame of each run)

| scene | variant | white px | gradient | note |
|---|---|---|---|---|
| prologue | default | 1349 | 33.396 | |
| prologue | res2 | 1333 | 33.615 | |
| prologue | res4 | 1329 | 34.078 | |
| prologue | linear/linear | 2134 | 17.412 | |
| prologue | linear/nearest | 1349 | 33.798 | |
| prologue | dither psx | 1349 | 24.769 | |
| battle | default | 1518 | 24.860 | |
| battle | res2 | 1517 | 24.361 | |
| battle | res4 | 1489 | 24.844 | |
| battle | linear/linear | 1080 | 21.163 | |
| battle | linear/nearest | 1504 | 24.519 | |
| battle | dither psx | 1516 | 24.926 | |
| menu | default | 5904 | 18.673 | |
| menu | res2 | 5372 | 18.614 | |
| menu | res4 | 5381 | 20.047 | |
| menu | linear/linear | 5767 | 17.102 | |
| menu | linear/nearest | 5666 | 18.869 | |
| menu | dither psx | 5706 | 18.501 | |

### G. performance (town, 600 frames, DQ4_DS_PROFILE=1; 2 runs averaged)

| variant | vblank ms/frame | readback ms/frame | gp0 ms/frame | tick ms/frame | end frames |
|---|---|---|---|---|---|
| perf_base | 2.430 | 0.167 | 0.534 | 0.289 | |
| perf_dith | 2.410 | 0.148 | 0.481 | 0.275 | |
| perf_linpoly | 2.327 | 0.138 | 0.569 | 0.263 | |
| perf_res2 | 2.498 | 0.154 | 0.479 | 0.271 | |
| perf_res4 | 2.757 | 0.155 | 0.481 | 0.275 | |

### H. --gpu-ds-wide output

| run | output size | note |
|---|---|---|
| wide_town | 426x240 | |
| wide_menu | 426x240 | |
| wide_prologue | 426x240 | |
| wide_off_town | 256x240 | |

