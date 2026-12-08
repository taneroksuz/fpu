SHELL := /bin/bash
.SHELLFLAGS := -eo pipefail -c
.DEFAULT_GOAL := help
.DELETE_ON_ERROR:
MAKEFLAGS += --no-builtin-rules

NVC       ?= nvc
VERILATOR ?= verilator
TESTFLOAT ?= testfloat_gen
VERIBLE   ?= verible
VSG       ?= vsg
V         ?= 0

Q := $(if $(filter 1,$(V)),,@)

ROOT  := $(patsubst %/,%,$(dir $(realpath $(firstword $(MAKEFILE_LIST)))))
BUILD ?= $(ROOT)/build
TESTS := $(BUILD)/tests
SIM   := $(BUILD)/sim

LZC := 4 8 16 32 64 128 256

OPERATION  := f32_mulAdd f32_add f32_sub f32_mul f32_div f32_sqrt \
              f64_mulAdd f64_add f64_sub f64_mul f64_div f64_sqrt \
              f32_to_f64 f64_to_f32 \
              i32_to_f32 ui32_to_f32 i64_to_f32 ui64_to_f32 \
              i32_to_f64 ui32_to_f64 i64_to_f64 ui64_to_f64 \
              f32_to_i32 f32_to_ui32 f32_to_i64 f32_to_ui64 \
              f64_to_i32 f64_to_ui32 f64_to_i64 f64_to_ui64
COMPARISON := f32_le f32_lt f32_eq f64_le f64_lt f64_eq

ROUNDING     := rne rtz rdn rup rmm
MODE_rne     := -rnear_even
MODE_rtz     := -rminMag
MODE_rdn     := -rmin
MODE_rup     := -rmax
MODE_rmm     := -rnear_maxMag

TEST_HEX := $(foreach op,$(OPERATION),$(foreach rm,$(ROUNDING),$(TESTS)/$(op)_$(rm).hex)) \
            $(foreach op,$(COMPARISON),$(TESTS)/$(op).hex)

RTL_VERILOG := $(ROOT)/rtl/verilog
RTL_VHDL    := $(ROOT)/rtl/vhdl
TB_VERILOG  := $(ROOT)/tb/verilog
TB_VHDL     := $(ROOT)/tb/vhdl

FP_VERILOG := wire ext cmp max sgnj cvt fma mac fdiv rnd exe unit
FP_VHDL    := lib ext cmp max sgnj cvt rnd fma mac fdiv exe unit

RTL_VERILOG_FILES := $(RTL_VERILOG)/lzc/lzc_wire.sv \
                     $(foreach n,$(LZC),$(RTL_VERILOG)/lzc/lzc_$(n).sv) \
                     $(foreach n,$(FP_VERILOG),$(RTL_VERILOG)/float/fp_$(n).sv)
RTL_VHDL_FILES    := $(RTL_VHDL)/lzc/lzc_wire.vhd $(RTL_VHDL)/float/fp_wire.vhd $(RTL_VHDL)/float/fp_func.vhd \
                     $(RTL_VHDL)/lzc/lzc_lib.vhd \
                     $(foreach n,$(LZC),$(RTL_VHDL)/lzc/lzc_$(n).vhd) \
                     $(foreach n,$(FP_VHDL),$(RTL_VHDL)/float/fp_$(n).vhd)

TBS := float float_s float_p

VERILOG_FILES := $(RTL_VERILOG_FILES) $(foreach t,$(TBS),$(TB_VERILOG)/test_$(t).sv)
VHDL_FILES    := $(RTL_VHDL_FILES) $(foreach t,$(TBS),$(TB_VHDL)/test_$(t).vhd)

FORMAT_VERILOG := $(RTL_VERILOG_FILES)
FORMAT_VHDL    := $(filter-out %/fp_func.vhd,$(RTL_VHDL_FILES))

NVC_FLAGS       := --std=2008
VERILATOR_FLAGS := --cc --exe --build -j 0 --timing -Wno-UNOPTFLAT

VERILOG_SIMS := $(foreach t,$(TBS),verilog-$(subst _,-,$(t)))
VHDL_SIMS    := $(foreach t,$(TBS),vhdl-$(subst _,-,$(t)))

.PHONY: help tests verilog vhdl check format format-verilog format-vhdl tool clean \
        $(VERILOG_SIMS) $(VHDL_SIMS)

tests: $(TEST_HEX)

verilog: $(VERILOG_SIMS)

vhdl: $(VHDL_SIMS)

check: verilog vhdl

define hex_rule
$(TESTS)/$(1)_$(2).hex:
	@mkdir -p $$(@D)
	@echo 'GEN   $(1) $(2)'
	$(Q)$(TESTFLOAT) $(1) $(MODE_$(2)) -exact > $$@
endef

$(foreach op,$(OPERATION),$(foreach rm,$(ROUNDING),$(eval $(call hex_rule,$(op),$(rm)))))

$(foreach op,$(COMPARISON),$(TESTS)/$(op).hex):
	@mkdir -p $(@D)
	@echo 'GEN   $(basename $(@F))'
	$(Q)$(TESTFLOAT) $(basename $(@F)) -exact > $@

report = if grep -qE 'TEST FAILED|not available' sim.log; then echo "$@: FAILED ($(SIM)/$@/sim.log)"; exit 1; fi; echo "$@: PASSED"

prepare = rm -rf $(SIM)/$@ && mkdir -p $(SIM)/$@ && ln -s $(TESTS)/*.hex $(SIM)/$@/

define verilog_rule
verilog-$(subst _,-,$(1)): $(VERILOG_FILES) $(TB_VERILOG)/test_$(1).cpp $(TEST_HEX)
	@echo 'SIM   $$@'
	$(Q)$$(prepare)
	$(Q)cd $(SIM)/$$@ && \
	$(VERILATOR) $(VERILATOR_FLAGS) --top-module test_$(1) $(VERILOG_FILES) $(TB_VERILOG)/test_$(1).cpp > /dev/null && \
	obj_dir/Vtest_$(1) | tee sim.log && \
	$$(report)
endef

define vhdl_rule
vhdl-$(subst _,-,$(1)): $(VHDL_FILES) $(TEST_HEX)
	@echo 'SIM   $$@'
	$(Q)$$(prepare)
	$(Q)cd $(SIM)/$$@ && \
	$(NVC) $(NVC_FLAGS) -a $(VHDL_FILES) -e test_$(1) -r --ieee-warnings=off-at-0 | tee sim.log && \
	$$(report)
endef

$(foreach t,$(TBS),$(eval $(call verilog_rule,$(t))))
$(foreach t,$(TBS),$(eval $(call vhdl_rule,$(t))))

format: format-verilog format-vhdl

format-verilog:
	$(VERIBLE)-verilog-format --inplace $(FORMAT_VERILOG)

format-vhdl:
	$(VSG) -f $(FORMAT_VHDL) --fix

tool:
	BUILD=$(BUILD) $(ROOT)/scripts/install-nvc.sh
	BUILD=$(BUILD) $(ROOT)/scripts/install-vsg.sh
	BUILD=$(BUILD) $(ROOT)/scripts/install-testfloat.sh
	BUILD=$(BUILD) $(ROOT)/scripts/install-verible.sh
	BUILD=$(BUILD) $(ROOT)/scripts/install-verilator.sh

clean:
	rm -rf $(BUILD)

help:
	@echo 'Targets:'
	@echo '  tests            generate the testfloat test cases'
	@echo '  $(VERILOG_SIMS)'
	@echo '                   one SystemVerilog simulation'
	@echo '  $(VHDL_SIMS)'
	@echo '                   one VHDL simulation'
	@echo '  verilog          all SystemVerilog simulations'
	@echo '  vhdl             all VHDL simulations'
	@echo '  check            all simulations'
	@echo '  format-verilog   format the SystemVerilog sources in place'
	@echo '  format-vhdl      format the VHDL sources in place'
	@echo '  format           both formatters'
	@echo '  tool             install the tools (needs root)'
	@echo '  clean            remove $(BUILD)'
	@echo 'Variables:'
	@echo '  BUILD=$(BUILD) V=$(V)'
	@echo '  NVC=$(NVC) VERILATOR=$(VERILATOR) TESTFLOAT=$(TESTFLOAT) VERIBLE=$(VERIBLE) VSG=$(VSG)'
