# FPU Single and Double Precision

A floating point unit for single and double precision that conforms to the IEEE 754-2008 standard. It is available as two equivalent implementations in **SystemVerilog** and **VHDL** and is verified against Berkeley TestFloat with Verilator and NVC.

## FEATURES

- **Operations:** fused multiply add (fmadd, fmsub, fnmadd, fnmsub), addition, subtraction, multiplication, division, square root, comparison, minimum and maximum, sign injection, classification, moves and conversions between integer, single and double formats.
- **Rounding:** all five IEEE 754 rounding modes (RNE, RTZ, RDN, RUP, RMM).
- **Exceptions:** all five exception flags (NV, DZ, OF, UF, NX).
- **Subnormal numbers:** handled without extra pipeline stages, because every operand is normalized into a pseudo extended format (see **DESIGN**).
- **NaN:** every generated NaN has the canonical form, `0x7FC00000` for single and `0x7FF8000000000000` for double precision. The testbenches take this into account when they compare results with TestFloat.
- **Pipeline:** all operations except division and square root are pipelined. Division and square root are iterative (see **LATENCY**).

## UNITS

| Unit | Function |
| :--- | :------- |
| `fp_unit` | top level, connects all units below |
| `fp_exe` | decodes **op**, starts the selected unit and selects result and flags |
| `fp_ext` | extends the operands to the pseudo extended format and classifies them |
| `fp_fma` | fused multiply add, addition, subtraction and multiplication, pipelined |
| `fp_fdiv` | division and square root, iterative |
| `fp_mac` | fixed point multiply accumulate, used by `fp_fdiv` |
| `fp_cvt` | conversions between integer and floating point |
| `fp_cmp` | comparison LE, LT and EQ |
| `fp_max` | minimum and maximum |
| `fp_sgnj` | sign injection J, JN and JX |
| `fp_rnd` | rounding, packing and exception flags of the arithmetic results |
| `lzc_4 … lzc_256` | leading zero counters for normalization |
| `fp_wire`, `lzc_wire` | data types of the ports |
| `fp_lib`, `fp_func`, `lzc_lib` | component declarations and functions, VHDL only |

### DIVISION AND SQUARE ROOT

`fp_fdiv` computes division and square root on the same datapath with different algorithms. Its parameter (generic in VHDL) **PERFORMANCE** selects the algorithm:

| PERFORMANCE | Algorithm | Speed | Area |
| :---------: | :-------- | :---- | :--- |
| `0` (default) | fixed point iteration, one result bit per clock cycle | slow | small, no multiplier |
| `1` | functional iteration with table based start value | fast | uses the multiplier of `fp_mac` |

## DESIGN

Single and double precision share one datapath. `fp_ext` converts both formats to a pseudo extended format with a 12 bit exponent and a 52 bit mantissa. The wider exponent represents every subnormal number as a normalized number, so the pipeline needs no extra logic for subnormal numbers and the design needs few resources. The disadvantage is that the unit cannot process several single precision values in parallel (SIMD).

| Format | Sign | Exponent | Mantissa |
| :----- | :--: | :------: | :------: |
| single | 1    | 8        | 23       |
| double | 1    | 11       | 52       |
| pseudo | 1    | 12       | 52       |

## LATENCY

All latencies are in clock cycles.

| Operation | Single | Double |
| :-------- | :----: | :----: |
| comparison, minimum and maximum, conversion | 1 | 1 |
| addition, subtraction, multiplication, fused multiply add | 3 | 3 |
| division, PERFORMANCE `0` | 29 | 58 |
| square root, PERFORMANCE `0` | 28 | 57 |
| division, PERFORMANCE `1` | 14 | 14 |
| square root, PERFORMANCE `1` | 17 | 17 |

## FPGA RESOURCES

Resources of `fp_unit` alone after place and route of the SystemVerilog implementation with a clock constraint of 25 MHz, which both values of **PERFORMANCE** meet on both boards.

### DIGILENT NEXYS 4

Xilinx Artix-7 xc7a100tcsg324-1, Vivado 2026.1:

| Resource | PERFORMANCE `0` | PERFORMANCE `1` | Device |
| :------- | --------------: | --------------: | -----: |
| LUTs | 7,952 | 9,317 | 63,400 |
| Registers (FFs) | 721 | 1,525 | 126,800 |
| Slices | 2,188 | 2,635 | 15,850 |
| Block RAM (36 Kb tiles) | 0 | 0 | 135 |
| DSP48E1 | 9 | 18 | 240 |
| Worst setup slack | 0.233 ns | 1.006 ns | – |

### TERASIC DE23-LITE

Altera Agilex 3 A3CZ135BB18AE7S, Quartus Prime Pro 26.3:

| Resource | PERFORMANCE `0` | PERFORMANCE `1` | Device |
| :------- | --------------: | --------------: | -----: |
| ALMs | 4,594 | 5,067 | 45,800 |
| ALUTs | 7,887 | 8,666 | – |
| Registers | 802 | 1,717 | – |
| M20K blocks | 0 | 0 | 353 |
| DSP blocks | 4 | 8 | 184 |
| Worst setup slack | 17.094 ns | 15.861 ns | – |

An ALM holds up to two ALUTs and four registers, so ALMs and Xilinx LUTs cannot be compared directly. The DSP blocks of the two devices also differ in size. Quartus duplicates registers, its count is therefore higher than the one of Vivado.

### REPRODUCING THE RESULTS

The argument after the tool is the value of **PERFORMANCE**, both are built when it is missing. On Linux or in the bash of WSL:

```console
fpga/run.sh vivado
fpga/run.sh quartus 0
```

In Windows PowerShell:

```powershell
.\fpga\run.ps1 vivado
.\fpga\run.ps1 quartus 0
```

Vivado or Quartus has to be on `PATH`; the environment variables `VIVADO` and `QUARTUS_SH` override the commands. On WSL, `run.sh` uses the Windows installation when there is no Linux one. If PowerShell refuses to run scripts, use `powershell -ExecutionPolicy Bypass -File fpga\run.ps1 vivado`.

The table is printed at the end and written with the reports to **build/fpga/&lt;tool&gt;**, or to `FPGA_BUILD` when it is set. The Windows tools cannot keep their projects on the WSL share, so for a checkout there they go to `%LOCALAPPDATA%\fpu\fpga\<tool>`.

The unit has more ports than the packages of the boards have pins. Therefore `fpga/rtl/top.sv` shifts the operands in and the result out serially; its registers are not part of the tables. The flow measures the unit and has no pin assignments, it does not write a bitstream.

## INTERFACE

![fp_unit](image/fp_unit.svg)

### PORTS

| Port                      | Direction | Width | Description                                                |
| :------------------------ | :-------: | :---: | :--------------------------------------------------------- |
| `reset`                   | in        | 1     | reset, active low                                          |
| `clock`                   | in        | 1     | clock                                                      |
| `clear`                   | in        | 1     | `1` aborts the running operation and clears the outputs    |
| `fp_unit_i.fp_exe_i.data1` | in       | 64    | first operand                                              |
| `fp_unit_i.fp_exe_i.data2` | in       | 64    | second operand                                             |
| `fp_unit_i.fp_exe_i.data3` | in       | 64    | third operand, only for fused multiply add                 |
| `fp_unit_i.fp_exe_i.op`   | in        | 20    | operation, one bit per operation, see **OPERATIONS**   |
| `fp_unit_i.fp_exe_i.fmt`  | in        | 2     | format: `00` single, `01` double                           |
| `fp_unit_i.fp_exe_i.rm`   | in        | 3     | rounding mode or function select, see **ENCODINGS**        |
| `fp_unit_i.fp_exe_i.enable` | in      | 1     | `1` starts the operation                                   |
| `fp_unit_o.fp_exe_o.result` | out     | 64    | result                                                     |
| `fp_unit_o.fp_exe_o.flags` | out      | 5     | exception flags, see **ENCODINGS**                         |
| `fp_unit_o.fp_exe_o.ready` | out      | 1     | `1` when **result** and **flags** are valid                |

### OPERATIONS

Exactly one operation bit of **op** is set at a time; **op.fcvt_op** only selects the type of a conversion.

| op           | Result                         | rm                               |
| :----------- | :----------------------------- | :------------------------------- |
| `fmadd`      | $(data1 \times data2) + data3$  | rounding mode                    |
| `fmsub`      | $(data1 \times data2) - data3$  | rounding mode                    |
| `fnmsub`     | $-(data1 \times data2) + data3$ | rounding mode                    |
| `fnmadd`     | $-(data1 \times data2) - data3$ | rounding mode                    |
| `fadd`       | $data1 + data2$                | rounding mode                    |
| `fsub`       | $data1 - data2$                | rounding mode                    |
| `fmul`       | $data1 \times data2$           | rounding mode                    |
| `fdiv`       | $data1 / data2$                | rounding mode                    |
| `fsqrt`      | $\sqrt{data1}$                | rounding mode                    |
| `fsgnj`      | sign injection of data1, data2 | `000` J, `001` JN, `010` JX      |
| `fcmp`       | comparison data1, data2: 1 or 0 | `000` LE, `001` LT, `010` EQ    |
| `fmax`       | minimum or maximum of data1, data2 | `000` MIN, `001` MAX         |
| `fclass`     | class of data1, see **ENCODINGS** | –                             |
| `fmv_f2i`    | data1, bits unchanged          | –                                |
| `fmv_i2f`    | data1, bits unchanged          | –                                |
| `fcvt_f2f`   | conversion between float formats, see **CONVERSIONS** | rounding mode |
| `fcvt_i2f`   | conversion from integer, see **CONVERSIONS** | rounding mode      |
| `fcvt_f2i`   | conversion to integer, see **CONVERSIONS**   | rounding mode      |

### CONVERSIONS

The conversion is selected by **op.fcvt_op** together with **fmt**.

| op.fcvt_op | `fcvt_f2i` fmt `00` | `fcvt_f2i` fmt `01` | `fcvt_i2f` fmt `00` | `fcvt_i2f` fmt `01` |
| :--------: | :------------------ | :------------------ | :------------------ | :------------------ |
| `00`       | float → int32       | double → int32      | int32 → float       | int32 → double      |
| `01`       | float → uint32      | double → uint32     | uint32 → float      | uint32 → double     |
| `10`       | float → int64       | double → int64      | int64 → float       | int64 → double      |
| `11`       | float → uint64      | double → uint64     | uint64 → float      | uint64 → double     |

| op.fcvt_op | `fcvt_f2f` fmt `00` | `fcvt_f2f` fmt `01` |
| :--------: | :------------------ | :------------------ |
| `00`       | –                   | float → double      |
| `01`       | double → float      | –                   |

### ENCODINGS

| rm    | Rounding mode                             |
| :---: | :---------------------------------------- |
| `000` | RNE, round to nearest, ties to even       |
| `001` | RTZ, round towards zero                   |
| `010` | RDN, round down towards −∞                |
| `011` | RUP, round up towards +∞                  |
| `100` | RMM, round to nearest, ties to max magnitude |

| flags bit | 4  | 3  | 2  | 1  | 0  |
| :-------- | :-: | :-: | :-: | :-: | :-: |
| flag      | NV, invalid operation | DZ, divide by zero | OF, overflow | UF, underflow | NX, inexact |

| fclass bit | 0  | 1  | 2  | 3  | 4  | 5  | 6  | 7  | 8  | 9  |
| :--------- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: |
| class      | −∞ | −normal | −subnormal | −0 | +0 | +subnormal | +normal | +∞ | signaling nan | quiet nan |

## DIRECTORY STRUCTURE

| Directory   | Content                                                     |
| ----------- | ----------------------------------------------------------- |
| **rtl**     | design files in **verilog** and **vhdl**                    |
| **tb**      | testbenches in **verilog** and **vhdl**                     |
| **scripts** | installation scripts of the tools and python models         |
| **fpga**    | implementation for Nexys 4 (Vivado) and DE23-Lite (Quartus) |
| **image**   | inputs and outputs of the unit                              |
| **build**   | generated files, created by `make` and ignored by git       |

## TOOLS

The installation scripts of necessary tools are located in directory **scripts**. These scripts need **root** permission in order to install packages and tools for simulation, formatting and testcase generation.

```console
make tool
```

## GENERATE

To generate test cases with testfloat you could use following command. The test cases are located in **build/tests**.

```console
make tests
```

## SIMULATION

The simulation targets generate missing test cases automatically. Each simulation runs in its own directory **build/sim/&lt;target&gt;**, which also holds the log **sim.log**. A simulation exits with an error if any test case fails.

| Target            | Testbench     | Operations                                    |
| ----------------- | ------------- | --------------------------------------------- |
| `verilog-float`   | test_float    | compare, conversions                          |
| `verilog-float-p` | test_float_p  | fused multiply add, addition, subtraction, multiplication |
| `verilog-float-s` | test_float_s  | division, square root                         |
| `vhdl-float`      | test_float    | compare, conversions                          |
| `vhdl-float-p`    | test_float_p  | fused multiply add, addition, subtraction, multiplication |
| `vhdl-float-s`    | test_float_s  | division, square root                         |
| `verilog`         | all three     | all SystemVerilog simulations                 |
| `vhdl`            | all three     | all VHDL simulations                          |
| `check`           | all six       | all simulations                               |

Some example executions look like as follows:

```console
make verilog
make vhdl
make vhdl-float-s
make -j check
```

## FORMAT

To format the design files in place you could run following commands:

```console
make format-verilog
make format-vhdl
make format
```

## OPTIONS

| Variable      | Default       | Description                  |
| ------------- | ------------- | ---------------------------- |
| **BUILD**     | build         | directory of generated files |
| **V**         | 0             | 1 shows the full commands    |
| **NVC**       | nvc           | VHDL simulator               |
| **VERILATOR** | verilator     | SystemVerilog simulator      |
| **TESTFLOAT** | testfloat_gen | test case generator          |
| **VERIBLE**   | verible       | SystemVerilog formatter      |
| **VSG**       | vsg           | VHDL formatter               |

`make clean` removes **build** and `make help` lists all targets.

## SINGLE PRECISION

[Link for floating point unit with only single precision format.](https://github.com/taneroksuz/fpu-sp.git)
