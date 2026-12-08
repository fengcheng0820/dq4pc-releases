@echo off
setlocal
rem ===========================================================================
rem F8 = runtime CN<->JP language toggle (FINAL23; no restart). Ctrl+F8 = displayfx cycle.
rem audio output: FINAL23 audiofix = independent waveout output thread + 3x2048 device
rem prefill (no audio stall when the host frame is busy); DQ4_AUDIO_OUTPUT=legacy reverts.
rem DQ4 PC port FINAL23 -- default launcher: GL renderer, 1x native output (256x240 / 320x240).
rem
rem This is the zero opt-in, byte-identical default path. Everything else is opt-in.
rem SPU default = NATIVE (spu_ds.dll next to dq4pc.exe). FINAL23 ships native as the
rem tested default: spunative-align fixed the native GTE/IRQ break and the output
rem resampler click. Legacy stays available: --spu-compat / DQ4_SPU_COMPAT=1 /
rem advanced\play_cn_legacy_spu.cmd.
rem Requires: dq4pc.exe, data\fontdb, data\cntext,
rem           game\BIOS+image (or DQ4_* env). See README.txt.
rem ===========================================================================
cd /d "%~dp0.."
call "%~dp0..\_dq4env.cmd" %*
if defined DQ4_ABORT exit /b 0

set "EXE=%~dp0..\dq4pc.exe"
if not exist "%EXE%" goto :err_exe
if not exist "%CNTEXT%" goto :err_sidecar
if not exist "%FONTDB%" goto :err_sidecar
if not exist "%BIOS%" goto :err_bios
if not exist "%IMAGE%" goto :err_image

echo Starting DQ4 PC port FINAL23 [CN, GL 1x default]
if "%DQ4_DRYRUN%"=="1" goto :dryrun
"%EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --memcard2 "%CARD2%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-hw --window
if errorlevel 1 echo [CN-GL-1X] exit code %errorlevel%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:dryrun
echo [dry-run] "%EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --memcard2 "%CARD2%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-hw --window
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:err_exe
echo [CN-GL-1X] dq4pc.exe not found (package root).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_sidecar
echo [CN-GL-1X] CN sidecar / font database not found (data\cntext, data\fontdb).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_bios
echo [CN-GL-1X] BIOS not found: %BIOS%
echo Put Scph1001.bin in game\ or set DQ4_BIOS.
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_image
echo [CN-GL-1X] disc image not found: %IMAGE%
echo Put DQ4_JP.img in game\ or set DQ4_IMAGE.
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
