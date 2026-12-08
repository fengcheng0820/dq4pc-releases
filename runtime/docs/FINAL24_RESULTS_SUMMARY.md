# FINAL24 gate results (auto-collected)

## payload
- `bin\sc\dq4pc_final24.exe`  085D4B5F059720065AEDB0B9D9F54DCA75F15F9940ECAA30E8B9490720D22FF3  165828717 B
- `dll\bin\gpu_ds.dll`  EC62753439237D2B82E121D0AD7CE781E033B7726BA943D85816B6AB5D75F4B3  2267648 B
- `bin\final24\dq4pc.exe`  085D4B5F059720065AEDB0B9D9F54DCA75F15F9940ECAA30E8B9490720D22FF3  165828717 B
- `bin\final24\gpu_ds.dll`  EC62753439237D2B82E121D0AD7CE781E033B7726BA943D85816B6AB5D75F4B3  2267648 B
- `bin\final24\spu_ds.dll`  EF7DBC310F2982A64CC94C5E47694D5E24EA6E69BAED55B74A59B624329F1767  1217536 B

## merge audit
```

```
| file | hunks | + | - | ctx | offsets |
|---|---|---|---|---|---|
| `audio.cs` | 21 | 122 | 15 | 146 | 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 |
| `audio_wasapi.cs` | 1 | 1754 | 0 | 0 | 0 |
| `cdrom.cs` | 1 | 54 | 0 | 7 | 0 |
| `dll/src/abi/abi_v1.cpp` | 23 | 455 | 25 | 153 | 15,35,35,35,35,35,35,35,35,35,35,35,35,35,35,35,35,35,35,35,35,35,368 |
| `gpu.cs` | 1 | 3 | 0 | 6 | 0 |
| `gpu_ds.cs` | 6 | 66 | 3 | 38 | -27,-12,-12,-12,0,0 |
| `gpu_hw.cs` | 2 | 3 | 1 | 10 | 0,0 |
| `hangwatch.cs` | 1 | 137 | 0 | 0 | 0 |
| `program.cs` | 5 | 26 | 1 | 30 | 0,0,0,0,0 |
| `saveguard.cs` | 1 | 255 | 0 | 0 | 0 |
| `savestate.cs` | 3 | 8 | 0 | 26 | 0,0,0 |
| `settings.cs` | 30 | 476 | 124 | 209 | 0,0,0,0,0,0,0,0,0,0,0,0,0,151,151,151,151,151,151,151,151,151,151,151,151,151,151,151,151,151 |
| `wfpatch.cs` | 2 | 19 | 7 | 19 | 0,0 |
| `win.cs` | 27 | 504 | 42 | 209 | 0,0,0,0,0,0,0,0,0,0,0,0,25,25,25,25,26,26,26,27,55,57,57,57,57,57,57 |


## build
- C# exe: (log missing)
- DLL: Linking CXX shared library gpu_ds.dll

## CN acceptance tiers (FINAL24 package)
| tier | tag | exit | result |
|---|---|---|---|
| 1x | fin24_1x | 0 | RESULT: PASS  (5/5 scenes passed, total 30.7s) |
| 1x_soft | fin24_1x_soft | 0 | RESULT: PASS  (5/5 scenes passed, total 24.47s) |
| 4x | fin24_4x | 0 | RESULT: PASS  (5/5 scenes passed, total 32.75s) |
| 8x | fin24_8x | 0 | RESULT: PASS  (5/5 scenes passed, total 40.07s) |
| wide4x | fin24_wide4x | 0 | RESULT: PASS  (5/5 scenes passed, total 33.28s) |
| wide6x | fin24_wide6x | 0 | RESULT: PASS  (5/5 scenes passed, total 36.09s) |
| 1x | fin24_1x_b26off | 0 | RESULT: PASS  (5/5 scenes passed, total 30.4s) |

## pixel byte-compare vs FINAL23 reference shots
- 1x: png A=97 B=97 common=97 same=93 diff=4  known_churchsave=4 outside=0 ok=True
- 4x: png A=97 B=97 common=97 same=92 diff=5  known_churchsave=5 outside=0 ok=True
- 8x: png A=97 B=97 common=97 same=92 diff=5  known_churchsave=5 outside=0 ok=True
- 1x_b26off: png A=97 B=97 common=97 same=97 diff=0  known_churchsave=- outside=- ok=True
- 1x_soft: png A=97 B=97 common=97 same=97 diff=0  known_churchsave=- outside=- ok=True
- wide4x: non_battle_identical=True battle_differs_expected=True wide_frames=True dims=.                        256x240=1, 1024x960=12, 1704x960=12 ok=True
- wide6x: non_battle_identical=True battle_differs_expected=True wide_frames=True dims=.                        256x240=1, 1536x1440=12, 2556x1440=12 ok=True

## headless regression gates
- jp title: RESULT: PASS JP title F23/cand
- battlemsg: [bm] DONE fails=0 ()
- transition: [trans] DONE fails=0
- F5/F9 quickstate + dual card: [qs] DONE fails=0 ()
- nameflow: RESULT: PASS  (checks PASS=6 FAIL=0)

battle-victory glyph detail (P1 accepted reference, 325 frames per backend):
```
﻿battlemsg soft vs P1 q_replayonly: png A=325 B=325 common=325 same=325 diff=0 onlyA=0 onlyB=0
RESULT: PASS battlemsg soft vs P1 q_replayonly
[bm] soft: fulltree_equal=True key=frame_01500.png sha=7AFE9293B23F312F fix=7AFE9293B23F312F isFix=True isBug=False
battlemsg gl vs P1 gl_both: png A=325 B=325 common=325 same=325 diff=0 onlyA=0 onlyB=0
RESULT: PASS battlemsg gl vs P1 gl_both
[bm] gl: fulltree_equal=True key=frame_01500.png sha=82B3DB65837888ED fix=82B3DB65837888ED isFix=True isBug=False
battlemsg ds1x vs P1 ds1x_both: png A=325 B=325 common=325 same=325 diff=0 onlyA=0 onlyB=0
RESULT: PASS battlemsg ds1x vs P1 ds1x_both
[bm] ds1x: fulltree_equal=True key=frame_01500.png sha=B555181EADEE9A4C fix=B555181EADEE9A4C isFix=True isBug=False
battlemsg ds4x vs P1 ds4x_both: png A=325 B=325 common=325 same=325 diff=0 onlyA=0 onlyB=0
RESULT: PASS battlemsg ds4x vs P1 ds4x_both
[bm] ds4x: fulltree_equal=True key=frame_01550.png sha=D38FBD4B3C158C8A fix=D38FBD4B3C158C8A isFix=True isBug=False
[bm] DONE fails=0 ()
```
transition landmarks (60 guest frames = 1 s):
```
[
    {
        "tag":  "tr_cand_ds_slot0",
        "onset":  0,
        "T_battle":  98,
        "T_clear":  140,
        "T_battle_sec":  1.63,
        "T_clear_sec":  2.33
    },
    {
        "tag":  "tr_cand_gl_slot0",
        "onset":  0,
        "T_battle":  100,
        "T_clear":  140,
        "T_battle_sec":  1.67,
        "T_clear_sec":  2.33
    },
    {
        "tag":  "tr_cand_ds_enc",
        "onset":  72,
        "T_battle":  122,
        "T_clear":  134,
        "T_battle_sec":  2.03,
        "T_clear_sec":  2.23
    },
    {
        "tag":  "tr_cand_gl_enc",
        "onset":  72,
        "T_battle":  126,
        "T_clear":  202,
        "T_battle_sec":  2.1,
        "T_clear_sec":  3.37
    },
    {
        "tag":  "tr_cand_gl_slot0_cslegacy",
        "onset":  0,
        "T_battle":  240,
        "T_battle_sec":  4
    },
    {
        "tag":  "tr_cand_ds_enc_b26off",
        "onset":  72
    }
]
```
quickstate/dual-card:
```json
[
 {
  "renderer": "gl",
  "exit": 0,
  "pass": 0,
  "fail": 0,
  "fails_line": "[quickstate-test] FAILS=0",
  "cards_unchanged": true
 },
 {
  "renderer": "ds",
  "exit": -1073741819,
  "pass": 0,
  "fail": 0,
  "fails_line": "[quickstate-test] FAILS=0",
  "cards_unchanged": true
 }
]
```

## offline audio
```json
[
 {
  "tag": "wav",
  "final24_sha": "8021A862C905DBA34ECA93952CE5A4160D3C0F26627DB85C022F7AD84B288080",
  "p0p1_sha": "8021A862C905DBA34ECA93952CE5A4160D3C0F26627DB85C022F7AD84B288080",
  "legacy_sha": "43C95D2C30BF95DE94CF2594F5EBB69E040E81A56CF22CE80E39F0039152ED3D",
  "final23_sha": "43C95D2C30BF95DE94CF2594F5EBB69E040E81A56CF22CE80E39F0039152ED3D",
  "same_as_p0p1": true,
  "legacy_restores_final23": true,
  "end": "[end] frames=7797 cycles=4401251008 irqstat=0x0031 mask=0x004D sr=0x40000404 gpuW0=89454 gpuW1=72295 gpuRd=33"
 },
 {
  "tag": "audio_devices",
  "exit": 0,
  "waveout": true,
  "wasapi": true,
  "env_hint": true,
  "ok": true
 }
]
```

## window F2 / performance / zero-copy probe
- 1x: F2=256x240 want=256x240 fps=59.9 avg=16.7 p95=17.68 drops=5 size_ok=True
- 4x: F2=1024x960 want=1024x960 fps=60 avg=16.7 p95=17.64 drops=3 size_ok=True
- 8x: F2=2048x1920 want=2048x1920 fps=59.8 avg=16.78 p95=17.63 drops=5 size_ok=True
- wide4x: F2=1704x960 want=1704x960 fps=60 avg=16.73 p95=18.05 drops=4 size_ok=True
- wide6x: F2=2556x1440 want=2556x1440 fps=60.1 avg=16.79 p95=18.19 drops=12 size_ok=True
- zero-copy present probe: `[gpu-ds] present-probe: frames=578 mismatched_frames=0 pixels=945515520 mismatch_px=0` fps=55.4 drops=47 ok=True

## window adaptive / audio backends / 60 s soak
- adaptive: down=2 up=2 window_held_1704x960=4 fps=59.9 p95=17.54 drops=0 ok=True
- audio_shared: backend=backend: wasapi-shared device="扬声器 (Senary Audio)" fmt=48000Hz/2ch/32bit/float buffer=40.0ms/1920f resample=44.1k->48000 sinc32 sw=0 reap=0 idle=0ms(maxRun=0ms) stall=0ms underrun=6 tap=False reopens=0 switches=0 losses=0 switches=0 losses=0 reopens=0 idle=0ms lastStatUnderrun=0@t=20.3s fps=60 drops=2 ok=True
- audio_waveout: backend=backend: waveout device="WAVE_MAPPER (system default), 扬声器 (Senary Audio)" reopens=0 switches=0 losses=0 switches=0 losses=0 reopens=0 idle=0ms lastStatUnderrun=0@t=20s fps=60 drops=4 ok=True
- audio_excl: backend=backend: wasapi-exclusive device="扬声器 (Senary Audio)" fmt=44100Hz/2ch/16bit/pcm buffer=46.4ms/2048f resample=off (native rate) sw=0 reap=0 idle=16ms(maxRun=16ms) stall=106740ms underrun=0 tap=False reopens=0 switches=0 losses=0 switches=0 losses=0 reopens=0 idle=16ms lastStatUnderrun=0@t=20.4s fps=60.1 drops=0 ok=True
- audio_switch: backend=backend: wasapi-shared device="扬声器 (Senary Audio)" fmt=48000Hz/2ch/32bit/float buffer=40.0ms/1920f resample=44.1k->48000 sinc32 sw=1 reap=1 idle=0ms(maxRun=0ms) stall=0ms underrun=0 tap=False reopens=1 switches=1 losses=0 lastSwitch=sim switch switches=1 losses=0 reopens=1 idle=0ms lastStatUnderrun=0@t=23.2s fps=60.2 drops=3 ok=True
- audio_loss: backend=backend: wasapi-shared device="扬声器 (Senary Audio)" fmt=48000Hz/2ch/32bit/float buffer=40.0ms/1920f resample=44.1k->48000 sinc32 sw=1 reap=1 idle=0ms(maxRun=0ms) stall=0ms underrun=0 tap=False reopens=1 switches=0 losses=1 lastSwitch=sim loss switches=0 losses=1 reopens=1 idle=0ms lastStatUnderrun=0@t=21.2s fps=60.2 drops=0 ok=True
- audio_soak60: backend=backend: wasapi-shared device="扬声器 (Senary Audio)" fmt=48000Hz/2ch/32bit/float buffer=40.0ms/1920f resample=44.1k->48000 sinc32 sw=0 reap=0 idle=0ms(maxRun=0ms) stall=0ms underrun=0 tap=False reopens=0 switches=0 losses=0 switches=0 losses=0 reopens=0 idle=0ms lastStatUnderrun=0@t=60.3s fps=59.9 drops=0 ok=True

## F5 guard / corrupt-save fallback
- f5_battle_trans: exit=0 saved=16 refused=84 reasons=[cd_cooldown=16,cd_busy=12,transition_quiet=56] stats=`[f5guard] f5guard checks=50 allow=8 refuse=42 (cd_busy=6 disp_off=0 cd_cool=8 disp_cool=0 map_cool=0 transition_quiet=28) cdCooldown=90 dispCooldown=8 mapCooldown=24 multiWindow=900 multiEpisodes=2 multiQuiet=450` ok=True
- f5_map_trans: exit=0 saved=26 refused=48 reasons=[cd_busy=20,display_off=6,cd_cooldown=22] stats=`[f5guard] f5guard checks=37 allow=13 refuse=24 (cd_busy=10 disp_off=3 cd_cool=11 disp_cool=0 map_cool=0 transition_quiet=0) cdCooldown=90 dispCooldown=8 mapCooldown=24 multiWindow=900 multiEpisodes=2 multiQuiet=450` ok=True
- f9_corrupt_fallback: exit=0 corrupt_log=1 fallback_log=1 loaded_backup=2 ok=True

## launchers present
root: _dq4env.cmd, play_cn.cmd, play_cn_43control.cmd, play_cn_8x.cmd, play_cn_ds.cmd, play_cn_fmv.cmd, play_cn_framework.cmd, play_cn_lowend.cmd, play_cn_quality.cmd, play_cn_soft.cmd, play_cn_wide4x.cmd, play_cn_wide6x.cmd, play_cn_widebattle_1x.cmd, play_cn_widebattle_4x.cmd
advanced: play_cn_8x_async.cmd, play_cn_8x_cpu.cmd, play_cn_fmv8x.cmd, play_cn_fmv_hires2.cmd, play_cn_fmv_hires4.cmd, play_cn_legacy_spu.cmd, play_cn_pgxp.cmd, play_cn_postfx_sharpen.cmd, play_cn_quality_ab_box.cmd, play_cn_quality_ur_off.cmd, play_cn_texpost.cmd, play_cn_textures.cmd, play_cn_wide1x.cmd, play_cn_wide4x_zc.cmd, play_cn_wide6x_zc.cmd

## FAIL lines in gate logs
- batch_fin24_1x_b26off.log: [FAIL] exit0: exit=-1
- batch_fin24_1x_b26off.log: [FAIL] end_frames: actual= expected=8762
- batch_fin24_1x_b26off.log: [FAIL] cnfont_active: [dev] cnfont active=0 (serviceOn=True glyphs=21791)
- batch_fin24_1x_b26off.log: [FAIL] menu            2.27 s  cnfont(active=0 lookupCn=0 decodeCn=0) cntext(hits=0 misses=0)
- batch_fin24_1x_b26off.log: RESULT: FAIL  (4/5 scenes passed, total 28.54s)
- driver_audio_headless.log: [audio] AUDIO_HEADLESS DONE fails=1 (synth_wav)
- driver_f5guard.log: [f5] DONE fails=1 (f5_map_trans)
- driver_headless.log: [FAIL] slot0 DS 1.6-2.1 s (T_battle 96-126 f):  frames / 0.00 s
- driver_headless.log: [FAIL] slot0 GL 1.6-2.1 s (T_battle 96-126 f):  frames / 0.00 s
- driver_headless.log: [FAIL] fresh encounter DS 1.6-2.1 s:  frames / 0.00 s
- driver_headless.log: [FAIL] fresh encounter GL 1.6-2.1 s:  frames / 0.00 s
- driver_headless.log: [FAIL] C# DQ4_GPU_LEGACY=1 reverts GL slot0 to slow (~240 f): legacy T_battle= f (0.00 s) vs fixed  f
- driver_headless.log: [trans] DONE fails=5
- driver_pixel.log: RESULT: FAIL 1x
- driver_pixel.log: RESULT: FAIL 4x
- driver_pixel.log: RESULT: FAIL 8x
- driver_pixel.log: RESULT: FAIL wide wide4x/churchsave
- driver_pixel.log: RESULT: FAIL wide wide4x/battle
- driver_pixel.log: RESULT: FAIL wide wide6x/churchsave
- driver_pixel.log: RESULT: FAIL wide wide6x/battle
- driver_win_adaptive_audio.log: [win] ADAPTIVE_AUDIO DONE fails=6 (audio_shared,audio_waveout,audio_excl,audio_switch,audio_loss,audio_soak60)
- driver_win_f2perf.log: [win] F2PERF DONE fails=2 (f2_wide4x,f2_wide6x)
- fixed_f5guard.log: [f5] DONE fails=1 (f9_corrupt_fallback)
- fixed_pixel.log: [pixel] DONE fails=3 (pixel_1x,pixel_4x,pixel_8x)
- gate_trans.log: [FAIL] slot0 DS 1.6-2.1 s (T_battle 96-126 f):  frames / 0.00 s
- gate_trans.log: [FAIL] slot0 GL 1.6-2.1 s (T_battle 96-126 f):  frames / 0.00 s
- gate_trans.log: [FAIL] fresh encounter DS 1.6-2.1 s:  frames / 0.00 s
- gate_trans.log: [FAIL] fresh encounter GL 1.6-2.1 s:  frames / 0.00 s
- gate_trans.log: [FAIL] C# DQ4_GPU_LEGACY=1 reverts GL slot0 to slow (~240 f): legacy T_battle= f (0.00 s) vs fixed  f
- gate_trans.log: [trans] DONE fails=5
- pixel_1x.log: RESULT: FAIL 1x
- pixel_4x.log: RESULT: FAIL 4x
- pixel_8x.log: RESULT: FAIL 8x
- pixel_wide4x_battle.log: RESULT: FAIL wide4x/battle
- pixel_wide4x_churchesave.log: RESULT: FAIL wide4x/churchsave
- pixel_wide4x_churchsave.log: RESULT: FAIL wide4x/churchsave
- pixel_wide6x_battle.log: RESULT: FAIL wide6x/battle
- pixel_wide6x_churchesave.log: RESULT: FAIL wide6x/churchsave
- pixel_wide6x_churchsave.log: RESULT: FAIL wide6x/churchsave

