# SPDX-License-Identifier: GPL-3.0-only
# Check only the files Aiden uses. Never load code from a sibling skin.
namespace eval ::aiden::distribution {}
proc ::aiden::distribution::check_files {root app} {
    foreach path [list [file join $app skins default standard_includes.tcl] \
                       [file join $root aiden ui-assets Inter-Regular.ttf] \
                       [file join $root aiden ui-assets Inter-SemiBold.ttf]] {
        if {![file isfile $path]} {error "Missing runtime file: $path"}
    }
    foreach module {bootstrap app core lifecycle modes recipe ui} {
        if {![file isfile [file join $root aiden $module.tcl]]} {error "Missing Aiden module: $module"}
    }
}
