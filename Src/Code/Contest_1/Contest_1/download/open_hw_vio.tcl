# 1. Launch Hardware Manager and connect Hardware Server
open_hw_manager
connect_hw_server -url localhost:3121
open_hw_target

# 2. Search for and select the Zynq-7000 FPGA chip (xc7z010 or xc7z*) as the target.
set hw_device [lindex [get_hw_devices xc7z010*] 0]
current_hw_device $hw_device
refresh_hw_device -update_hw_probes false $hw_device

# 3. Specify the paths for the .bit and .ltx files.
set_property PROGRAM.FILE {contest1.bit} $hw_device
set_property PROBES.FILE {Contest1.ltx} $hw_device
set_property FULL_PROBES.FILE {Contest1.ltx} $hw_device

# 4. Program the FPGA chip.
puts "Programming FPGA with contest_1.bit and Contest1.ltx ..."
program_hw_devices $hw_device

# 5. Refresh the hardware so that Vivado detects the VIO Core.
refresh_hw_device $hw_device

# ==========================================================
# 6. New addition: Open VIO Dashboard.
# ==========================================================
puts "Setting up VIO Dashboard and adding Probes..."

# Locate the first VIO Core found in the hardware.
set vio_core [lindex [get_hw_vios -of_objects $hw_device] 0]

# Create/open a VIO Dashboard window named hw_vio_1
# (Use 'catch' to prevent errors in case the Vivado GUI has already automatically created the hw_vio_1 window)
catch {create_hw_dashboard -type vio -name hw_vio_1 $vio_core}

# Find all probes in the VIO Core .
set vio_probes [get_hw_probes * -of_objects $vio_core]

puts "FPGA Programming Completed! DipSwitch probe is ready on dashboard."