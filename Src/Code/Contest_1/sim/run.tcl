#====================================================#
#   Single-Window Vivado Simulation Script (run.tcl) #
#====================================================#

close_sim -quiet
close_project -quiet

create_project -force sim_temp -part xc7z010clg400-1

# 1. Source VHDL
read_vhdl -library xil_defaultlib ../../source/UserWrDdr.vhd
read_vhdl -library xil_defaultlib ../../source/UserRdDdr.vhd

# 2. Testbench (VHDL-2008 สำหรับใช้ to_hstring)
read_vhdl -library xil_defaultlib ../../testbench/TbUserDdr.vhd
set_property file_type {VHDL 2008} [get_files TbUserDdr.vhd]

set_property top TbUserDdr [get_filesets sim_1]
set_property top_lib xil_defaultlib [get_filesets sim_1]

update_compile_order -fileset sim_1 -quiet

launch_simulation

source ../sim.tcl
