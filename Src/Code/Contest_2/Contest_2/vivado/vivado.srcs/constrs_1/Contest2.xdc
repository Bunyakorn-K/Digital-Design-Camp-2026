#HDMI TMDS (data [2:0] = red, green, blue)
set_property PACKAGE_PIN N20 [get_ports {TMDS_data_p[2]}]
set_property PACKAGE_PIN T20 [get_ports {TMDS_data_p[1]}]
set_property PACKAGE_PIN V20 [get_ports {TMDS_data_p[0]}]
set_property PACKAGE_PIN N18 [get_ports TMDS_clk_p]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports hdmi_oen]
#-----------------------------------------------------------------------------------------------------#
#HDMI output enable, LED (active low)
set_property PACKAGE_PIN V16 [get_ports hdmi_oen]
set_property PACKAGE_PIN J16 [get_ports {LED[3]}]
set_property PACKAGE_PIN K16 [get_ports {LED[2]}]
set_property PACKAGE_PIN M15 [get_ports {LED[1]}]
set_property PACKAGE_PIN M14 [get_ports {LED[0]}]
set_property DRIVE 12 [get_ports {LED[3]}]
set_property DRIVE 12 [get_ports {LED[2]}]
set_property DRIVE 12 [get_ports {LED[1]}]
set_property DRIVE 12 [get_ports {LED[0]}]
#-----------------------------------------------------------------------------------------------------#
#UART RX, from the PC USB-UART adapter. Pull-up keeps the idle level when the adapter is not connected.
set_property PACKAGE_PIN F17 [get_ports RxSerData]
set_property IOSTANDARD LVCMOS33 [get_ports RxSerData]
set_property PULLUP true [get_ports RxSerData]

#SysClk 50 MHz
set_property PACKAGE_PIN U18 [get_ports SysClk]
set_property IOSTANDARD LVCMOS33 [get_ports SysClk]

create_clock -period 20.000 -name SysClk -waveform {0.000 10.000} [get_ports SysClk]

#-----------------------------------------------------------------------------------------------------#
# Clock domain crossing
#   UserClk (UserClkGen, frequency set in the IP) / Clk (PS FCLK0) / video clock (65 MHz, video_clock) / SysClk (50 MHz)
#   Nothing here depends on the UserClk frequency: the UserClkGen IP creates the UserClk constraint.
#   - Async FIFOs carry their own constraints from the FIFO Generator IP.
#   - 2-FF synchronizers are named *sync_reg; bit 0 is the first stage.
#     Each first stage takes a single-bit, glitch-free (registered) signal from another clock domain.
set_false_path -to [get_pins -hier -filter {NAME =~ */sync_reg_reg[0]/D}]

#-----------------------------------------------------------------------------------------------------#
# Debug hub on the fixed 50 MHz SysClk (BUFG output SysClkG), not on UserClk:
#   - UserClk frequency is changed in UserClkGen, and this value would have to follow it
#   - dbg_hub paths would otherwise be timed at UserClk and hide the real limit of the user logic
#   The VIO core itself still runs on UserClk.
set_property C_CLK_INPUT_FREQ_HZ 50000000 [get_debug_cores dbg_hub]
set_property C_ENABLE_CLK_DIVIDER false [get_debug_cores dbg_hub]
set_property C_USER_SCAN_CHAIN 1 [get_debug_cores dbg_hub]
connect_debug_port dbg_hub/clk [get_nets SysClkG]
