@echo off
setlocal
set "HLS_ONLY="
rem Synthesizes the converter designs on Windows. From a Command Prompt with Vitis settings64.bat run:
rem   scripts\run_converter_win.bat              all runs (matmul and conv2d at x1/x2/x4/x8)
rem   scripts\run_converter_win.bat matmul_x1    just one run (quick check)

where vitis-run >nul 2>nul
if errorlevel 1 (
  echo vitis-run not found. Run C:\Xilinx\2025.2\Vitis\settings64.bat first.
  pause
  exit /b 1
)

cd /d "%~dp0.."
if not "%~1"=="" set "HLS_ONLY=%*"
call vitis-run --mode hls --tcl scripts\run_converter_win.tcl
echo.
echo Finished. Results are in %CD%\results\
pause
