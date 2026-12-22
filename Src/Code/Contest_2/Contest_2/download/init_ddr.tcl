# Connect to the board via JTAG.
connect
catch {jtag frequency 10000000}

# Select the first Cortex-A9 target to perform a reset and initiate the PS initialization.
targets -set -filter {name =~ "*Cortex-A9*#0"}

# Reset all PS system settings
rst -system
after 1000
stop
after 500

# Run the PS init script exported by Vivado (MIO, PLL, clocks, DDR controller)
puts "Executing ps7_init to enable DDR Memory Controller..."
source ps7_init.tcl
ps7_init
after 500
ps7_post_config
after 500

puts "DDR Controller is now ACTIVE and ready for PL AXI access."
disconnect
exit