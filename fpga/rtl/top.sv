// Registers around the core for the FPGA measurements. The ports of the core
// are wider than the packages of the boards, so the inputs are shifted in and
// the result is shifted out serially. All paths of the core start and end at a
// register, which makes its timing measurable.
import fp_wire::*;

module top #(
    parameter integer VARIANT = 0
) (
    input  logic clk,
    input  logic rst,
    input  logic clear,
    input  logic enable,
    input  logic shift,
    input  logic serial_in,
    output logic serial_out,
    output logic ready
);
  timeunit 1ns; timeprecision 1ps;

  // all fields except enable, which is the last one
  localparam integer INPUT_BITS = $bits(fp_unit_in_type) - 1;
  // result and flags, without ready
  localparam integer OUTPUT_BITS = $bits(fp_unit_out_type) - 1;

  logic rst_q;
  logic clear_q;
  logic enable_q;
  logic shift_q;
  logic serial_q;
  logic ready_q;

  logic [INPUT_BITS-1:0] operands;
  logic [OUTPUT_BITS-1:0] result;

  fp_unit_in_type core_i;
  fp_unit_out_type core_o;

  assign core_i = {operands, enable_q};

  fp_unit core (
      .reset(rst_q),
      .clock(clk),
      .fp_unit_i(core_i),
      .fp_unit_o(core_o),
      .clear(clear_q)
  );

  defparam core.fp_fdiv_comp.PERFORMANCE = VARIANT;

  always_ff @(posedge clk) begin
    rst_q    <= rst;
    clear_q  <= clear;
    enable_q <= enable;
    shift_q  <= shift;
    serial_q <= serial_in;
    ready_q  <= core_o.fp_exe_o.ready;

    if (shift_q) operands <= {operands[INPUT_BITS-2:0], serial_q};

    if (core_o.fp_exe_o.ready) result <= {core_o.fp_exe_o.result, core_o.fp_exe_o.flags};
    else if (shift_q) result <= {result[OUTPUT_BITS-2:0], 1'b0};
  end

  assign serial_out = result[OUTPUT_BITS-1];
  assign ready = ready_q;

endmodule
