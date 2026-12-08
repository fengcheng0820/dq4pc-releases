@echo off
rem ===========================================================================
rem F8 = runtime CN<->JP language toggle (FINAL23; no restart). Ctrl+F8 = displayfx cycle.
rem audio output: FINAL23 audiofix = independent waveout output thread + 3x2048 device
rem prefill (no audio stall when the host frame is busy); DQ4_AUDIO_OUTPUT=legacy reverts.
rem DQ4 PC port FINAL23 -- shared environment for play_cn*.cmd  (ASCII only)
rem
rem Package layout (recommended, same as D:\DQ4_PC_CN):
rem   <root>\dq4pc.exe, _dq4env.cmd, play_cn*.cmd
rem   <root>\gpu_ds.dll            DS GPU core (required by DS/quality/8x/wide/FMV)
rem   <root>\spu_ds.dll            native SPU (optional; present -> native default)
rem   <root>\game\Scph1001.bin, <root>\game\DQ4_JP.img
rem   <root>\data\fontdb\fontdb_font2.bin
rem   <root>\data\cntext\cntext_inject.bin   (CN text sidecar v160)
rem   <root>\save\  (auto-created on first run; holds mcr / states / ini)
rem
rem Dev layout is also auto-detected (build\fontdb + build\cntext under pcport).
rem
rem Overrides (set before calling a launcher):
rem   DQ4_ROOT   package/pcport root        DQ4_BIOS / DQ4_IMAGE   absolute paths
rem   DQ4_CARD   1st memory card path       DQ4_CARD2  2nd memory card path
rem   DQ4_FW_EXE Framework fallback exe
rem   DQ4_SPU_DLL  path to spu_ds.dll       DQ4_SPU_COMPAT=1  force legacy C# SPU
rem   DQ4_ALLOW_MULTI=1  skip the single-instance guard
rem
rem Flags:
rem   -nopause   do not pause before the launcher exits
rem   -dry-run   print the command line instead of starting the game
rem ===========================================================================
set "DQ4_NOPAUSE=0"
set "DQ4_DRYRUN=0"
if /i "%~1"=="-nopause" set "DQ4_NOPAUSE=1"
if /i "%~1"=="-dry-run" set "DQ4_DRYRUN=1"
if /i "%~2"=="-nopause" set "DQ4_NOPAUSE=1"
if /i "%~2"=="-dry-run" set "DQ4_DRYRUN=1"

rem ---- single-instance guard: focus the running DQ4 window instead of stacking a 2nd one
set "DQ4_ABORT="
if defined DQ4_ALLOW_MULTI goto :noguard
if "%DQ4_DRYRUN%"=="1" goto :noguard
powershell -NoProfile -ExecutionPolicy Bypass -Command "$p=Get-Process -Name dq4pc,dq4pc_framework -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1; if($p){ (New-Object -ComObject WScript.Shell).AppActivate($p.Id); exit 1 } else { exit 0 }" >nul 2>nul
if errorlevel 1 set "DQ4_ABORT=1"
if not defined DQ4_ABORT goto :noguard
echo DQ4 is already running - switched to the existing window.
echo Set DQ4_ALLOW_MULTI=1 before launching if you really want two instances.
:noguard

rem ---- root resolution: package layout first, then known dev layouts
rem (the launchers cd to their own folder before calling this file, so %CD% is
rem  the package root when the .cmd files sit at the package root)
if defined DQ4_ROOT goto :rootdone
set "DQ4_ROOT=%CD%"
if exist "%DQ4_ROOT%\game\DQ4_JP.img" goto :rootdone
if exist "%DQ4_ROOT%\data\fontdb\fontdb_font2.bin" goto :rootdone
set "DQ4_ROOT=%~dp0..\..\..\..\.."
if exist "%DQ4_ROOT%\build\fontdb\fontdb_font2.bin" goto :rootdone
set "DQ4_ROOT=%~dp0..\..\.."
if exist "%DQ4_ROOT%\build\fontdb\fontdb_font2.bin" goto :rootdone
set "DQ4_ROOT=%CD%"
:rootdone

rem ---- BIOS / disc image: package game\ first, then dev emulator copy
if not defined DQ4_BIOS if exist "%DQ4_ROOT%\game\Scph1001.bin" set "DQ4_BIOS=%DQ4_ROOT%\game\Scph1001.bin"
if not defined DQ4_BIOS set "DQ4_BIOS=D:\dq4-kit\dq4-port\emulator\pSX_1_13\bios\Scph1001.bin"
if not defined DQ4_IMAGE if exist "%DQ4_ROOT%\game\DQ4_JP.img" set "DQ4_IMAGE=%DQ4_ROOT%\game\DQ4_JP.img"
if not defined DQ4_IMAGE set "DQ4_IMAGE=D:\dq4-kit\dq4-port\emulator\pSX_1_13\cdimages\Dragon Quest IV Michibikareshi Monotachi.img"
set "BIOS=%DQ4_BIOS%"
set "IMAGE=%DQ4_IMAGE%"

rem ---- memory cards: 1st slot mcr + 2nd slot mcr (dual-card slot is always plugged;
rem      the game formats a blank card when the file does not exist yet)
if not defined DQ4_CARD set "DQ4_CARD=%DQ4_ROOT%\save\dq4_cn.mcr"
if not defined DQ4_CARD2 set "DQ4_CARD2=%DQ4_ROOT%\save\dq4_cn2.mcr"
set "CARD=%DQ4_CARD%"
set "CARD2=%DQ4_CARD2%"

rem ---- CN sidecar + font database: package data\ first, then dev build\
if exist "%DQ4_ROOT%\data\fontdb\fontdb_font2.bin" goto :pkgpaths
set "FONTDB=%DQ4_ROOT%\build\fontdb\fontdb_font2.bin"
set "CNTEXT=%DQ4_ROOT%\build\cntext\cntext_inject.bin"
goto :envdone
:pkgpaths
set "FONTDB=%DQ4_ROOT%\data\fontdb\fontdb_font2.bin"
set "CNTEXT=%DQ4_ROOT%\data\cntext\cntext_inject.bin"
:envdone

rem ---- FINAL23 preflight hints (non-fatal; launchers still error on missing files)
rem      CodePages is the .NET GBK/SJIS encoding sidecar used by the CN name input.
rem      v160 sidecar size = 1,485,766 B; a different size is very likely an old v14x file.
if not exist "%~dp0System.Text.Encoding.CodePages.dll" echo [warn] System.Text.Encoding.CodePages.dll missing next to dq4pc.exe - CN name input may fail.
if exist "%CNTEXT%" for %%A in ("%CNTEXT%") do if not "%%~zA"=="1485766" echo [warn] CN text sidecar size %%~zA B != v160 (1485766 B): is data\cntext\cntext_inject.bin the FINAL23 v160 file?

rem ---- optional native SPU DLL (same folder as exe; adapter auto-detects it).
rem      Present  -> native SPU default (DuckStation spu.cpp behavior)
rem      Missing  -> automatic legacy C# SPU fallback
rem      --spu-compat / DQ4_SPU_COMPAT=1 forces legacy even when the DLL exists.
set "SPU_DLL=%~dp0spu_ds.dll"
if not exist "%SPU_DLL%" if defined DQ4_ROOT if exist "%DQ4_ROOT%\spu_ds.dll" set "SPU_DLL=%DQ4_ROOT%\spu_ds.dll"
if not exist "%SPU_DLL%" set "DQ4_SPU_MODE=legacy"
if not exist "%SPU_DLL%" goto :spudone
set "DQ4_SPU_MODE=native"
if defined DQ4_SPU_COMPAT set "DQ4_SPU_MODE=legacy"
:spudone

rem ---- optional Framework fallback exe (legacy FINAL13a build; no dual-card/4x support)
set "DQ4_FW_EXE="
if exist "%~dp0dq4pc_framework.exe" set "DQ4_FW_EXE=%~dp0dq4pc_framework.exe"
if defined DQ4_FW_EXE goto :envdone2
if defined DQ4_ROOT if exist "%DQ4_ROOT%\dq4pc_framework.exe" set "DQ4_FW_EXE=%DQ4_ROOT%\dq4pc_framework.exe"
:envdone2
