@echo off
setlocal
set "HLS_ONLY="
rem Synthesizes the CUDA-HLS converter's matmul and conv2d on Windows, like run_baseline_win.bat.
rem   converter_synth\scripts\run_converter_win.bat              all runs (matmul, conv2d x1/x2/x4/x8)
rem   converter_synth\scripts\run_converter_win.bat matmul_x1    just one run (quick check)
rem vitis-run must be on PATH: run the settings64.bat in your Vitis install folder first.

where vitis-run >nul 2>nul
if errorlevel 1 (
  echo vitis-run not found. Run settings64.bat from your Vitis 2025.2 install folder first,
  echo e.g. C:\AMDDesignTools\2025.2\Vitis\settings64.bat
  pause
  exit /b 1
)

cd /d "%~dp0..\.."
if not "%~1"=="" set "HLS_ONLY=%*"
call vitis-run --mode hls --tcl converter_synth\scripts\run_converter_win.tcl
echo.
echo Finished. Results are in %CD%\results\
pause
