# SPDX-License-Identifier: GPL-3.0-only
# Headless DUI API fixture. No hardware or installed app source.
# Recipe arithmetic is checked against the controller's pure normalizer.
namespace eval ::fixture {
    variable pages {}
    variable page_actions {}
    variable canvas_tags {}
    variable current aiden_home
    variable commands {}
    variable items {}
    variable tag_ids {}
    variable item_pages {}
    variable states {}
    variable initial_states {}
    variable options {}
    variable next 0
    variable vectors {}
    variable actions {}
    variable scroll_calls {}
    variable widget_text {}
    variable widget_images {}
    variable widget_views {}
    variable canvas_positions {}
    variable graph_axes {}
    variable regression_failures {}
    variable regression_cases 0
    variable untagged 0
    variable native_adds {}
    variable recovery_text {}
    variable elements
    array set elements {}
}
proc ::fixture::register {page tags} {
    variable next
    variable items
    variable tag_ids
    variable item_pages
    variable states
    variable initial_states
    variable current
    set tag [lindex $tags 0]
    if {[dict exists $items "$page,$tag"]} {error "Duplicate tag $page,$tag"}
    set id [incr next]
    dict set items "$page,$tag" $id
    dict set item_pages $id $page
    dict set states $id [expr {$page eq $current ? {normal} : {hidden}}]
    dict set initial_states $id normal
    foreach name $tags {dict lappend tag_ids "$page,$name" $id}
    return $id
}
proc ::fixture::find {page tags} {
    variable tag_ids
    variable item_pages
    set ids {}
    foreach tag $tags {
        # Native DUI passes exact tag expressions to canvas find withtag.
        # Only the standalone all-items forms have special meaning.
        if {$tag in {* all {}}} {
            dict for {id item_page} $item_pages {if {$item_page eq $page} {lappend ids $id}}
        } elseif {[dict exists $tag_ids "$page,$tag"]} {
            lappend ids {*}[dict get $tag_ids "$page,$tag"]
        }
    }
    return [lsort -integer -unique $ids]
}
proc ::fixture::state {page tag {initial 0}} {
    set id [lindex [find $page $tag] 0]
    if {$id eq {}} {return missing}
    if {$initial} {return [dict get $::fixture::initial_states $id]}
    return [dict get $::fixture::states $id]
}
proc ::fixture::tap {page tag} {
    variable commands
    if {[state $page $tag] ne {normal}} {return 0}
    uplevel #0 [dict get $commands "$page,$tag"]
    return 1
}
proc ::fixture::widget {name args} {
    variable elements
    variable widget_text
    variable widget_images
    variable graph_axes
    switch -- [lindex $args 0] {
        delete {
            dict set widget_text $name {}
            dict set widget_images $name {}
        }
        insert {dict append widget_text $name [lindex $args 2]}
        image {dict lappend widget_images $name [lindex $args 4]}
        axis {
            set axis [lindex $args 2]
            foreach {option value} [lrange $args 3 end] {
                dict set graph_axes $name $axis $option $value
            }
        }
        yview {
            if {[llength $args] == 1} {
                if {[dict exists $::fixture::widget_views $name]} {return [dict get $::fixture::widget_views $name]}
                return {0 1}
            }
            lappend ::fixture::scroll_calls $args
            return {}
        }
        tag {
            if {[lindex $args 1] eq {names}} {return aiden_row_0}
            return {}
        }
        element {
            set method [lindex $args 1]
            set element [lindex $args 2]
            switch -- $method {
                exists {return [info exists elements($name,$element)]}
                create {set elements($name,$element) [lrange $args 3 end]}
                names {
                    set out {}
                    foreach key [array names elements "$name,*"] {lappend out [lindex [split $key ,] 1]}
                    return $out
                }
                configure {set elements($name,$element) [lrange $args 3 end]}
            }
        }
    }
    return {}
}
proc .can {args} {
    if {[lrange $args 0 1] eq {find withtag}} {
        set tag [lindex $args 2]
        if {[dict exists $::fixture::canvas_tags $tag]} {return [dict get $::fixture::canvas_tags $tag]}
        return {}
    }
    if {[lindex $args 0] eq {coords}} {
        if {[llength $args] > 2} {dict set ::fixture::canvas_positions [lindex $args 1] [lrange $args 2 end]}
        return {0 0}
    }
    if {[lindex $args 0] eq {itemconfigure}} {set ::fixture::canvas_options([lindex $args 1]) [lrange $args 2 end]}
    return {}
}
namespace eval ::dui::platform {}
proc ::dui::platform::rescale_x {x} {return [expr {$x*.75}]}
proc ::dui::platform::rescale_y {y} {return [expr {$y*.75}]}
proc ::dui {section args} {
    variable ::fixture::pages
    variable ::fixture::page_actions
    variable ::fixture::current
    variable ::fixture::commands
    variable ::fixture::items
    variable ::fixture::next
    variable ::fixture::states
    variable ::fixture::initial_states
    variable ::fixture::item_pages
    variable ::fixture::options
    switch -- $section {
        canvas {return .can}
        cget {
            if {[lindex $args 0] eq {screen_size_width}} {return 1920}
            if {[lindex $args 0] eq {screen_size_height}} {return 1200}
            return 1
        }
        font {
            if {[lindex $args 0] eq {get}} {return {Helvetica 20}}
            return {}
        }
        image {return {}}
        page {
            set action [lindex $args 0]
            set page [lindex $args 1]
            switch -- $action {
                exists {return [expr {$page in $pages}]}
                items {return [::fixture::find $page *]}
                add {
                    if {$page in $pages} {error "Duplicate native page $page"}
                    lappend pages $page
                    return $page
                }
                current {return $current}
                show - load {
                    set previous $current
                    set current $page
                    dict for {id item_page} $item_pages {
                        set state hidden
                        if {$item_page eq $page} {set state [dict get $initial_states $id]}
                        dict set states $id $state
                    }
                    # Native DUI queues hide (with page arguments) before show.
                    if {$previous ne $page} {
                        if {[dict exists $page_actions $previous,hide]} {
                            foreach callback [dict get $page_actions $previous,hide] {
                                after idle $callback $previous $page
                            }
                        }
                        if {[dict exists $page_actions $page,show]} {
                            foreach callback [dict get $page_actions $page,show] {after idle $callback}
                        }
                    }
                    return $page
                }
                add_action {
                    dict lappend page_actions $page,[lindex $args 2] [lindex $args 3]
                    return {}
                }
                default {error "Unhandled page action: $args"}
            }
        }
        add {
            set type [lindex $args 0]
            if {$type in {shape canvas_item}} {set page [lindex $args 2]} else {set page [lindex $args 1]}
            if {$page ni $pages && [llength [::fixture::find $page *]] == 0 &&
                    ![dict exists $::fixture::canvas_tags $page]} {
                error "Unregistered page $page"
            }
            if {$page eq {off}} {lappend ::fixture::native_adds $args}
            if {$page eq {aiden_dependency_error} && $type eq {dtext}} {
                set text_pos [lsearch -exact $args -text]
                if {$text_pos >= 0} {lappend ::fixture::recovery_text [lindex $args [expr {$text_pos+1}]]}
            }
            set pos [lsearch -exact $args -tags]
            if {$pos<0} {
                set tags [list fixture_untagged_[incr ::fixture::untagged]]
            } else {
                set tags [lindex $args [expr {$pos+1}]]
            }
            set tag [lindex $tags 0]
            if {$type eq {dbutton}} {
                # DUI always creates a -btn item, including transparent hits.
                ::fixture::register $page [list ${tag}-btn {*}[lrange $tags 1 end]]
                set shape_pos [lsearch -exact $args -shape]
                if {$shape_pos>=0 && [lindex $args [expr {$shape_pos+1}]] eq {round_outline}} {
                    ::fixture::register $page [list ${tag}-out {*}[lrange $tags 1 end]]
                }
                set label_pos [lsearch -exact $args -label]
                if {$label_pos>=0 && [lindex $args [expr {$label_pos+1}]] ne {}} {
                    ::fixture::register $page [list ${tag}-lbl {*}[lrange $tags 1 end]]
                }
            }
            set id [::fixture::register $page $tags]
            if {$type eq {dtext}} {
                foreach option {-text -font} {
                    set option_pos [lsearch -exact $args $option]
                    if {$option_pos >= 0} {dict set options $id $option [lindex $args [expr {$option_pos+1}]]}
                }
            }
            set pos [lsearch -exact $args -command]
            if {$pos>=0} {dict set commands "$page,$tag" [lindex $args [expr {$pos+1}]]}
            if {$type in {graph entry text}} {
                set name .fixture$id
                interp alias {} $name {} ::fixture::widget $name
                return $name
            }
            return $id
        }
        item {
            set action [lindex $args 0]
            set page [lindex $args 1]
            set tags [lindex $args 2]
            set ids [::fixture::find $page $tags]
            if {$action eq {get}} {return $ids}
            if {$action in {enable disable show hide}} {
                switch -- $action {enable - show {set state normal} disable {set state disabled} hide {set state hidden}}
                set initial_pos [lsearch -exact $args -initial]
                set do_initial [expr {$initial_pos>=0 && [lindex $args [expr {$initial_pos+1}]]}]
                foreach id $ids {
                    if {$action in {enable disable}} {
                        if {[dict get $states $id] ne {hidden}} {dict set states $id $state}
                    } elseif {$page eq $current} {dict set states $id $state}
                    if {$do_initial} {dict set initial_states $id $state}
                }
            } elseif {$action eq {config}} {
                foreach id $ids {
                    foreach {option value} [lrange $args 3 end] {dict set options $id $option $value}
                }
            }
            return {}
        }
        default {error "Unhandled DUI section $section $args"}
    }
}
proc bind {args} {}
proc winfo {what args} {
    if {$what eq {height}} {return 600}
    return 1
}
proc focus {args} {}
proc image {args} {return fixture-image}
namespace eval ::blt {}
proc ::blt::vector {method name} {
    interp alias {} $name {} ::fixture::vector $name
    return $name
}
proc ::fixture::vector {name method args} {
    variable vectors
    if {$method eq {set}} {dict set vectors $name [lindex $args 0]}
    if {$method eq {index}} {return [lindex [dict get $vectors $name] end]}
    return {}
}
# Tests can source this file to reuse the DUI API fixture with the real bootstrap.
if {![info exists ::fixture::library_only] || !$::fixture::library_only} {
namespace eval ::aiden::app {}
proc ::aiden::app::action {name args} {
    lappend ::fixture::actions [list $name {*}$args]
    return 1
}
proc assert {condition message} {
    if {![uplevel 1 [list expr $condition]]} {error $message}
}
source [file join [file dirname [info script]] ui.tcl]
source [file join [file dirname [info script]] recipe.tcl]
assert {[::aiden::ui::mount] eq {aiden_home}} {Wrong mount result}
assert {[llength $::fixture::pages]==9} {Not all nine native pages registered}
::aiden::ui::set_reduced_motion 1
set items_before [dict size $::fixture::items]
::aiden::ui::mount
assert {[dict size $::fixture::items]==$items_before} {Mount is not idempotent}
foreach page {aiden_profiles aiden_recipe aiden_modes aiden_workflow} {
    set subtitle [lindex [dui item get $page ${page}_subheading] 0]
    assert {![string match -nocase {*wait*ready*} [dict get $::fixture::options $subtitle -text]]} \
        "Readiness instruction persists in the $page subtitle"
}
set snapshot [dict create phase ready mode espresso status Ready ready 1 primary_enabled 1 can_select_mode 1 can_tare 1 weight 0 weight_quality live \
    scale [dict create weight 0 quality live can_tare 1 state connected] recipe [dict create title {Gentle and sweet} dose 18 yield 36 temperature 88] elapsed 0 temperature 88 pressure 0 flow 0]
::aiden::ui::render $snapshot
assert {$::aiden::ui::data(weight) eq {0.0}} {Real sensor zero was lost}
::aiden::ui::render [dict replace $snapshot weight {} weight_quality unavailable scale [dict create state disconnected]]
assert {$::aiden::ui::data(weight) eq {—}} {Missing weight rendered as zero}
::aiden::ui::render $snapshot
::aiden::ui::set_catalog [list \
    [dict create id one title {Gentle and sweet} type Pressure description Gentle dose 18 yield 36 temperature 88 available 1 current 1 favorite 0 \
        graph [dict create elapsed {0 12} pressure {0 8} flow {0 4}]] \
    [dict create id two title {A full long profile name with distinguishing information preserved} type Advanced description Long yield 45 temperature 91 available 1 current 0 favorite 1] \
    [dict create id scripted title {Scripted profile} available 1 applyable 0 error {Scripted profile requires the native editor}] \
    [dict create id broken title {Unreadable profile} available 0 reason {Native parse failed}]]
::aiden::ui::show profiles
assert {[::fixture::state aiden_profiles aiden_profiles_native] eq {hidden}} {Plain profile showed the native route}
set all_tab [lindex [dui item get aiden_profiles aiden_profiles_all] 0]
set favorites_tab [lindex [dui item get aiden_profiles aiden_profiles_favorites] 0]
assert {[dict get $::fixture::options $all_tab -label_fill] eq $::aiden::ui::palette(mint) &&
    [dict get $::fixture::options $favorites_tab -label_fill] eq $::aiden::ui::palette(soft)} {The All tab was not selected on entry}
set listed $::aiden::ui::widgets(profiles)
assert {[::fixture::state aiden_profiles aiden_preview_graph_caption] eq {normal}} {A preview graph did not show its caption}
set thumb [lindex [dui item get aiden_profiles aiden_profile_scroll_thumb] 0]
::aiden::ui::profile_list_scroll 0.25 0.75
lassign [dict get $::fixture::canvas_positions $thumb] _ thumb_top _ thumb_bottom
assert {[::fixture::state aiden_profiles aiden_profile_scroll_thumb] eq {normal} &&
    $thumb_bottom-$thumb_top == [dui::platform::rescale_y 322.5]} {List did not show a proportional scrollbar thumb}
dict set ::fixture::widget_views $listed {0.25 0.75}
set action_count [llength $::fixture::actions]
::aiden::ui::profile_scroll_move [dui::platform::rescale_y 1000]
assert {[lindex [lindex $::fixture::scroll_calls end] 1] eq {moveto} &&
    [llength $::fixture::actions] == $action_count} {Using the scrollbar selected a profile or left the list in place}
dict unset ::fixture::widget_views $listed
::aiden::ui::profile_list_scroll 0 1
assert {[::fixture::state aiden_profiles aiden_profile_scroll_thumb] eq {hidden}} {A list that fits kept the scrollbar}
assert {[string match {*Advanced · 45 g out*} [dict get $::fixture::widget_text $listed]] &&
    ![string match {*— g*} [dict get $::fixture::widget_text $listed]]} {Profile rows contain a placeholder for a missing dose}
assert {[llength [dict get $::fixture::widget_images $listed]] == 1} {Favorite row did not show its bookmark}
assert {$::aiden::ui::data(preview_favorite) eq {Bookmark}} {Unmarked profile showed the marked state}
assert {[::fixture::tap aiden_profiles aiden_preview_favorite] &&
    [lindex $::fixture::actions end] eq {profile_favorite one}} {Bookmark did not dispatch the selected stable ID}
::aiden::ui::description_scroll 0.0 0.8
assert {$::aiden::ui::data(preview_drag) eq {Drag for more}} {Overflowing description lacks a scroll cue}
::aiden::ui::description_scroll 0.2 1.0
assert {$::aiden::ui::data(preview_drag) eq {}} {Description kept the scroll cue at its end}
set unfiltered $::aiden::ui::catalog
set extra [dict create id extra title aardvark available 1]
set mixed [concat [lreverse $unfiltered] [list $extra]]
::aiden::ui::set_catalog $mixed
set row_ids {}
foreach record $::aiden::ui::filtered {lappend row_ids [dict get $record id]}
assert {$row_ids eq {one two extra scripted broken} && $::aiden::ui::catalog eq $mixed &&
    $::aiden::ui::selected_id eq {one}} {Sorting the list changed the catalog order or selected ID}
set no_favorites {}
foreach record $unfiltered {lappend no_favorites [dict replace $record favorite 0]}
::aiden::ui::set_catalog $no_favorites
::aiden::ui::filter_favorites 1
assert {[dict get $::fixture::widget_text $listed] eq {No favorites yet. Tap the bookmark on a profile.}} {Empty Favorites instructions are incorrect}
assert {[::fixture::state aiden_profiles aiden_preview_graph_caption] eq {hidden} &&
    [::fixture::state aiden_profiles aiden_profile_scroll_thumb] eq {hidden}} {An empty list retained a scrollbar or graph caption}
assert {$::aiden::ui::data(profile_use_reason) eq {} &&
    [::fixture::state aiden_profiles aiden_profiles_use] eq {disabled}} {An empty profile list asked for a selection or enabled Apply}
assert {[dict get $::fixture::options $favorites_tab -fill] eq $::aiden::ui::palette(selected) &&
    [dict get $::fixture::options $all_tab -fill] eq $::aiden::ui::palette(raised)} {The active tab did not follow the empty Favorites filter}
assert {[::fixture::state aiden_profiles aiden_preview_favorite] eq {hidden}} {An empty selection still showed the bookmark}
::aiden::ui::filter_favorites 0
assert {[dict get $::fixture::options $all_tab -outline] eq $::aiden::ui::palette(mint) &&
    [dict get $::fixture::options $favorites_tab -outline] eq $::aiden::ui::palette(outline)} {Returning to All retained the Favorites selection}
set ::aiden::ui::query missing-name
assert {[dict get $::fixture::widget_text $listed] eq {No profile matches “missing-name”.}} {Empty search results omitted the query}
set ::aiden::ui::query {}
::aiden::ui::set_catalog {}
assert {[dict get $::fixture::widget_text $listed] eq {No profiles found.}} {An empty catalog showed search instructions}
::aiden::ui::set_catalog $unfiltered
::aiden::ui::select_profile broken
assert {[::fixture::state aiden_profiles aiden_profiles_native] eq {hidden}} {Unreadable profile showed the native route}
assert {$::aiden::ui::data(profile_use_reason) eq {Profile unavailable.}} {Unavailable profile did not explain disabled Use profile}
::aiden::ui::select_profile scripted
assert {[::fixture::state aiden_profiles aiden_profiles_use] eq {disabled}} {Scripted profile enabled Use profile}
assert {$::aiden::ui::data(preview_notice) eq {Select in the native browser.}} {Scripted profile did not explain native selection}
assert {$::aiden::ui::data(profile_use_reason) eq {Needs the native editor.}} {Scripted profile did not explain disabled Use profile}
assert {[::fixture::tap aiden_profiles aiden_profiles_native]} {Scripted profile did not offer native profiles}
assert {[lindex $::fixture::actions end] eq {advanced}} {Native profile control did not use the existing Advanced profiles route}
::aiden::ui::search_layout 1
assert {[::fixture::state aiden_profiles aiden_profiles_native-btn] eq {hidden}} {Native profile route remained visible during search}
::aiden::ui::search_layout 0
::aiden::ui::render [dict replace $snapshot editable 0]
assert {[::fixture::state aiden_profiles aiden_profiles_native-btn] eq {disabled}} {Offline scripted profile allowed native navigation}
set action_count [llength $::fixture::actions]
::aiden::ui::open_native_profiles
assert {[llength $::fixture::actions] == $action_count} {Offline callback dispatched the native profile route}
::aiden::ui::render $snapshot
set ::fixture::current native_alert
::aiden::ui::open_native_profiles
assert {[llength $::fixture::actions] == $action_count} {Stale callback dispatched over a native warning}
::aiden::ui::show profiles
::aiden::ui::select_profile two
assert {$::aiden::ui::selected_id eq {two}} {Chooser selection identity lost}
assert {$::aiden::ui::data(preview_favorite) eq {Bookmarked}} {Favorite state did not carry into the preview}
set bookmark_ring [lindex [dui item get aiden_profiles aiden_preview_favorite_ring] 0]
assert {[dict get $::fixture::options $bookmark_ring -fill] eq $::aiden::ui::palette(mint)} {Favorite preview has no mint highlight}
assert {$::aiden::ui::data(preview_metrics) eq {45 g out    91°C}} {Profile preview contains a placeholder for a missing dose}
::aiden::ui::render [dict replace $snapshot connected 1 ready 0 editable 0 native_state Sleep]
assert {$::aiden::ui::data(profile_use_reason) eq {Machine is asleep.} &&
    $::aiden::ui::data(apply_block) eq {Machine is asleep.}} {Disabled apply controls did not explain sleep}
::aiden::ui::render $snapshot
assert {$::aiden::ui::data(profile_use_reason) eq {} && $::aiden::ui::data(apply_block) eq {}} {Apply reasons persisted after readiness recovered}
assert {[lindex [lindex $::fixture::actions end] 0] eq {profile_select}} {Chooser did not dispatch pending selection}
::aiden::ui::filter_favorites 1
assert {[llength $::aiden::ui::filtered]==1} {Favorites filter failed}
set ::aiden::ui::query distinguishing
assert {[llength $::aiden::ui::filtered]==1} {Full-name search failed}
::aiden::ui::commit_profile
assert {[lindex $::fixture::actions end] eq {profile_apply two}} {Profile apply must use stable ID}
::aiden::ui::cancel aiden_profiles
assert {[lindex $::fixture::actions end] eq {profile_cancel}} {Profile Cancel missing}
::aiden::ui::set_recipe [dict create dose 18 yield 36 temperature 88]
::aiden::ui::show recipe
set native_recipe [dict create settings_profile_type settings_2a grinder_dose_weight 18 final_desired_shot_weight 36 espresso_temperature 88]
set native_reference [::aiden::recipe::fields $native_recipe]
set action_count [llength $::fixture::actions]
set ::aiden::ui::data(dose) 19
assert {$::aiden::ui::data(ratio) eq {1 : 1.89}} {Focused dose edit left the displayed ratio stale}
assert {$::aiden::ui::data(ratio_draft) eq {1.89}} {Focused dose edit left the ratio entry stale}
assert {$::aiden::ui::data(dose) eq {19}} {Live preview reformatted the focused dose input}
assert {[llength $::fixture::actions]==$action_count} {Typing a dose dispatched an action}
set calculated [::aiden::recipe::normalize_draft $native_recipe [::aiden::ui::recipe_model] $native_reference]
assert {[dict get $calculated yield]==36} {Rounded ratio preview changed the unchanged yield at commit}
assert {abs([dict get $calculated ratio]-36.0/19.0)<1e-12} {Recipe model lost the calculated ratio precision}
::aiden::ui::recipe_field_changed ratio
assert {[llength $::fixture::actions]==$action_count} {An untouched rounded ratio dispatched an edit on focus loss}
set ::aiden::ui::data(yield) 40
assert {$::aiden::ui::data(ratio) eq {1 : 2.11}} {Focused yield edit left the displayed ratio stale}
set ::aiden::ui::data(ratio_draft) 2.5
assert {$::aiden::ui::data(yield) eq {47.5}} {Focused ratio edit did not preview the new yield}
assert {$::aiden::ui::data(ratio_draft) eq {2.5}} {Live preview rewrote the focused ratio input}
set calculated [::aiden::recipe::normalize_draft $native_recipe [::aiden::ui::recipe_model] $native_reference]
assert {[dict get $calculated yield]==47.5} {Explicit ratio edit did not reach the commit model}
assert {[llength $::fixture::actions]==$action_count} {Live ratio synchronization dispatched an action}
set ::aiden::ui::data(ratio_draft) .
assert {$::aiden::ui::data(ratio) eq {Ratio unavailable}} {Partial ratio input displayed a stale valid ratio}
assert {$::aiden::ui::data(ratio_draft) eq {.}} {Partial ratio input was overwritten}
assert {[catch {::aiden::recipe::normalize_draft $native_recipe [::aiden::ui::recipe_model] $native_reference}]} {Invalid ratio was replaced by an earlier valid value}
set ::aiden::ui::data(ratio_draft) 1e308
assert {!$::aiden::ui::recipe_syncing} {Overflowing preview left input synchronization locked}
assert {$::aiden::ui::data(ratio) eq {Ratio unavailable}} {Overflowing ratio produced an invalid preview}
foreach missing {{} 0 NaN} {
    set ::aiden::ui::data(dose) $missing
    assert {$::aiden::ui::data(ratio) eq {Ratio unavailable}} {Unavailable or zero dose produced a fabricated ratio}
    assert {!$::aiden::ui::recipe_syncing} {Incomplete numeric input left synchronization locked}
}
assert {[llength $::fixture::actions]==$action_count} {Incomplete input dispatched an action}
::aiden::ui::set_recipe $native_reference
assert {$::aiden::ui::data(dose)==18 && $::aiden::ui::data(ratio) eq {1 : 2.00}} {Controller draft reload did not restore the recipe}
assert {[llength $::fixture::actions]==$action_count} {Controller draft reload triggered a write trace action}
set ::aiden::ui::data(dose) 19
::aiden::ui::cancel aiden_recipe
assert {[lindex $::fixture::actions end] eq {recipe_cancel}} {Recipe Cancel dispatched a commit action}
::aiden::ui::show home
set action_count [llength $::fixture::actions]
::aiden::ui::recipe_field_changed dose
assert {[llength $::fixture::actions]==$action_count} {Late focus loss edited a cancelled recipe draft}
::aiden::ui::set_recipe $native_reference
::aiden::ui::show recipe
assert {$::aiden::ui::data(dose)==18 && $::aiden::ui::data(ratio) eq {1 : 2.00}} {Reopened recipe retained the cancelled dose}
assert {![array exists ::settings]} {UI draft preview wrote native settings}
set ::aiden::ui::data(yield) 45
::aiden::ui::recipe_field_changed yield
assert {[lindex $::fixture::actions end] eq {recipe_edit yield 45}} {Recipe edit did not dispatch its private draft value}
::aiden::ui::open_copy
assert {$::aiden::ui::copy_open} {Copy flow missing}
::aiden::ui::set_recipe [::aiden::ui::recipe_model]
assert {$::aiden::ui::copy_open} {Private recipe validation closed the nested copy sheet}
set ::aiden::ui::copy_name {My adjusted profile}
::aiden::ui::commit_copy
assert {[lindex [lindex $::fixture::actions end] 0] eq {recipe_save_copy}} {Copy must be separate from apply}
::aiden::ui::close_copy
::aiden::ui::commit_recipe
assert {[lindex [lindex $::fixture::actions end] 0] eq {recipe_apply}} {Use adjustments missing}
set fields [list [dict create key steam_flow native_key steam_flow label Flow value 70 available 1 min 40 max 250 step 10 display_factor .01 display_unit mL/s] \
    [dict create key steam_disabled native_key steam_disabled label {Heater disabled} value 0 available 1 semantics boolean]]
::aiden::ui::set_mode_settings steam [dict create title Steam values [dict create steam_flow 70 steam_disabled 0] fields $fields editable 1]
::aiden::ui::show modes
::aiden::ui::step_mode 0 1
assert {[dict get $::aiden::ui::mode_draft steam_flow]==80} {Mode edit did not preserve native units}
assert {$::aiden::ui::data(mode_field_0_value) eq {0.8 mL/s}} {Native steam flow display conversion failed}
::aiden::ui::step_mode 1 1
assert {$::aiden::ui::data(mode_field_1_name) eq {Steam heater} && $::aiden::ui::data(mode_field_1_value) eq {Off}} {Disabled heater must display Off}
assert {[dict get $::aiden::ui::mode_draft steam_disabled]==1} {Boolean mode field failed}
::aiden::ui::commit_mode
assert {[lrange [lindex $::fixture::actions end] 0 1] eq {mode_apply steam}} {Mode apply missing}
::aiden::ui::set_graph [dict create elapsed {0 1 2 3 4} pressure {0 1 {} 3 4} flow {0 1 2 {} 4}]
assert {[dict get $::fixture::vectors ::aiden::ui::v_home_pressure_x0] eq {0 1}} {Pressure gap was filled}
assert {[dict get $::fixture::vectors ::aiden::ui::v_home_pressure_x1] eq {3 4}} {Pressure gap segmentation failed}
::aiden::ui::vector external_time {0 1 2}
::aiden::ui::vector external_pressure {0 1 2}
::aiden::ui::vector external_flow {0 1 2}
::aiden::ui::set_graph [dict create elapsed ::aiden::ui::v_external_time pressure ::aiden::ui::v_external_pressure flow ::aiden::ui::v_external_flow]
::aiden::ui::set_graph [dict create elapsed {0 220} pressure {0 11} flow {0 8}] preview
set preview_flow $::aiden::ui::widgets(graph,preview_flow)
set preview_pressure $::aiden::ui::widgets(graph,preview_pressure)
set home_flow $::aiden::ui::widgets(graph,active_flow)
assert {[dict get $::fixture::graph_axes $preview_flow x -majorticks] eq {0 60 120 180} &&
    [dict get $::fixture::graph_axes $preview_flow x -subdivisions] == 1 &&
    [llength [dict get $::fixture::graph_axes $preview_flow y -majorticks]] == 2 &&
    [lindex [dict get $::fixture::graph_axes $preview_flow y -majorticks] end] == 8 &&
    [llength [dict get $::fixture::graph_axes $preview_pressure y -majorticks]] == 2 &&
    [lindex [dict get $::fixture::graph_axes $preview_pressure y -majorticks] end] == 12 &&
    ![dict exists $::fixture::graph_axes $home_flow x -majorticks]} {Preview graph ticks were crowded or changed the live graph}
::aiden::ui::show profiles
::aiden::ui::render [dict replace $snapshot phase active busy 1 stop_available 1 stage_advance_available 1]
assert {$::aiden::ui::current_page eq {aiden_home}} {Active Stop was occluded by a chooser}
assert {[::aiden::ui::show recipe] eq {aiden_home}} {Sheet opened over active Stop}
::aiden::ui::dispatch primary
assert {[lindex $::fixture::actions end] eq {primary}} {Primary dispatch missing}
::aiden::ui::render [dict replace $snapshot phase ready mode water result [dict create profile_title Previous elapsed 28.1 weight 36.1 weight_quality live outcome completed] result_state Saved]
assert {[string match {*Previous} $::aiden::ui::data(last_title)]} {Earlier graph was relabelled as next profile}
::aiden::ui::render [dict replace $snapshot phase ready mode steam result {}]
assert {$::aiden::ui::data(result_profile_title) eq {}} {Empty retained result became a giant duplicated headline}
assert {[::fixture::state aiden_home aiden_result_profile 1] eq {hidden}} {Empty retained result headline was visible on the mode page}
assert {$::aiden::ui::data(last_title) eq {No shot in this session} && $::aiden::ui::data(mode_title) eq {Steam}} {Empty mode page lost its truthful caption or mode context}
::aiden::ui::render [dict replace $snapshot connected 0 ready 0 editable 0]
::aiden::ui::set_mode_settings steam [dict create title Steam values [dict create steam_flow 70 steam_disabled 0] fields $fields editable 0 \
    reason {Settings require a connected, verified idle machine with no pending operation} \
    hint {Flow is shown in mL/s. Heater temperature is a setpoint; milk temperature is not measured. 134 C turns the heater off.}]
assert {$::aiden::ui::data(modes_apply_block) eq {Connect the machine.}} {Offline mode explanation was not compact and actionable}
assert {[string length $::aiden::ui::data(modes_hint)]<90 && [string match {*milk temperature is not measured*} $::aiden::ui::data(modes_hint)]} {Compact Steam note lost its measurement limitation}
::aiden::ui::render $snapshot
assert {$::aiden::ui::data(modes_apply_block) eq {Reopen Mode settings to edit.}} {Ready machine left a stale offline explanation}
foreach page $::fixture::pages {::aiden::ui::show $page}
# Host-native alerts must survive a lifecycle poll while the view's private
# page value still names the sheet that launched a native route.
::aiden::ui::render $snapshot
::aiden::ui::show profiles
set ::fixture::current native_alert
::aiden::ui::render [dict replace $snapshot phase active busy 1 stop_available 1]
assert {$::fixture::current eq {native_alert}} {Native alert was replaced by the Aiden poll}
::aiden::ui::render [dict replace $snapshot phase unknown-or-blocked status Sleeping readiness disconnected ready 0 primary_enabled 0 primary_action wait stop_available 0 busy 0 editable 0]
assert {![::aiden::ui::active]} {Sleeping preparation was shown as an active operation}
assert {![::aiden::ui::commit_allowed]} {Offline preparation allowed an apply action}
assert {[dui item get aiden_profiles aiden_profiles_use*] eq {}} {Fixture incorrectly expanded native tag wildcards}
::aiden::ui::show profiles
foreach tag {aiden_profiles_use aiden_profiles_use-btn aiden_profiles_use-out aiden_profiles_use-lbl} {
    assert {[::fixture::state aiden_profiles $tag] eq {disabled}} "Offline profile control part is active: $tag"
    assert {[::fixture::state aiden_profiles $tag 1] eq {disabled}} "Offline profile control part will re-enable on entry: $tag"
}
set action_count [llength $::fixture::actions]
assert {![::fixture::tap aiden_profiles aiden_profiles_use]} {Disabled native profile control accepted a tap}
assert {[llength $::fixture::actions]==$action_count} {Disabled native profile control dispatched an action}
foreach {page tag} {aiden_recipe aiden_recipe_apply aiden_modes aiden_modes_apply aiden_workflow aiden_workflow_use} {
    foreach family_tag $::aiden::ui::control_tags($page,$tag) {
        assert {[::fixture::state $page $family_tag 1] eq {disabled}} "Offline sheet control part will re-enable on entry: $page,$family_tag"
    }
}
foreach page $::aiden::ui::pages {
    set dot [lindex [dui item get $page ${page}_dot] 0]
    if {$page in {aiden_profiles aiden_utilities aiden_graph}} {
        assert {$dot eq {}} "Wide sheet shows an unlabeled status dot: $page"
    } else {
        assert {[dict get $::fixture::options $dot -fill] eq $::aiden::ui::palette(muted)} "Sheet readiness dot disagrees with offline state: $page"
    }
}
::aiden::ui::render $snapshot
::aiden::ui::show profiles
foreach tag {aiden_profiles_use aiden_profiles_use-btn aiden_profiles_use-out aiden_profiles_use-lbl} {
    assert {[::fixture::state aiden_profiles $tag] eq {normal}} "Ready profile control part failed to re-enable: $tag"
}
assert {[::fixture::tap aiden_profiles aiden_profiles_use]} {Enabled native profile control failed to dispatch}
assert {[lindex $::fixture::actions end] eq {profile_apply two}} {Ready profile control dispatched an incorrect stable ID}
::aiden::ui::set_reduced_motion 0
::aiden::ui::show recipe
assert {$::aiden::ui::motion_after ne {}} {Sheet entry motion was not scheduled}
::aiden::ui::dispatch primary
assert {[lindex $::fixture::actions end] eq {primary}} {Motion delayed primary dispatch}
::aiden::ui::set_reduced_motion 1
assert {$::aiden::ui::motion_after eq {}} {Reduced motion did not cancel pending frames}
::aiden::ui::set_context aiden_home [dict create graph_expanded 1]
assert {$::aiden::ui::current_page eq {aiden_graph}} {Graph detail action was inert}
set native_profile [dict create settings_profile_type settings_2a preinfusion_time 20 espresso_hold_time 16 espresso_decline_time 30 preinfusion_stop_pressure 4 espresso_pressure 6 pressure_end 4 preinfusion_flow_rate 8]
set preview [::aiden::ui::profile_graph [dict create profile $native_profile]]
assert {[lindex [dict get $preview elapsed] end]==66} {Configured stage time limits were invented}
assert {[dict get $preview flow] eq {8 8 {} {} {}}} {Unspecified preview flow was replaced with zero}
set ghc_pages {ghc_espresso ghc_steam ghc_flush ghc_hotwater}
foreach page $ghc_pages {dui page add $page}
assert {[::aiden::ui::mount_pending_stop]==4} {Native GHC Stop overlays did not mount}
assert {[::aiden::ui::mount_pending_stop]==4} {Native GHC Stop overlays were not idempotent}
set action_count [llength $::fixture::actions]
foreach page $ghc_pages {
    dui page show $page
    assert {[::fixture::tap $page aiden_pending_stop_hit]} "Cannot tap native Stop on $page"
}
assert {[lrange $::fixture::actions $action_count end] eq {stop stop stop stop}} {A native GHC overlay did not dispatch explicit Stop}
::aiden::ui::render $snapshot
::aiden::ui::show profiles
set ::fixture::hidden_render_calls 0
proc ::fixture::count_hidden_render {args} {incr ::fixture::hidden_render_calls}
foreach api {::aiden::ui::render_home_layout ::aiden::ui::set_graph} {
    trace add execution $api enter ::fixture::count_hidden_render
}
for {set i 0} {$i < 10} {incr i} {::aiden::ui::render $snapshot}
assert {$::fixture::hidden_render_calls == 0} {Profile browsing redrew hidden operating graphs/layout}
::aiden::ui::render [dict replace $snapshot phase active busy 1 stop_available 1]
assert {$::aiden::ui::current_page eq {aiden_home}} {Render optimization hid a newly active operation}
assert {$::fixture::hidden_render_calls > 0} {Active operation did not refresh its operating screen}
foreach api {::aiden::ui::render_home_layout ::aiden::ui::set_graph} {
    trace remove execution $api enter ::fixture::count_hidden_render
}
::aiden::ui::render $snapshot
::aiden::ui::show profiles
::aiden::ui::search_layout 1
assert {[::fixture::state aiden_profiles aiden_search_done] eq {normal}} {Keyboard-safe Done control is not visible}
assert {[::fixture::state aiden_profiles aiden_preview_title] eq {hidden}} {Preview collides with keyboard-safe search controls}
set list_id [lindex [dui item get aiden_profiles aiden_profile_list] 0]
assert {[dict get $::fixture::canvas_options($list_id) -height] == 157.5} {Search results do not fit above the tested keyboard}
::aiden::ui::search_layout 0
assert {[dict get $::fixture::canvas_options($list_id) -height] == 495} {Search list height did not restore}
assert {[::fixture::state aiden_profiles aiden_preview_title] eq {normal}} {Preview did not restore after search}
set ::aiden::ui::query unlikely_no_profile_matches_this_text
::aiden::ui::render_catalog
assert {$::aiden::ui::selected_id eq {}} {Empty filter retained a stale selected profile}
assert {$::aiden::ui::data(preview_title) eq {No profile selected}} {Empty filter retained a stale preview}
assert {[::fixture::state aiden_profiles aiden_profiles_use] eq {disabled}} {Empty filter permits Apply}
set action_count [llength $::fixture::actions]
::aiden::ui::commit_profile
assert {[llength $::fixture::actions] == $action_count} {Empty selection dispatched a profile application}
::aiden::ui::set_mode_settings water [dict create fields [list [dict create key water_volume value 50 unit {} units [list {}] available 0]] values [dict create water_volume 50]]
assert {$::aiden::ui::data(mode_field_0_value) eq {Unavailable}} {Unknown water unit exposed an internal placeholder or guessed a unit}
# Exercise actual fit_font control flow with deterministic pixel metrics.
rename ::aiden::ui::font ::aiden::ui::fixture_saved_font
proc ::aiden::ui::font {size args} {return $size}
proc ::font {method font args} {
    if {$method eq {measure}} {return [expr {[string length [lindex $args 0]]*$font}]}
    return $font
}
set fitted [::aiden::ui::fit_font abcdefghijklmnopqrst 100 50 20 8]
assert {$fitted < 20} {An unbroken title incorrectly fits on one line}
rename ::font {}
rename ::aiden::ui::font {}
rename ::aiden::ui::fixture_saved_font ::aiden::ui::font

# These callbacks can arrive after filtering or a native operation takes the
# screen. Exercise the actual press/move/release and page transitions, rather
# than calling the selected-profile dispatcher directly.
set ::fixture::gesture_catalog [list \
    [dict create id one title First available 1 current 1 favorite 0] \
    [dict create id two title Second available 1 current 0 favorite 1]]
proc ::fixture::reset_profiles {} {
    ::aiden::ui::render $::snapshot
    ::aiden::ui::show profiles
    ::aiden::ui::search_layout 0
    set ::aiden::ui::query {}
    ::aiden::ui::filter_favorites 0
    ::aiden::ui::set_catalog $::fixture::gesture_catalog
}
proc ::fixture::regression {name script} {
    incr ::fixture::regression_cases
    if {[catch {uplevel #0 $script} problem]} {
        lappend ::fixture::regression_failures "$name: $problem"
    }
}
::fixture::regression search-takeover {
    ::fixture::reset_profiles
    ::aiden::ui::search_layout 1
    set action_count [llength $::fixture::actions]
    ::aiden::ui::render [dict replace $snapshot phase active busy 1 stop_available 1]
    assert {$::aiden::ui::current_page eq {aiden_home}} {Active takeover did not reach Home}
    assert {!$::aiden::ui::search_focused} {Active takeover retained search focus}
    ::aiden::ui::render $snapshot
    ::aiden::ui::show profiles
    assert {[dict get $::fixture::canvas_options($list_id) -height] == 495} {Reopened search retained the shortened list}
    assert {[::fixture::state aiden_profiles aiden_preview_title] eq {normal}} {Reopened search hid its preview}
    assert {[::fixture::state aiden_profiles aiden_search_done] eq {hidden}} {Reopened search retained keyboard actions}
    assert {[llength $::fixture::actions] == $action_count} {Search takeover dispatched a profile change}
}
::fixture::regression search-native-warning {
    ::fixture::reset_profiles
    ::aiden::ui::search_layout 1
    set ::fixture::current native_alert
    ::aiden::ui::render [dict replace $snapshot phase active busy 1 stop_available 1]
    assert {$::fixture::current eq {native_alert}} {Search cleanup replaced a native warning}
    assert {!$::aiden::ui::search_focused} {Native warning retained hidden search focus}
    ::aiden::ui::render $snapshot
    ::aiden::ui::show profiles
    assert {[dict get $::fixture::canvas_options($list_id) -height] == 495} {Return from warning retained the shortened list}
}
::fixture::regression ordinary-profile-tap-and-drag {
    ::fixture::reset_profiles
    for {set i 0} {$i < 10} {incr i} {
        set action_count [llength $::fixture::actions]
        ::aiden::ui::touch_begin 10 20
        ::aiden::ui::touch_end 12 23
        assert {[llength $::fixture::actions] == $action_count + 1} {A normal tap did not select exactly once}
        assert {[lindex $::fixture::actions end] eq {profile_select one}} {A normal tap selected the wrong identity}
        set action_count [llength $::fixture::actions]
        set scroll_count [llength $::fixture::scroll_calls]
        ::aiden::ui::touch_begin 10 20
        ::aiden::ui::touch_move 10 60
        ::aiden::ui::touch_end 10 60
        assert {[llength $::fixture::scroll_calls] == $scroll_count + 1} {A drag did not scroll}
        assert {[llength $::fixture::actions] == $action_count} {A drag selected a profile}
    }
}
foreach change {filter catalog} {
    ::fixture::regression gesture-$change-change {
        ::fixture::reset_profiles
        ::aiden::ui::touch_begin 10 20
        if {$change eq {filter}} {
            ::aiden::ui::filter_favorites 1
        } else {
            ::aiden::ui::set_catalog [lreverse $::fixture::gesture_catalog]
        }
        set action_count [llength $::fixture::actions]
        ::aiden::ui::touch_end 10 20
        assert {[llength $::fixture::actions] == $action_count} {Release selected a replacement catalog row}
    }
}
::fixture::regression gesture-page-change {
    ::fixture::reset_profiles
    ::aiden::ui::touch_begin 10 20
    ::aiden::ui::show home
    ::aiden::ui::show profiles
    set action_count [llength $::fixture::actions]
    ::aiden::ui::touch_end 10 20
    assert {[llength $::fixture::actions] == $action_count} {Release from an earlier visit selected a profile}
}
::fixture::regression gesture-native-warning-release {
    ::fixture::reset_profiles
    ::aiden::ui::touch_begin 10 20
    set ::fixture::current native_alert
    set action_count [llength $::fixture::actions]
    ::aiden::ui::touch_end 10 20
    assert {[llength $::fixture::actions] == $action_count} {Hidden profile view accepted a release}
    assert {$::fixture::current eq {native_alert}} {Hidden profile gesture replaced a native warning}
}
::fixture::regression gesture-native-warning-move-and-press {
    ::fixture::reset_profiles
    ::aiden::ui::touch_begin 10 20
    set ::fixture::current native_alert
    set scroll_count [llength $::fixture::scroll_calls]
    ::aiden::ui::touch_move 10 60
    assert {[llength $::fixture::scroll_calls] == $scroll_count} {Hidden profile view accepted a drag}
    set action_count [llength $::fixture::actions]
    ::aiden::ui::touch_begin 10 20
    ::aiden::ui::touch_end 10 20
    assert {[llength $::fixture::actions] == $action_count} {Hidden profile view accepted a new tap}
}
foreach destination {home native_alert} {
    ::fixture::regression mode-late-callbacks-$destination {
        ::aiden::ui::render $snapshot
        ::aiden::ui::set_mode_settings steam [dict create title Steam values [dict create steam_flow 70] fields [list [lindex $fields 0]] editable 1]
        ::aiden::ui::show modes
        ::aiden::ui::step_mode 0 1
        assert {[dict get $::aiden::ui::mode_draft steam_flow] == 80} {Visible mode edit did not work}
        ::aiden::ui::commit_mode
        assert {[lrange [lindex $::fixture::actions end] 0 1] eq {mode_apply steam}} {Visible mode Apply did not work}
        if {$destination eq {home}} {::aiden::ui::show home} else {set ::fixture::current native_alert}
        set action_count [llength $::fixture::actions]
        set before $::aiden::ui::mode_draft
        ::aiden::ui::step_mode 0 1
        ::aiden::ui::commit_mode
        assert {[llength $::fixture::actions] == $action_count} {Hidden mode view dispatched an edit or Apply}
        assert {$::aiden::ui::mode_draft eq $before} {Hidden mode view changed its draft}
    }
}
::aiden::ui::render $snapshot
::aiden::ui::show home
assert {$::fixture::regression_failures eq {}} "Interaction regressions: $::fixture::regression_failures"
puts "PASS: 9 pages, $items_before native items, [dict size $::fixture::commands] controls; existing view checks plus $::fixture::regression_cases interrupted-search/gesture/mode cases and 10 repeated tap/drag cycles."

}
