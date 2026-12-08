@echo off
setlocal
rem ===========================================================================
rem F8 = runtime CN<->JP language toggle (FINAL23; no restart). Ctrl+F8 = displayfx cycle.
rem audio output: FINAL23 audiofix = independent waveout output thread + 3x2048 device
rem prefill (no audio stall when the host frame is busy); DQ4_AUDIO_OUTPUT=legacy reverts.
rem DQ4 PC port FINAL23 -- ADVANCED A/B control: true 4x with nearest VRAM readback
rem but the high-resolution readback feature DISABLED (FINAL23-style 1x backdrop,
rem pixel-sharp instead of box-blurred).
rem
rem Default play_cn_quality.cmd has BOTH fixes on (nearest + true hi-res readback).
rem This profile lets you see how much of the menu-background improvement comes
rem from the nearest filter alone (nearest only, no high-res framebuffer restore).
rem ===========================================================================
rem advanced launcher: run from the package root so save\ / screenshots\ stay there
cd /d "%~dp0.."
set "DQ4_ROOT=%CD%"
call "%CD%\_dq4env.cmd" %*
if defined DQ4_ABORT exit /b 0

set "EXE=%CD%\dq4pc.exe"
set "DLL=%CD%\gpu_ds.dll"
if not exist "%EXE%" goto :err_exe
if not exist "%DLL%" goto :err_dll
if not exist "%CNTEXT%" goto :err_sidecar
if not exist "%FONTDB%" goto :err_sidecar
if not exist "%BIOS%" goto :err_bios
if not exist "%IMAGE%" goto :err_image

set "DQ4_DS_VRAM_READ=nearest"
set "DQ4_DS_UPSCALED_READBACK=0"
echo Starting DQ4 PC port FINAL23 [CN, 4x AB control: nearest readback, hi-res readback off]
if "%DQ4_DRYRUN%"=="1" goto :dryrun
"%EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --memcard2 "%CARD2%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-ds --gpu-ds-dll "%DLL%" --gpu-ds-res 4 --gpu-ds-scanout 4 --gpu-ds-filter nearest --gpu-ds-sprite-filter nearest --gpu-ds-dither psx --scale-filter nearest --window
if errorlevel 1 echo [CN-QUALITY4X-AB] exit code %errorlevel%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:dryrun
echo [dry-run] set "DQ4_DS_VRAM_READ=nearest"
echo [dry-run] set "DQ4_DS_UPSCALED_READBACK=0"
echo [dry-run] "%EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --memcard2 "%CARD2%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-ds --gpu-ds-dll "%DLL%" --gpu-ds-res 4 --gpu-ds-scanout 4 --gpu-ds-filter nearest --gpu-ds-sprite-filter nearest --gpu-ds-dither psx --scale-filter nearest --window
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:err_exe
echo [CN-QUALITY4X-AB] dq4pc.exe not found (package root).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_dll
echo [CN-QUALITY4X-AB] gpu_ds.dll not found (package root).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_sidecar
echo [CN-QUALITY4X-AB] CN sidecar / font database not found (data\cntext, data\fontdb).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_bios
echo [CN-QUALITY4X-AB] BIOS not found: %BIOS%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_image
echo [CN-QUALITY4X-AB] disc image not found: %IMAGE%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
