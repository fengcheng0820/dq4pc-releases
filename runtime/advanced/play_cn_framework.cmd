@echo off
setlocal
rem ===========================================================================
rem F8 = runtime CN<->JP language toggle (FINAL23; no restart). Ctrl+F8 = displayfx cycle.
rem audio output: FINAL23 audiofix = independent waveout output thread + 3x2048 device
rem prefill (no audio stall when the host frame is busy); DQ4_AUDIO_OUTPUT=legacy reverts.
rem DQ4 PC port FINAL23 -- OPTIONAL legacy .NET Framework fallback (dq4pc_framework.exe, FINAL13a era).
rem
rem No dual-card / 4x / FINAL15+ UI / native SPU in this fallback.
rem This launcher deliberately does not pass --memcard2 (old exe rejects unknown args).
rem Requires: dq4pc_framework.exe, data\fontdb, data\cntext,
rem           game\BIOS+image (or DQ4_* env). See README.txt.
rem ===========================================================================
cd /d "%~dp0.."
set "DQ4_ROOT=%CD%"
call "%CD%\_dq4env.cmd" %*
if defined DQ4_ABORT exit /b 0

if not defined DQ4_FW_EXE goto :err_fw
if not exist "%DQ4_FW_EXE%" goto :err_fw
if not exist "%CNTEXT%" goto :err_sidecar
if not exist "%FONTDB%" goto :err_sidecar
if not exist "%BIOS%" goto :err_bios
if not exist "%IMAGE%" goto :err_image

echo Starting DQ4 PC port FINAL23 [CN, legacy Framework 1x]
if "%DQ4_DRYRUN%"=="1" goto :dryrun
"%DQ4_FW_EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-hw --window
if errorlevel 1 echo [CN-FW] exit code %errorlevel%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:dryrun
echo [dry-run] "%DQ4_FW_EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-hw --window
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:err_fw
echo [CN-FW] dq4pc_framework.exe not found (set DQ4_FW_EXE or put it next to this launcher).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_sidecar
echo [CN-FW] CN sidecar / font database not found (data\cntext, data\fontdb).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_bios
echo [CN-FW] BIOS not found: %BIOS%
echo Put Scph1001.bin in game\ or set DQ4_BIOS.
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_image
echo [CN-FW] disc image not found: %IMAGE%
echo Put DQ4_JP.img in game\ or set DQ4_IMAGE.
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
