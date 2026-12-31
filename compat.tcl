# SPDX-License-Identifier: GPL-3.0-only
namespace eval ::aiden::distribution {
    variable skin_root {}
    variable status [dict create status unloaded]
    variable active 0
    variable native_includes_loaded 0
    variable fallback_off 0
    variable problem {}
}

proc ::aiden::distribution::state_root {} {
    set base [::data_directory]
    if {$base eq {}} {error {Missing app data directory}}
    return [file join $base Aiden]
}

proc ::aiden::distribution::has_page {page} {
    if {[namespace which -command ::aiden::core::native_page_exists] ne {}} {
        return [::aiden::core::native_page_exists $page]
    }
    return [dui page exists $page]
}

proc ::aiden::distribution::load {root} {
    variable skin_root
    variable active
    variable status
    variable native_includes_loaded
    variable fallback_off
    if {$active} {return $status}
    set skin_root $root
    source [file join $root dependency-manifest.tcl]
    check_files $root [homedir]
    file mkdir [state_root]
    uplevel #0 [list source [file join [homedir] skins default standard_includes.tcl]]
    set native_includes_loaded 1

    # Without this read, neither preparation nor safe navigation is verifiable.
    set pending_api ::de1::event::apply::after_flow_complete_is_pending
    if {[catch {$pending_api} pending] || ![string is boolean -strict $pending]} {
        error "Cannot read $pending_api"
    }

    # The core can recognize legacy pages that have items but no DUI marker.
    uplevel #0 [list source [file join $root aiden core.tcl]]
    # Provide the core's ordinary state destinations without another skin.
    # Warning, maintenance, settings and group head pages belong to de1app.
    if {![has_page off]} {
        dui page add off -namespace false -bg_color #10382e -bg_img {}
        dui add dtext off 1280 560 -anchor center -font_size 30 -fill #ffffff -text {Decent Espresso}
        dui add dbutton off 810 760 -bwidth 940 -bheight 170 -shape round_outline \
            -fill #ffffff -outline #ffffff -label_fill #10382e -label {Back to Aiden} \
            -command {::aiden::app::action home}
        dui add dbutton off 810 1030 -bwidth 940 -bheight 170 -shape round_outline \
            -fill #ffffff -outline #ffffff -label_fill #10382e -label {Choose a skin} \
            -command ::aiden::distribution::choose_skin
        set fallback_off 1
    } else {
        # Keep native controls and add only a bounded return target.
        dui add dbutton off 1800 12 -bwidth 360 -bheight 88 -shape round_outline \
            -fill #10382e -outline #ffffff -label_fill #ffffff -label {Back to Aiden} \
            -tags aiden_native_return -command {::aiden::app::action home}
    }
    foreach page {espresso steam water hotwaterrinse steamrinse} {
        if {[has_page $page]} {continue}
        dui page add $page -namespace false -bg_color #9c302c -bg_img {}
        dui add dbutton $page 0 0 -bwidth 2560 -bheight 1600 -label Stop -label_font_size 72 \
            -fill #9c302c -label_fill #ffffff -command {::aiden::app::action stop}
    }
    set active 1
    set status [dict create status mounting startup_wake_policy native_first_connection]
    uplevel #0 [list source [file join $root aiden bootstrap.tcl]]
    return $status
}

# App boot owns confirmation; merely sourcing/scheduling it is not a loaded UI.
proc ::aiden::distribution::mounted {} {
    variable active
    variable status
    if {$active && [dict get $status status] eq "mounting"} {
        dict set status status loaded
    }
    return $status
}

proc ::aiden::distribution::boot_failure {error options} {
    variable skin_root
    return [failure $skin_root $error $options]
}
proc ::aiden::distribution::boot_success {} {return [mounted]}

proc ::aiden::distribution::choose_skin {} {
    # Direct navigation avoids the page_show user-present MMR helper.
    if {[info exists ::settings(stress_test)] && $::settings(stress_test)} {return}
    if {[info exists ::idle_next_step] && $::idle_next_step ne {}} {return}
    backup_settings
    dui page load tabletstyles
    fill_skin_listbox
}

proc ::aiden::distribution::show_failure {} {
    if {[info exists ::settings(stress_test)] && $::settings(stress_test)} {return}
    if {[info exists ::idle_next_step] && $::idle_next_step ne {}} {return}
    dui page load aiden_dependency_error
}

proc ::aiden::distribution::failure {root error options} {
    variable skin_root
    variable status
    variable problem
    variable active
    variable native_includes_loaded
    set skin_root [file normalize $root]
    set active 0
    set problem $error
    set status [dict create status blocked startup_wake_policy native_first_connection]
    catch {
        file mkdir [state_root]
        set fd [open [file join [state_root] startup-error.txt] w]
        puts $fd $error
        if {[dict exists $options -errorinfo]} {puts $fd [dict get $options -errorinfo]}
        close $fd
    }
    # Keep native load_skin from running reset_skin and clearing GHC/plugins.
    # This fallback loads only the installed app's ordinary safety/settings pages.
    if {!$native_includes_loaded} {
        catch {
            uplevel #0 [list source [file join [homedir] skins default standard_includes.tcl]]
            set native_includes_loaded 1
        }
    }
    catch {
        if {![dui page exists aiden_dependency_error]} {dui page add aiden_dependency_error}
        dui add dtext aiden_dependency_error 1280 350 -anchor center -width 2100 \
            -font_size 28 -fill #222222 -text {Aiden could not activate}
        set guidance {Aiden could not start. Choose another skin or reinstall missing files.}
        if {$error eq {Cannot read ::de1::event::apply::after_flow_complete_is_pending}} {
            set guidance {This app cannot confirm flow completion. Choose another skin.}
        } elseif {$error eq {A readable profile directory is required}} {
            set guidance "Restore the profiles folder in [data_directory] and restart de1app."
        } elseif {[dict exists $options -aiden_state_file]} {
            set path [dict get $options -aiden_state_file]
            set guidance "Close de1app and back up $path. Move that file out of the Aiden folder, then restart. Its saved preferences will reset."
        }
        dui add dtext aiden_dependency_error 1280 650 -anchor center -width 2100 \
            -font_size 18 -fill #222222 \
            -text $guidance
        dui add dbutton aiden_dependency_error 700 1050 -bwidth 1100 -bheight 160 \
            -shape round_outline -fill #10382e -outline #10382e -label_fill #ffffff \
            -label {Choose another skin} -command ::aiden::distribution::choose_skin
        proc ::skins_page_change_due_to_de1_state_change {state} {
            # Preserve native faults/maintenance/refill routing.
            if {$state in {Idle Sleep GoingToSleep Espresso Steam HotWater HotWaterRinse}} {
                ::aiden::distribution::show_failure
            } else {
                ::page_change_due_to_de1_state_change $state
            }
        }
        # Normal app startup selects off; route it to the blocked recovery page.
        set ::nextpage(machine:off) aiden_dependency_error
        after idle ::aiden::distribution::show_failure
        # Native explicit Stop remains available when the inspected core matches.
        if {[llength [info commands ::dui]] && \
                [file readable [file join $skin_root aiden core.tcl]]} {
            if {[namespace which -command ::aiden::core::command] eq {}} {
                uplevel #0 [list source [file join $skin_root aiden core.tcl]]
            }
            dui add dbutton aiden_dependency_error 900 1260 -bwidth 700 -bheight 130 \
                -shape round_outline -fill #9c302c -outline #9c302c -label_fill #ffffff \
                -label {Stop} -command {catch {::aiden::core::command stop}}
        }
    }
    return $status
}
