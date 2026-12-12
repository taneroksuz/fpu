# Implements fpga/rtl/top.sv for the Terasic DE23-Lite and reports the resources
# and the timing of the core.
#
#   quartus_sh -t synthesis.tcl <build directory> [variant ...]
package require ::quartus::project
package require ::quartus::flow
package require ::quartus::report

set device A3CZ135BB18AE7S

set tooldir [file dirname [file normalize [info script]]]
set basedir [file dirname [file dirname $tooldir]]
source [file join $basedir fpga config.tcl]
set period [format %.3f [expr {1000.0 / $clock}]]

set arguments $quartus(args)
set build [file normalize [lindex $arguments 0]]
if {[llength $arguments] > 1} {
    set variants [lrange $arguments 1 end]
}

# value of a report table, selected by the start of the row and column names
proc panel_value {panel row column} {
    set id [get_report_panel_id $panel]
    set columns [get_report_panel_row -id $id -row 0]
    set col [lsearch -glob $columns $column]
    for {set i 1} {$i < [get_number_of_rows -id $id]} {incr i} {
        set cells [get_report_panel_row -id $id -row $i]
        if {[string match $row [string trim [lindex $cells 0]]]} {
            # "total (without submodules)"
            return [lindex [lindex $cells $col] 0]
        }
    }
    error "no row $row in $panel"
}

set summary {}
foreach variant $variants {
    set dir [file join $build $variant]
    file mkdir $dir
    cd $dir

    set fh [open top.sdc w]
    puts $fh "create_clock -name clk -period $period \[get_ports clk\]"
    puts $fh "derive_clock_uncertainty"
    close $fh

    project_new top -overwrite
    set_global_assignment -name FAMILY "Agilex 3"
    set_global_assignment -name DEVICE $device
    set_global_assignment -name TOP_LEVEL_ENTITY top
    set_global_assignment -name NUM_PARALLEL_PROCESSORS ALL
    set_global_assignment -name SDC_FILE top.sdc
    foreach file $sources {
        set_global_assignment -name SYSTEMVERILOG_FILE [file join $basedir $file]
    }
    set_parameter -name VARIANT $variant
    export_assignments

    foreach tool {syn fit sta} {
        execute_module -tool $tool
    }

    load_report
    set entities "Fitter||Place Stage||Fitter Resource Utilization by Entity"
    set row [list $variant]
    foreach column {"ALMs needed*" "Combinational ALUTs*" "Dedicated Logic Registers*" "M20Ks*" "DSP Blocks needed*"} {
        lappend row [expr {round([panel_value $entities "|core|*" $column])}]
    }
    lappend row [panel_value "Timing Analyzer||Setup Summary" clk Slack]
    lappend summary $row
    unload_report
    project_close
}

set format "%-8s %8s %8s %10s %6s %6s %10s"
set lines [list "$device, $clock MHz, resources of the core after place and route"]
lappend lines [format $format variant ALMs ALUTs registers M20K DSP "slack/ns"]
foreach row $summary {
    lappend lines [format $format {*}$row]
}
set fh [open [file join $build summary.txt] w]
puts $fh [join $lines "\n"]
close $fh
puts "\n[join $lines "\n"]"
