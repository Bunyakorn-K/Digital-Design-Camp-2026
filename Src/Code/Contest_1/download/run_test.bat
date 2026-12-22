@echo off
echo ========================================================
echo   Step 1: Initializing PS and DDR Memory...
echo ========================================================
call xsct init_ddr.tcl

echo ========================================================
echo   Step 2: Launching Vivado Hardware Manager ^& VIO...
echo ========================================================
REM Launch Vivado in GUI mode and immediately run the `open_hw_vio.tcl` script.
start "" vivado -mode gui -source open_hw_vio.tcl

echo ========================================================
echo   Vivado GUI is starting... Please wait for VIO Dashboard.
echo ========================================================