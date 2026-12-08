
#**************************************************************
# Create Clock
#**************************************************************

create_clock -period 20.000 -name Clk50 -waveform {0.000 10.000} -add [get_ports Clk50]

#**************************************************************
# Portmap

set_property PACKAGE_PIN U18 [get_ports Clk50]
set_property PACKAGE_PIN N15 [get_ports RstB]
#pin3
set_property PACKAGE_PIN F17 [get_ports RxSerData]
set_property PACKAGE_PIN J16 [get_ports {LED[0]}]
set_property PACKAGE_PIN K16 [get_ports {LED[1]}]
set_property PACKAGE_PIN M15 [get_ports {LED[2]}]
set_property PACKAGE_PIN M14 [get_ports {LED[3]}]
set_property PACKAGE_PIN P14 [get_ports {LED[4]}]
set_property PACKAGE_PIN R14 [get_ports {LED[5]}]
set_property PACKAGE_PIN W18 [get_ports {LED[6]}]
set_property PACKAGE_PIN W19 [get_ports {LED[7]}]

#**************************************************************

set_property IOSTANDARD LVCMOS33 [get_ports Clk50]
set_property IOSTANDARD LVCMOS33 [get_ports RstB]
set_property IOSTANDARD LVCMOS33 [get_ports RxSerData]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[5]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[7]}]

#**************************************************************


