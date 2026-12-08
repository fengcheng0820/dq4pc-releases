@echo off
setlocal
rem ===========================================================================
rem FINAL24 -- LOW-END / ADAPTIVE launcher (P4).
rem
rem Starts at true 4x; the P4 adaptive governor watches the real window frame
rem rhythm (EMA + 120-frame window + cooldown) and lowers the OUTPUT multiplier
rem automatically when the machine cannot hold ~54+ fps:
rem
rem     4x -> 2x -> 1x        (window size is never changed)
rem
rem When the machine recovers it steps back up 1x -> 2x -> 4x after a long
rem stable window (>=8s cooldown; a tier that drops again right after an
rem upgrade is locked out of auto-recovery for 60s). Only the present/readback
rem resolution changes; the internal 3D resolution stays at the create-time
rem value and the presenter integer-fits the smaller frame into the same
rem window.  Turn it off with:  set DQ4_ADAPTIVE=0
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
set "DQ4_ADAPTIVE=1"
echo Starting DQ4 PC port FINAL24 [CN, adaptive 4x/2x/1x low-end]
if "%DQ4_DRYRUN%"=="1" goto :dryrun
"%EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --memcard2 "%CARD2%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-ds --gpu-ds-dll "%DLL%" --gpu-ds-res 4 --gpu-ds-scanout 4 --gpu-ds-filter nearest --gpu-ds-sprite-filter nearest --gpu-ds-dither psx --scale-filter nearest --window
if errorlevel 1 echo [CN-LOWEND] exit code %errorlevel%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:dryrun
echo [dry-run] "%EXE%" --bios "%BIOS%" --image "%IMAGE%" --memcard "%CARD%" --memcard2 "%CARD2%" --cn --fontdb "%FONTDB%" --cntext "%CNTEXT%" --gpu-ds --gpu-ds-dll "%DLL%" --gpu-ds-res 4 --gpu-ds-scanout 4 --gpu-ds-filter nearest --gpu-ds-sprite-filter nearest --gpu-ds-dither psx --scale-filter nearest --window
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 0

:err_exe
echo [CN-LOWEND] dq4pc.exe not found (package root).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_dll
echo [CN-LOWEND] gpu_ds.dll not found (package root).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_sidecar
echo [CN-LOWEND] CN sidecar / font database not found (data\cntext, data\fontdb).
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_bios
echo [CN-LOWEND] BIOS not found: %BIOS%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1
:err_image
echo [CN-LOWEND] disc image not found: %IMAGE%
if "%DQ4_NOPAUSE%"=="0" pause
exit /b 1