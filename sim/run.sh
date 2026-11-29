#!/bin/bash
set -e

if [ -d "${BASEDIR}/sim/work" ]; then
	rm -rf ${BASEDIR}/sim/work
fi

mkdir ${BASEDIR}/sim/work

cd ${BASEDIR}/sim/work

ln -s ${BASEDIR}/tests/test_cases/*.hex ${BASEDIR}/sim/work/.

if [ "${VERILOG}" == "1" ]
then

  start=`date +%s`

  ${VERILATOR} --cc --timing -Wno-UNOPTFLAT -f ${BASEDIR}/sim/files_verilog.f --top-module test_float_s --exe ${BASEDIR}/verilog/tb/test_float_s.cpp 2>&1 > /dev/null
  make -s -j -C obj_dir/ -f Vtest_float_s.mk Vtest_float_s
  ${VERILATOR} --cc --timing -Wno-UNOPTFLAT -f ${BASEDIR}/sim/files_verilog.f --top-module test_float_p --exe ${BASEDIR}/verilog/tb/test_float_p.cpp 2>&1 > /dev/null
  make -s -j -C obj_dir/ -f Vtest_float_p.mk Vtest_float_p
  ${VERILATOR} --cc --timing -Wno-UNOPTFLAT -f ${BASEDIR}/sim/files_verilog.f --top-module test_float --exe ${BASEDIR}/verilog/tb/test_float.cpp 2>&1 > /dev/null
  make -s -j -C obj_dir/ -f Vtest_float.mk Vtest_float
  obj_dir/Vtest_float_s
  obj_dir/Vtest_float_p
  obj_dir/Vtest_float

  end=`date +%s`
  echo Execution time was `expr $end - $start` seconds.

fi

if [ "${VHDL}" == "1" ]
then

  start=`date +%s`

  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/lzc/lzc_wire.vhd

  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_wire.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_func.vhd

  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/lzc/lzc_lib.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/lzc/lzc_4.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/lzc/lzc_8.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/lzc/lzc_16.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/lzc/lzc_32.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/lzc/lzc_64.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/lzc/lzc_128.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/lzc/lzc_256.vhd

  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_lib.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_ext.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_cmp.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_max.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_sgnj.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_cvt.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_rnd.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_fma.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_mac.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_fdiv.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_exe.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/src/float/fp_unit.vhd

  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/tb/test_float.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/tb/test_float_s.vhd
  ${NVC} --std=2008 -a ${BASEDIR}/vhdl/tb/test_float_p.vhd

  ${NVC} --std=2008 -e test_float_s
  ${NVC} --std=2008 -r test_float_s --ieee-warnings=off-at-0
  ${NVC} --std=2008 -e test_float_p
  ${NVC} --std=2008 -r test_float_p --ieee-warnings=off-at-0
  ${NVC} --std=2008 -e test_float
  ${NVC} --std=2008 -r test_float --ieee-warnings=off-at-0

  end=`date +%s`
  echo Execution time was `expr $end - $start` seconds.

fi