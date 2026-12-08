@echo off
setlocal
rem ===========================================================================
rem F8 = runtime CN<->JP language toggle (FINAL23; no restart). Ctrl+F8 = displayfx cycle.
rem audio output: FINAL23 audiofix = independent waveout output thread + 3x2048 device
rem prefill (no audio stall when the host frame is busy); DQ4_AUDIO_OUTPUT=legacy reverts.
rem DQ4 PC port FINAL23 -- ADVANCED: 8x scanout for 24-bit FMV (2560x1920); 480i is capped to 4x by the frame bound.
rem
rem Heavy: ~19.7 MB read-back per 24-bit frame plus CPU upscale; opt-in only.
rem SPU default = NATIVE (spu_ds.dll next to dq4pc.exe). FINAL23 ships native as the
rem tested default: spunative-align fixed the native GTE/IRQ break and the output
rem resampler click. Legacy stays available: --spu-compat / DQ4_SPU_COMPAT=1 /
rem advanced\play_cn_legacy_spu.cmd.
rem
rem ADVANCED launcher: lives in the optional advanced\ folder. Copy it next to
rem dq4pc.exe (package root) if you prefer running it from there.
rem Requires: dq4pc.exe, gpu_ds.dll (same folder), data\fontdb, data\cntext,
rem           game\BIOS+image (or DQ4_* env). See README.txt.
rem ===========================================================================
rem advanced launcher: run from the package root so save\ / screenshots\ stay there
cd /d "%~dp0.."
set "DQ4_ROOT=%CD%"
call "%CD%\_dq4env.cmd" %*
if defined DQ4_ABORT exit /b 0

set "EXE=%CD%\dq4pc.exe"
if not exist "%EXE%" goto :err_exe
set "DLL=%CD%\gpu_ds.dll"
if not exist "%DLL%" goto :err_dll
if not exist "%CNTEXT%" goto :err_sidecar
if not exist "%FONTDB%" goto :err_sidecar
if not exist "%BIOS%" goto :err_bios
if not exist "%IMAGE%" goto :err_image

set "DQ4_DS_VRAM_READ=nearest"
echo Starting DQ4 PC port FINAL23 [CN, advanced: FMV/480i 8x]
if "%DQ4_DRYRUN%"=="1" goto :dryrun
"%EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --memcard2 "%CARD2%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-ds --gpu-ds-dll "%DLL%" --gpu-ds-res 8 --gpu-ds-scanout 8 --gpu-ds-filter nearest --gpu-ds-sprite-filter nearest --gpu-ds-dither psx --scale-filter nearest --window
if errorlevel 1 echo [CN-FMV8X] exit code %errorlevel%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:dryrun
echo [dry-run] "%EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --memcard2 "%CARD2%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-ds --gpu-ds-dll "%DLL%" --gpu-ds-res 8 --gpu-ds-scanout 8 --gpu-ds-filter nearest --gpu-ds-sprite-filter nearest --gpu-ds-dither psx --scale-filter nearest --window
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:err_exe
echo [CN-FMV8X] dq4pc.exe not found (package root).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_dll
echo [CN-FMV8X] gpu_ds.dll not found (package root).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_sidecar
echo [CN-FMV8X] CN sidecar / font database not found (data\cntext, data\fontdb).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_bios
echo [CN-FMV8X] BIOS not found: %BIOS%
echo Put Scph1001.bin in game\ or set DQ4_BIOS.
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_image
echo [CN-FMV8X] disc image not found: %IMAGE%
echo Put DQ4_JP.img in game\ or set DQ4_IMAGE.
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
