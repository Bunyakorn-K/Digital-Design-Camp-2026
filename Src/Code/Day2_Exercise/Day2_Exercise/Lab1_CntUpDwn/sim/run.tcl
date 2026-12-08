#====================================================#
#   Single-Window Vivado Simulation Script (run.tcl) #
#====================================================#

close_sim -quiet
close_project -quiet

create_project -force sim_temp 

read_vhdl -library xil_defaultlib ../../source/CntUpDwn.vhd
read_vhdl -library xil_defaultlib ../../testbench/TbCntUpDwn.vhd

set_property top TbCntUpDwn [get_filesets sim_1]
set_property top_lib xil_defaultlib [get_filesets sim_1]

update_compile_order -fileset sim_1 -quiet

launch_simulation

source ../sim.tcl
