# SPDX-License-Identifier: GPL-3.0-only
if {[llength $argv] != 1} {
    puts stderr {Usage: tclsh preflight.tcl /path/to/de1plus}
    exit 2
}
set root [file dirname [info script]]
source [file join $root dependency-manifest.tcl]
::aiden::distribution::check_files $root [lindex $argv 0]
puts {Aiden runtime files present. Test the native APIs in de1app.}
