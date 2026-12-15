restart

if {[file exists "../wave.wcfg"]} {
	catch {close_wave_config -force}
    open_wave_config ../wave.wcfg
} else {
	puts "WARNING: ../wave.wcfg not found (current dir: [pwd])"
}

log_wave -r /

run all