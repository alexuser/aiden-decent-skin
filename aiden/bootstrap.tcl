# SPDX-License-Identifier: GPL-3.0-only
namespace eval ::aiden {
    variable standalone 1
    variable root [::aiden::distribution::state_root]
    variable code [file dirname [info script]]
}
foreach aiden_module {core lifecycle recipe modes ui app} {
    source [file join $::aiden::code $aiden_module.tcl]
}
unset aiden_module
after idle ::aiden::app::boot
