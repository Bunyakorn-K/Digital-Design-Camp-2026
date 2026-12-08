
#**************************************************************
# Create Clock
#**************************************************************

create_clock -period 20.000 -name Clk50 -waveform {0.000 10.000} -add [get_ports Clk50]

#**************************************************************
# Portmap

set_property PACKAGE_PIN U18 [get_ports Clk50]
set_property PACKAGE_PIN N15 [get_ports RstB]
set_property PACKAGE_PIN N16 [get_ports Button]
#pin3
set_property PACKAGE_PIN F17 [get_ports RxSerData]  
#pin5
set_property PACKAGE_PIN F20 [get_ports TxSerData]  

#**************************************************************

set_property IOSTANDARD LVCMOS33 [get_ports Clk50]
set_property IOSTANDARD LVCMOS33 [get_ports RstB]
set_property IOSTANDARD LVCMOS33 [get_ports Button]
set_property IOSTANDARD LVCMOS33 [get_ports RxSerData]
set_property IOSTANDARD LVCMOS33 [get_ports TxSerData]



