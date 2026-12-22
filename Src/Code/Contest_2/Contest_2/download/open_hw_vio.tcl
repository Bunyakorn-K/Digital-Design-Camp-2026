# Program the FPGA with Contest2.bit / Contest2.ltx and set up the VIO that acts as DipSwitch.
# run_test.bat runs this from the download folder: vivado -mode gui -source open_hw_vio.tcl

# 1. Open Hardware Manager and connect to the local hardware server
open_hw_manager
connect_hw_server -url localhost:3121
open_hw_target

# 2. Select the Zynq-7010 (xc7z010) device on the JTAG chain
set hw_device [lindex [get_hw_devices xc7z010*] 0]
if { $hw_device eq "" } {
	error "No xc7z010 device found on the JTAG chain"
}
current_hw_device $hw_device
refresh_hw_device -update_hw_probes false $hw_device

# 3. Bitstream and probes files (in this folder)
set_property PROGRAM.FILE {Contest2.bit} $hw_device
set_property PROBES.FILE {Contest2.ltx} $hw_device
set_property FULL_PROBES.FILE {Contest2.ltx} $hw_device

# 4. Program the FPGA, then refresh so that Vivado finds the VIO core
puts "Programming FPGA with Contest2.bit and Contest2.ltx ..."
program_hw_devices $hw_device
refresh_hw_device $hw_device

# 5. VIO: DipSwitch is probe_out0[1:0] of u_vio_0
# dipsw <0-3>: set DipSwitch from the Tcl Console (0 = "00" ... 3 = "11").
# The probe is looked up on every call, because Vivado makes new hw objects
# when it closes and reopens the hw_target (e.g. after "HW Target shutdown").
proc dipsw { value } {
	if { ![string is integer -strict $value] || $value < 0 || $value > 3 } {
		error "dipsw: value must be 0, 1, 2 or 3"
	}
	set vio_core [lindex [get_hw_vios -of_objects [current_hw_device]] 0]
	if { $vio_core eq "" } {
		error "No VIO core found: check that the FPGA is programmed and Contest2.ltx matches Contest2.bit"
	}
	set probe [get_hw_probes DipSwitch -of_objects $vio_core]
	set_property OUTPUT_VALUE_RADIX UNSIGNED $probe
	set_property OUTPUT_VALUE $value $probe
	commit_hw_vio $probe
	puts "DipSwitch = $value"
}
dipsw 0

puts "FPGA programmed. Set DipSwitch with 'dipsw 0' to 'dipsw 3' in the Tcl Console,"
puts "or add the DipSwitch probe to the VIO dashboard (hw_vio_1, '+' button)."
