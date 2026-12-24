# Vivado project-mode synthesis runs from the run directory.
set root [file normalize [file join [file dirname [info script]] .. ..]]
set source [file join $root tb vectors doom_game.mem]
set destination [file join [pwd] doom_game.mem]
if {![file readable $source]} {
    error "Game program is missing or unreadable: $source"
}
if {[file normalize $source] ne [file normalize $destination]} {
    file copy -force $source $destination
}
puts "Game program prepared: $destination"

