@echo off
 cd /d "%~dp0.."
 set "DQ4_M4_PAINT_FAST=0"
 call "%~dp0..\play_cn_quality.cmd" > "%~dp0..\save\diag_4x_nopaintfast.log" 2>&1
