@echo off
setlocal
rem ===========================================================================
rem FINAL24 -- 4:3 control / rollback launcher (no --gpu-ds-wide).
rem   Default FINAL24 behaviour without wide: DS 4:3 native scanout, menus and
rem   battle 4:3, identical to FINAL23 4:3 rendering.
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
echo Starting DQ4 PC port FINAL24 [CN, 4:3 control]
if "%DQ4_DRYRUN%"=="1" goto :dryrun
"%EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --memcard2 "%CARD2%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-ds --gpu-ds-dll "%DLL%" --gpu-ds-res 1 --gpu-ds-scanout 1 --gpu-ds-filter nearest --gpu-ds-sprite-filter nearest --gpu-ds-dither psx --scale-filter nearest --window
if errorlevel 1 echo [CN-43CONTROL] exit code %errorlevel%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:dryrun
echo [dry-run] "%EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --memcard2 "%CARD2%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-ds --gpu-ds-dll "%DLL%" --gpu-ds-res 1 --gpu-ds-scanout 1 --gpu-ds-filter nearest --gpu-ds-sprite-filter nearest --gpu-ds-dither psx --scale-filter nearest --window
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:err_exe
echo [CN-43CONTROL] dq4pc.exe not found (package root).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_dll
echo [CN-43CONTROL] gpu_ds.dll not found (package root).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_sidecar
echo [CN-43CONTROL] CN sidecar / font database not found (data\cntext, data\fontdb).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_bios
echo [CN-43CONTROL] BIOS not found: %BIOS%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_image
echo [CN-43CONTROL] disc image not found: %IMAGE%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1