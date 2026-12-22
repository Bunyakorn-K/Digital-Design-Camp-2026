#====================================================#
#   Single-Window Vivado Simulation Script (run.tcl) #
#====================================================#

close_sim -quiet
close_project -quiet

create_project -force sim_temp -part xc7z010clg400-1

# 1. Source VHDL
read_vhdl -library xil_defaultlib ../../source/RxSerial.vhd
read_vhdl -library xil_defaultlib ../../source/TxSerial.vhd
read_vhdl -library xil_defaultlib ../../source/UARTFIFO.vhd

# 2. IP Cores
read_ip ../../vivado/vivado.srcs/sources_1/ip/PLL50/PLL50.xci
read_ip ../../vivado/vivado.srcs/sources_1/ip/fifo4kx8/fifo4kx8.xci
generate_target simulation [get_ips]

# 3. Testbench (VHDL-2008 สำหรับใช้ to_hstring)
read_vhdl -library xil_defaultlib ../../testbench/TbUARTFIFO.vhd
set_property file_type {VHDL 2008} [get_files TbUARTFIFO.vhd]

set_property top TbUARTFIFO [get_filesets sim_1]
set_property top_lib xil_defaultlib [get_filesets sim_1]

update_compile_order -fileset sim_1 -quiet

launch_simulation

source ../sim.tcl
