# Settings of this project for fpga/vivado/synthesis.tcl and
# fpga/quartus/synthesis.tcl, which are the same in fpu and fpu-sp.

# synthesizable sources, relative to the repository root
set sources {
    rtl/verilog/lzc/lzc_wire.sv
    rtl/verilog/lzc/lzc_4.sv
    rtl/verilog/lzc/lzc_8.sv
    rtl/verilog/lzc/lzc_16.sv
    rtl/verilog/lzc/lzc_32.sv
    rtl/verilog/lzc/lzc_64.sv
    rtl/verilog/lzc/lzc_128.sv
    rtl/verilog/lzc/lzc_256.sv
    rtl/verilog/float/fp_wire.sv
    rtl/verilog/float/fp_ext.sv
    rtl/verilog/float/fp_cmp.sv
    rtl/verilog/float/fp_max.sv
    rtl/verilog/float/fp_sgnj.sv
    rtl/verilog/float/fp_cvt.sv
    rtl/verilog/float/fp_fma.sv
    rtl/verilog/float/fp_mac.sv
    rtl/verilog/float/fp_fdiv.sv
    rtl/verilog/float/fp_rnd.sv
    rtl/verilog/float/fp_exe.sv
    rtl/verilog/float/fp_unit.sv
    fpga/rtl/top.sv
}

# values of the parameter VARIANT of fpga/rtl/top.sv, which is PERFORMANCE of
# fp_fdiv: 0 fixed point iteration, 1 functional iteration
set variants {0 1}

# clock constraint in MHz; a clock far above the limit of the core makes the
# tools duplicate logic and distorts the resources
set clock 25
