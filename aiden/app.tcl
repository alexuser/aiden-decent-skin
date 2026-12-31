# SPDX-License-Identifier: GPL-3.0-only
namespace eval ::aiden::app {
    variable started 0
    variable timer {}
    variable hold_timer {}
    variable held_result {}
    variable native_view 0
    variable last_snapshot {}
    variable notice {}
    variable notice_text {}
    variable notice_tone problem
    variable mode_draft {}
    variable workflow_draft {}
    variable last_status {}
}

proc ::aiden::app::get {data key {fallback {}}} {
    if {[dict exists $data $key]} {return [dict get $data $key]}
    return $fallback
}

proc ::aiden::app::readable_problem {problem options} {
    switch -- [lindex [get $options -errorcode] 0] {
        POSIX {return {Aiden could not access a required file or device.}}
        TCL - ARITH {return {Aiden could not complete the action.}}
    }
    # Tcl 8.5 gives some interpreter errors the same NONE code as application errors.
    switch -glob -- $problem {
        {key * not known in dictionary} - {missing value to go with key} -
        {invalid command name *} - {wrong # args:*} - {can't read *: no such *} {
            return {Aiden could not complete the action.}
        }
    }
    return $problem
}

proc ::aiden::app::report {problem {options {}} {show 1}} {
    variable notice
    variable notice_text
    variable notice_tone
    set notice $problem
    if {$show} {
        set notice_text [readable_problem $problem $options]
        set notice_tone problem
    }
    # Do not rewrite an identical diagnostic on each render failure.
    variable last_diagnostic
    if {![info exists ::aiden::root]} {return}
    set diagnostic [list $::aiden::root $problem [get $options -errorinfo]]
    if {[info exists last_diagnostic] && $last_diagnostic eq $diagnostic} {return}
    catch {
        set fd [open [file join $::aiden::root runtime-error.txt] w]
        puts $fd $problem
        if {[dict exists $options -errorinfo]} {puts $fd [dict get $options -errorinfo]}
        close $fd
        set last_diagnostic $diagnostic
    }
}

proc ::aiden::app::cancel_drafts {} {
    variable mode_draft
    variable workflow_draft
    catch {::aiden::recipe::cancel}
    foreach mode {flush steam water} {catch {::aiden::modes::cancel $mode}}
    catch {::aiden::modes::workflow cancel}
    set mode_draft {}
    set workflow_draft {}
}

proc ::aiden::app::require_page {page} {
    if {[::dui page current] ne $page} {error {Reopen the current draft before editing or applying}}
}

proc ::aiden::app::stop_snapshot {} {
    # Stop depends on fresh machine state, never on optional recipe/UI reads.
    set native [::aiden::core::snapshot]
    return [dict merge $native [::aiden::lifecycle::ingest $native]]
}

proc ::aiden::app::failed_snapshot {problem} {
    variable last_snapshot
    set safe [dict create mode [get $last_snapshot mode espresso] busy [get $last_snapshot busy 0]]
    catch {set safe [stop_snapshot]}
    set intent wait
    set enabled 0
    if {[get $safe primary_action] eq "stop"} {
        set intent stop
        set enabled [get $safe primary_enabled 0]
    }
    set detail {Aiden could not refresh the screen. Use physical Stop if needed.}
    return [dict merge $safe [dict create state unknown ready 0 editable 0 can_edit 0 \
        context_verified 0 can_wake 0 can_sleep 0 can_devices 0 can_recover 0 can_tare 0 \
        auto_handoff_available 0 primary_action $intent primary_enabled $enabled \
        primary_name [expr {$intent eq "stop" ? {Stop} : {Not ready}}] \
        status {Machine state unavailable} status_detail $detail readiness_detail $detail \
        notice $problem note {Cannot verify machine state or Stop delivery.} \
        note_tone problem readiness unknown weight {} weight_quality unavailable \
        temperature {} pressure {} flow {} elapsed {} graph {} \
        scale [dict create weight {} quality unavailable status unknown can_tare 0]]]
}

proc ::aiden::app::boot {} {
    variable started
    if {$started} {return}
    if {[catch {
        set loading recipe-state.tcl
        ::aiden::recipe::configure -profile_dir [file join [data_directory] profiles] \
            -state_file [file join $::aiden::root recipe-state.tcl]
        set loading workflow-state.tcl
        ::aiden::modes::configure -state_file [file join $::aiden::root workflow-state.tcl]
        ::aiden::modes::workflow load
        set loading {}
        ::aiden::core::install_event_hooks 0
        ::aiden::lifecycle::reset
        sync_workflow
        ::aiden::ui::mount
        ::aiden::ui::mount_native_return saver
        foreach page {ghc_espresso ghc_steam ghc_flush ghc_hotwater} {
            ::aiden::ui::mount_pending_stop $page
        }
        ::aiden::ui::set_reduced_motion [file exists [file join $::aiden::root reduce-motion]]
        # Use de1app's designated skin callback. Never rename native handlers.
        proc ::skins_page_change_due_to_de1_state_change {state} {::aiden::app::state_change $state}
        set started 1
        ::aiden::ui::show aiden_home
        visibility_changed
        set fd [open [file join $::aiden::root boot-ok.txt] w]
        puts $fd {Aiden native UI mounted; hardware commands require explicit user actions.}
        close $fd
        if {[info exists ::aiden::standalone] && $::aiden::standalone &&
                [namespace which -command ::aiden::distribution::boot_success] ne {}} {
            ::aiden::distribution::boot_success
        }
    } problem options]} {
        report $problem $options
        if {[info exists ::aiden::standalone] && $::aiden::standalone &&
                [namespace which -command ::aiden::distribution::boot_failure] ne {}} {
            set started 0
            pause
            if {[info exists loading] && $loading ne {} && [file isfile [file join $::aiden::root $loading]]} {
                dict set options -aiden_state_file [file join $::aiden::root $loading]
            }
            ::aiden::distribution::boot_failure $problem $options
        }
    }
}

proc ::aiden::app::state_change {state} {
    variable native_view
    set previous [::dui page current]
    # Always retain Decent's existing state processing and safety screens.
    ::page_change_due_to_de1_state_change $state
    if {$state ne "Idle"} {cancel_drafts}
    set current [::dui page current]
    if {!$native_view && $state eq "Idle" && $current eq "off" &&
            $previous in {saver tankempty refill no_ac} &&
            [info exists ::aiden::distribution::fallback_off] && $::aiden::distribution::fallback_off} {
        # Native state listeners run as zero-delay timers queued at idle.
        after idle [list after 0 ::aiden::app::return_from_native_idle]
        return
    }
    if {!$native_view && [string match ghc_* $previous] && $state eq "Idle" &&
            [get [::aiden::core::snapshot] pending] eq "start"} {
        # A tablet request can remain Idle until the physical GHC is pressed.
        # Preserve its instructions, but never replace a native warning page.
        if {$current eq "off" || [string match ghc_* $current]} {
            ::dui page load $previous
        }
        return
    }
    if {!$native_view && ([string match aiden_* $previous] || [string match ghc_* $previous]) && \
        ($current in {off espresso steam water hotwaterrinse saver} || [string match aiden_* $current] || [string match ghc_* $current]) && \
        $state in {Idle Espresso Steam HotWater HotWaterRinse Sleep GoingToSleep}} {
        ::aiden::ui::show aiden_home
    }
}

proc ::aiden::app::return_from_native_idle {} {
    variable native_view
    if {$native_view || [::dui page current] ne "off"} {return}
    if {[catch {::aiden::core::snapshot} native]} {return}
    if {[get $native current_page] eq "off" && [get $native context_verified 0] &&
            [get $native idle_verified 0] && [get $native editable 0] &&
            ![get $native faulted 1] && (![get $native flow_confirmed 1] || [get $native flow_ended 0])} {
        ::aiden::ui::show aiden_home
    }
}

proc ::aiden::app::sync_workflow {} {
    set work [::aiden::modes::workflow get]
    set selected [get $work selected espresso]
    set options {}
    if {[dict exists $work workflows $selected order]} {
        dict set options mode_order [dict get $work workflows $selected order]
    }
    if {[dict exists $work workflows $selected skipped]} {
        dict set options skipped_modes [dict get $work workflows $selected skipped]
    }
    ::aiden::lifecycle::configure_workflow $selected $options
}

proc ::aiden::app::machine_detail {snapshot} {
    if {![get $snapshot connected 0]} {
        if {[get $snapshot can_devices 0]} {return {No machine connected. Tap here for settings.}}
        return {No machine connected.}
    }
    if {[get $snapshot faulted 0] && [get $snapshot fault] ne {}} {return [get $snapshot fault]}
    switch -- [get $snapshot pending] {
        stop {
            if {[get $snapshot stop_retry 0]} {return {Tap Stop to retry.}}
            return {Waiting for the machine to confirm Stop.}
        }
        start {return {Waiting for the machine to confirm Start.}}
        wake {return {Waiting for the machine to wake.}}
        sleep {return {Waiting for the machine to enter Sleep.}}
    }
    switch -- [get $snapshot native_state] {
        Sleep {
            if {[get $snapshot can_wake 0]} {return {Machine is asleep. Tap Wake.}}
            return {Machine is asleep.}
        }
        GoingToSleep {return {Machine is going to sleep.}}
        Idle {
            if {[get $snapshot native_substate] in {heating {final heating} stabilising}} {
                set actual [get $snapshot temperature]
                set target [get $snapshot target_temp]
                if {[string is double -strict $actual] && [string is double -strict $target] &&
                    ![regexp -nocase {nan|inf} "$actual $target"] && $actual > 0 && $target > 0} {
                    return [format {Heating %.0f / %.0f °C} $actual $target]
                }
                return {Machine is heating.}
            }
            switch -- [get $snapshot primary_action] {
                start {return {Ready to start.}}
                continue {return {Tap Continue when ready.}}
            }
            set reason [get [get $snapshot start_reasons] [get $snapshot mode]]
            if {$reason ne {} && $reason ne {Machine state is not ready}} {return $reason}
            if {[get $snapshot native_finalization_pending 0]} {return {Waiting for operation completion status.}}
            return {Waiting for the machine to be ready.}
        }
        Espresso - Steam - HotWater - HotWaterRinse {return {An operation is in progress.}}
    }
    return {Waiting for machine state.}
}

proc ::aiden::app::sample {} {
    variable native_view
    set native [::aiden::core::snapshot]
    if {[string match aiden_* [get $native current_page]]} {set native_view 0}
    set recipe [::aiden::recipe::working]
    set recipe [dict merge $recipe [dict create profile_title [get $recipe title] \
        target_yield [get $recipe yield] target_temp [get $recipe temperature]]]
    dict set native recipe $recipe
    set p [::aiden::lifecycle::ingest $native]
    variable mode_draft
    variable workflow_draft
    if {($mode_draft ne {} || $workflow_draft ne {}) &&
            ([get $p busy 0] || [::dui page current] ni {aiden_modes aiden_workflow})} {
        # A renderer or native warning can take the page without state_change.
        # Hidden drafts cannot survive that interruption and later be applied.
        cancel_drafts
    }
    set snapshot [dict merge $native $p]
    set can_wake [expr {[get $native native_state] eq "Sleep" && [get $native connected 0] && \
        [get $native pending] eq {} && ![get $p busy 0] && [get $p primary_action] ne "stop"}]
    if {$can_wake} {
        dict set snapshot primary_action wake
        dict set snapshot primary_enabled 1
        dict set snapshot status Sleeping
    }
    variable notice
    variable notice_text
    variable notice_tone
    dict set snapshot notice $notice
    dict set snapshot note $notice_text
    dict set snapshot note_tone $notice_tone
    dict set snapshot working_recipe $recipe
    dict set snapshot can_edit [expr {![get $snapshot busy 0]}]
    dict set snapshot can_wake $can_wake
    dict set snapshot can_sleep [expr {[get $native editable 0] && [get $native pending] eq {}}]
    dict set snapshot can_devices [expr {[get $native context_verified 0] &&
        [get $native pending] eq {} && ![get $native native_finalization_pending 0] &&
        (![get $native connected 0] || [get $native editable 0] || $can_wake)}]
    dict set snapshot can_recover [expr {![get $snapshot busy 0] && ([get $native editable 0] || $can_wake)}]
    dict set snapshot graph [get $native graph_vectors]
    dict set snapshot readiness [get $native state]
    set detail [get $snapshot status_detail]
    if {$detail eq {}} {set detail [get $snapshot readiness_detail]}
    if {$detail eq {}} {set detail [machine_detail $snapshot]}
    foreach key {status_detail readiness_detail} {
        if {[get $snapshot $key] eq {}} {dict set snapshot $key $detail}
    }
    dict set snapshot scale [dict create weight [get $native weight] quality [get $snapshot weight_quality unavailable] \
        status [get $native scale_status] can_tare [get $snapshot can_tare 0]]
    set primary [get $snapshot primary_action wait]
    set names [dict create start "Start [get $snapshot mode espresso]" stop Stop wake Wake continue Continue wait {Not ready}]
    dict set snapshot primary_name [get $names $primary {Not ready}]
    set modeinfo [::aiden::modes::get [get $snapshot mode espresso]]
    set labels {}
    foreach field [get $modeinfo fields] {
        set key [get $field key]
        if {$key eq "steam_disabled"} {
            if {[get $field value 0]} {lappend labels {Heater off}}
        } elseif {$key ne "water_time_max" && [get $field available 0]} {
            lappend labels "[get $field display_value [get $field value]] [get $field display_unit [get $field unit]]"
        }
    }
    dict set snapshot mode_values [join $labels { · }]
    return $snapshot
}

proc ::aiden::app::record_status {snapshot} {
    variable last_status
    set status {}
    foreach key {native_state native_substate connected pending phase mode primary_action primary_enabled current_page context_verified stop_verification} {
        dict set status $key [get $snapshot $key]
    }
    if {[info exists ::de1(device_handle)]} {
        dict set status handle_integer [string is integer -strict $::de1(device_handle)]
        dict set status handle_zero [expr {$::de1(device_handle) eq "0"}]
        dict set status handle_empty [expr {$::de1(device_handle) eq {}}]
    }
    if {$status ne $last_status} {
        set fd [open [file join $::aiden::root status.tcl] w]
        set code [catch {puts $fd $status; close $fd} problem options]
        if {$code} {catch {close $fd}; return -options $options $problem}
        set last_status $status
    }
}

proc ::aiden::app::visible {} {
    set page [::dui page current]
    return [expr {[string match aiden_* $page] && $page ne "aiden_dependency_error"}]
}

proc ::aiden::app::pause {} {
    variable timer
    variable hold_timer
    foreach name {timer hold_timer} {
        if {[set $name] ne {}} {after cancel [set $name]; set $name {}}
    }
    if {[llength [info commands ::aiden::core::set_transport_visible]]} {
        ::aiden::core::set_transport_visible 0
    }
}

# DUI sends show/hide asynchronously. Always check the live destination.
proc ::aiden::app::visibility_changed {args} {
    variable started
    variable timer
    if {!$started || ![visible]} {pause; cancel_drafts; return}
    ::aiden::core::set_transport_visible 1
    if {$timer eq {}} {tick}
}

proc ::aiden::app::tick {} {
    if {![visible]} {pause; return}
    variable timer
    variable last_snapshot
    variable hold_timer
    variable held_result
    variable notice_text
    variable notice_tone
    if {$timer ne {}} {after cancel $timer; set timer {}}
    if {[catch {
        set last_snapshot [sample]
        ::aiden::ui::render $last_snapshot
        # Diagnostic I/O cannot invalidate a fresh sample or cancel its result hold.
        if {[catch {record_status $last_snapshot} problem options]} {report $problem $options 0}
        if {[get $last_snapshot auto_handoff_available 0]} {
            set id [get [get $last_snapshot operation_result] id]
            if {$hold_timer eq {} && $held_result ne $id} {
                set held_result $id
                set hold_timer [after 1500 [list ::aiden::app::finish_hold $id]]
            }
        } elseif {$hold_timer ne {}} {after cancel $hold_timer; set hold_timer {}}
    } problem options]} {
        report $problem $options 0
        if {$hold_timer ne {}} {after cancel $hold_timer; set hold_timer {}}
        set last_snapshot [failed_snapshot $problem]
        set notice_text [dict get $last_snapshot note]
        set notice_tone problem
        # A second render handles a transient renderer error. Persistent UI
        # errors remain reported; no callback or retry sends a machine command.
        catch {::aiden::ui::render $last_snapshot}
        catch {record_status $last_snapshot}
    }
    if {![visible]} {pause; return}
    set interval 500
    if {[get $last_snapshot busy 0]} {set interval 100}
    set timer [after $interval ::aiden::app::tick]
}

proc ::aiden::app::finish_hold {id} {
    variable hold_timer
    set hold_timer {}
    # This timer changes presentation only after independently finalized results.
    if {[catch {::aiden::lifecycle::complete_hold $id} problem options]} {report $problem $options}
    tick
}

proc ::aiden::app::route {target} {
    variable native_view
    ::aiden::core::route $target
    cancel_drafts
    set native_view 1
}

proc ::aiden::app::show_stop_feedback {} {
    # The native group-head instruction can show our explicit Stop while
    # polling and transport observation are suspended. Return to the
    # operating screen to observe the write and fresh Idle read. A UI or
    # observer failure must never prevent dispatch or cause a second Stop.
    catch {
        if {[::dui page current] in {ghc_espresso ghc_steam ghc_hotwater ghc_flush espresso steam water hotwaterrinse steamrinse}} {
            ::aiden::ui::show aiden_home
            if {[visible]} {::aiden::core::set_transport_visible 1}
        }
    }
}

proc ::aiden::app::dispatch_operation {intent args} {
    if {$intent eq "stop"} {show_stop_feedback}
    if {[catch {::aiden::core::command $intent {*}$args} problem options]} {
        set observed [::aiden::core::snapshot]
        # A Stop guard can refuse before dispatch while Start is still pending.
        # Keep pending Stop and uncertain native calls locked until observation.
        if {[get $observed pending] eq {} || ($intent eq "stop" &&
            [get $observed pending] eq "start" && [get $options -errorcode] eq {AIDEN COMMAND NOT_DISPATCHED})} {
            dict set observed request_action $intent
            dict set observed request_outcome rejected
            set reason [readable_problem $problem $options]
            dict set observed request_reason $reason
            if {$intent eq "advance"} {
                dict set observed stage_advance_rejected 1
                dict set observed stage_advance_reason $reason
            }
            ::aiden::lifecycle::ingest $observed
        }
        return -options $options $problem
    }
}

proc ::aiden::app::action {name args} {
    variable native_view
    variable notice
    variable notice_text
    variable notice_tone
    variable mode_draft
    variable workflow_draft
    set notice {}
    set notice_text {}
    set notice_tone problem
    if {$name in {native original original_skin}} {
        # Returning to native controls must not depend on optional recipe/mode
        # reads. The core independently checks the current machine/page state.
        if {[catch {route original} problem options]} {report $problem $options}
        tick
        return
    }
    if {[catch {
        if {$name eq "stop"} {
            set snapshot [stop_snapshot]
        } elseif {[catch {set snapshot [sample]} problem options]} {
            # A primary button showing Stop must still work if optional reads
            # fail. Fresh core/lifecycle data may authorize only Stop here.
            if {$name ne "primary"} {return -options $options $problem}
            set snapshot [stop_snapshot]
            if {[get $snapshot primary_action] ne "stop" || ![get $snapshot primary_enabled 0]} {
                return -options $options $problem
            }
        }
        switch -- $name {
            home - back - close {
                cancel_drafts
                set native_view 0
                ::aiden::ui::show aiden_home
            }
            primary {
                set intent [get $snapshot primary_action wait]
                if {![get $snapshot primary_enabled 0]} {error [get $snapshot status {Unavailable}]}
                switch -- $intent {
                    start - stop {
                        set details {}
                        if {$intent eq "start"} {set details [dict create recipe [dict get $snapshot recipe]]}
                        set reply [::aiden::lifecycle::request $intent $details]
                        if {![dict get $reply accepted]} {error [dict get $reply reason]}
                        if {$intent eq "start"} {dispatch_operation start [dict get $snapshot mode]} else {dispatch_operation stop}
                    }
                    wake {::aiden::core::command wake}
                    continue {::aiden::lifecycle::continue}
                    default {error {Machine is not ready}}
                }
            }
            mode {::aiden::lifecycle::select_mode [lindex $args 0]; ::aiden::ui::show aiden_home}
            profiles {
                ::aiden::recipe::begin chooser
                ::aiden::ui::set_catalog [::aiden::recipe::catalog]
                ::aiden::ui::show aiden_profiles
            }
            profile_select {::aiden::ui::set_context aiden_profiles [::aiden::recipe::select [lindex $args 0]]}
            profile_filter - profile_search {# Filtering is private UI state.}
            profile_favorite {::aiden::recipe::favorite [lindex $args 0]; ::aiden::ui::set_catalog [::aiden::recipe::catalog]}
            profile_apply {::aiden::recipe::choose [lindex $args 0]; ::aiden::ui::show aiden_home}
            profile_cancel {::aiden::recipe::cancel; ::aiden::ui::show aiden_home}
            recipe {::aiden::ui::set_recipe [::aiden::recipe::begin editor]; ::aiden::ui::show aiden_recipe}
            recipe_edit {::aiden::ui::set_recipe [::aiden::recipe::edit [dict create {*}$args]]}
            recipe_apply {::aiden::recipe::apply [lindex $args 0]; ::aiden::ui::show aiden_home}
            recipe_save_copy {
                ::aiden::recipe::save_copy {*}$args
                set notice {Copy saved. Your working recipe stays selected.}
                set notice_text $notice
                set notice_tone success
                ::aiden::ui::show aiden_recipe
            }
            recipe_save_copy_open - recipe_save_copy_cancel {# View owns this nested draft sheet.}
            recipe_cancel {::aiden::recipe::cancel; ::aiden::ui::show aiden_home}
            recipe_reset {::aiden::recipe::reset_adjustments; ::aiden::ui::show aiden_home}
            tare - reconnect_scale - sleep - wake {::aiden::core::command $name}
            stop {
                set reply [::aiden::lifecycle::request stop]
                if {![dict get $reply accepted]} {error [dict get $reply reason]}
                dispatch_operation stop
            }
            advance {
                set reply [::aiden::lifecycle::request advance]
                if {![dict get $reply accepted]} {error [dict get $reply reason]}
                dispatch_operation advance
            }
            next - continue {::aiden::lifecycle::continue; ::aiden::ui::show aiden_home}
            scale - status - utilities {::aiden::ui::show aiden_$name}
            workflow {
                set workflow_draft [::aiden::modes::workflow begin]
                ::aiden::ui::set_context aiden_workflow [::aiden::modes::workflow get]
                ::aiden::ui::show aiden_workflow
            }
            history {route history}
            graph {::aiden::ui::set_context aiden_home [dict create graph_expanded 1]}
            route {route [lindex $args 0]}
            advanced {route profiles}
            devices {route scale}
            extensions {route extensions}
            recovery {route machine}
            maintenance - calibration {route machine}
            scale_reconnect {::aiden::core::command reconnect_scale}
            mode_settings {
                set mode [lindex $args 0]
                set mode_draft [::aiden::modes::begin $mode]
                ::aiden::ui::set_mode_settings $mode $mode_draft
                ::aiden::ui::show aiden_modes
            }
            mode_edit {
                require_page aiden_modes
                set mode_draft [::aiden::modes::edit {*}$args]
                ::aiden::ui::set_mode_settings [lindex $args 0] $mode_draft
            }
            mode_apply {
                require_page aiden_modes
                ::aiden::modes::apply {*}$args
                set mode_draft {}
                ::aiden::ui::show aiden_home
            }
            mode_cancel {::aiden::modes::cancel {*}$args; set mode_draft {}; ::aiden::ui::show aiden_home}
            workflow_select {require_page aiden_workflow; set workflow_draft [::aiden::modes::workflow begin [lindex $args 0]]}
            workflow_cancel {::aiden::modes::workflow cancel; set workflow_draft {}; ::aiden::ui::show aiden_home}
            workflow_apply {
                require_page aiden_workflow
                if {[get $workflow_draft id] ne [lindex $args 0]} {error {Reopen the workflow draft}}
                ::aiden::modes::workflow apply $workflow_draft
                set workflow_draft {}
                sync_workflow
                ::aiden::ui::show aiden_home
            }
            default {error "Unsupported Aiden action: $name"}
        }
    } problem options]} {
        if {$name eq "stop"} {show_stop_feedback}
        report $problem $options
    }
    tick
}
