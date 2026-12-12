# Implements fpga/rtl/top.sv for the Digilent Nexys 4 and reports the resources
# and the timing of the core.
#
#   vivado -mode batch -source synthesis.tcl -tclargs <build directory> [variant ...]
set part xc7a100tcsg324-1

set tooldir [file dirname [file normalize [info script]]]
set basedir [file dirname [file dirname $tooldir]]
source [file join $basedir fpga config.tcl]
set period [format %.3f [expr {1000.0 / $clock}]]

set build [file normalize [lindex $argv 0]]
if {[llength $argv] > 1} {
    set variants [lrange $argv 1 end]
}

set summary {}
foreach variant $variants {
    set dir [file join $build $variant]
    file mkdir $dir
    cd $dir

    create_project -in_memory -part $part
    foreach file $sources {
        read_verilog -sv [file join $basedir $file]
    }

    synth_design -top top -part $part -generic VARIANT=$variant -flatten_hierarchy none
    create_clock -name clk -period $period [get_ports clk]
    opt_design
    place_design
    route_design

    report_utilization -hierarchical -file utilization_hierarchical.rpt
    report_utilization -cells [get_cells core] -file utilization.rpt
    report_timing_summary -file timing.rpt

    set fh [open utilization.rpt r]
    set report [read $fh]
    close $fh
    set row [list $variant]
    foreach name {"Slice LUTs" "Slice Registers" "Slice" "Block RAM Tile" "DSPs"} {
        if {![regexp -line "^\\| $name\\*? +\\| +(\[0-9.\]+)" $report match value]} {
            set value ?
        }
        lappend row $value
    }
    lappend row [get_property SLACK [get_timing_paths -setup]]
    lappend summary $row
    close_project
}

set format "%-8s %8s %8s %8s %8s %6s %10s"
set lines [list "$part, $clock MHz, resources of the core after place and route"]
lappend lines [format $format variant LUTs FFs slices BRAM DSP "slack/ns"]
foreach row $summary {
    lappend lines [format $format {*}$row]
}
set fh [open [file join $build summary.txt] w]
puts $fh [join $lines "\n"]
close $fh
puts "\n[join $lines "\n"]"
