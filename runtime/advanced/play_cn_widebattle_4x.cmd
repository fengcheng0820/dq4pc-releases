@echo off
setlocal
rem ===========================================================================
rem FINAL24 -- CN battle / world-map TRUE 16:9 (P2) at true 4x (1704x960).
rem   Same behaviour as play_cn_widebattle_1x.cmd, 4x GPU-DS native scanout.
rem   P4 wide 4x defaults to GPU zero-copy present (DQ4_ZEROCOPY=0 -> CPU).
rem ===========================================================================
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
echo Starting DQ4 PC port FINAL24 [CN, battle true 16:9, 4x 1704x960]
if "%DQ4_DRYRUN%"=="1" goto :dryrun
"%EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --memcard2 "%CARD2%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-ds --gpu-ds-dll "%DLL%" --gpu-ds-wide expand --gpu-ds-res 4 --gpu-ds-scanout 4 --gpu-ds-filter nearest --gpu-ds-sprite-filter nearest --gpu-ds-dither truecolor --scale-filter nearest --window
if errorlevel 1 echo [CN-WIDEBATTLE4X] exit code %errorlevel%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:dryrun
echo [dry-run] "%EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --memcard2 "%CARD2%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-ds --gpu-ds-dll "%DLL%" --gpu-ds-wide expand --gpu-ds-res 4 --gpu-ds-scanout 4 --gpu-ds-filter nearest --gpu-ds-sprite-filter nearest --gpu-ds-dither truecolor --scale-filter nearest --window
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:err_exe
echo [CN-WIDEBATTLE4X] dq4pc.exe not found (package root).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_dll
echo [CN-WIDEBATTLE4X] gpu_ds.dll not found (package root).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_sidecar
echo [CN-WIDEBATTLE4X] CN sidecar / font database not found (data\cntext, data\fontdb).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_bios
echo [CN-WIDEBATTLE4X] BIOS not found: %BIOS%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_image
echo [CN-WIDEBATTLE4X] disc image not found: %IMAGE%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1