BUILD := ../../build/informer213/sram-smoke
INPUTS := sram_smoke.v sram_smoke.prj sram_smoke.ucf sram_smoke.xst

.PHONY: check bitstream
check:
	mkdir -p $(BUILD)
	iverilog -g2012 -s sram_smoke_tb -o $(BUILD)/sram_smoke_tb sram_smoke.v sram_smoke_tb.v
	vvp $(BUILD)/sram_smoke_tb
	verilator --lint-only --top-module sram_smoke sram_smoke.v

bitstream:
	mkdir -p $(BUILD)
	cp $(INPUTS) $(BUILD)/
	cd $(BUILD) && xst -ifn sram_smoke.xst
	cd $(BUILD) && ngdbuild -p xc6slx9-2-tqg144 -uc sram_smoke.ucf sram_smoke.ngc sram_smoke.ngd
	cd $(BUILD) && map -p xc6slx9-2-tqg144 -o sram_smoke_map.ncd sram_smoke.ngd sram_smoke.pcf
	cd $(BUILD) && par sram_smoke_map.ncd sram_smoke.ncd sram_smoke.pcf
	cd $(BUILD) && trce -v 10 sram_smoke.ncd sram_smoke.pcf -o sram_smoke.twr
	cd $(BUILD) && bitgen sram_smoke.ncd sram_smoke.bit sram_smoke.pcf

DATA_BUILD := ../../build/informer213/sram-data-test
DATA_TOP := sram_data_jtag
DATA_INPUTS := sram_data_test.v $(DATA_TOP).v $(DATA_TOP).prj $(DATA_TOP).xst

.PHONY: data-bitstream data-check
data-bitstream:
	mkdir -p $(DATA_BUILD)
	cp $(DATA_INPUTS) $(DATA_BUILD)/
	sed 's/"passed"/"led"/' sram_smoke.ucf > $(DATA_BUILD)/$(DATA_TOP).ucf
	cd $(DATA_BUILD) && xst -ifn $(DATA_TOP).xst -ofn $(DATA_TOP).syr
	cd $(DATA_BUILD) && ngdbuild -p xc6slx9-2-tqg144 -uc $(DATA_TOP).ucf $(DATA_TOP).ngc $(DATA_TOP).ngd
	cd $(DATA_BUILD) && map -w -p xc6slx9-2-tqg144 -o $(DATA_TOP)_map.ncd $(DATA_TOP).ngd $(DATA_TOP).pcf
	cd $(DATA_BUILD) && par -w $(DATA_TOP)_map.ncd $(DATA_TOP).ncd $(DATA_TOP).pcf
	cd $(DATA_BUILD) && trce -v 10 $(DATA_TOP).ncd $(DATA_TOP).pcf -o $(DATA_TOP).twr
	cd $(DATA_BUILD) && bitgen -w $(DATA_TOP).ncd $(DATA_TOP).bit $(DATA_TOP).pcf

data-check:
	mkdir -p $(DATA_BUILD)
	iverilog -g2012 -Wall -Wno-timescale -s sram_data_test_tb -o $(DATA_BUILD)/data_tb sram_data_test.v sram_data_test_tb.v
	vvp $(DATA_BUILD)/data_tb

SCOPE_BUILD := ../../build/informer213/sram-scope

.PHONY: scope-bitstream scope-check
scope-bitstream:
	mkdir -p $(SCOPE_BUILD)
	cp sram_scope.v $(SCOPE_BUILD)/
	sed -e 's/"reset_n"/"trigger"/; /"trigger"/s/ | PULLUP//' \
	    -e 's/"passed"/"match_pulse"/; s/"failed"/"mismatch_pulse"/' \
	    sram_smoke.ucf > $(SCOPE_BUILD)/sram_scope.ucf
	printf '%s\n' 'verilog work sram_scope.v' > $(SCOPE_BUILD)/sram_scope.prj
	printf '%s\n' run '-ifn sram_scope.prj' '-ifmt mixed' '-top sram_scope' \
	    '-ofn sram_scope.ngc' '-ofmt NGC' '-p xc6slx9-2-tqg144' > $(SCOPE_BUILD)/sram_scope.xst
	cd $(SCOPE_BUILD) && xst -ifn sram_scope.xst -ofn sram_scope.syr
	cd $(SCOPE_BUILD) && ngdbuild -p xc6slx9-2-tqg144 -uc sram_scope.ucf sram_scope.ngc sram_scope.ngd
	cd $(SCOPE_BUILD) && map -w -p xc6slx9-2-tqg144 -o sram_scope_map.ncd sram_scope.ngd sram_scope.pcf
	cd $(SCOPE_BUILD) && par -w sram_scope_map.ncd sram_scope.ncd sram_scope.pcf
	cd $(SCOPE_BUILD) && trce -v 10 sram_scope.ncd sram_scope.pcf -o sram_scope.twr
	cd $(SCOPE_BUILD) && bitgen -w -g StartupClk:CCLK sram_scope.ncd sram_scope.bit sram_scope.pcf

scope-check:
	mkdir -p $(SCOPE_BUILD)
	iverilog -g2012 -Wall -Wno-timescale -s sram_scope_tb -o $(SCOPE_BUILD)/scope_tb sram_scope.v sram_scope_tb.v
	vvp $(SCOPE_BUILD)/scope_tb

SMI_BUILD := ../../build/informer213/smi-sram
.PHONY: smi-check smi-bitstream smi-prepare
smi-check:
	mkdir -p $(SMI_BUILD)
	iverilog -g2012 -Wall -Wno-timescale -s smi_sram_tb -o $(SMI_BUILD)/smi_tb smi_sram.v smi_sram_tb.v
	vvp $(SMI_BUILD)/smi_tb

smi-prepare:
	mkdir -p $(SMI_BUILD)
	cp smi_sram.v $(SMI_BUILD)/
	grep '^NET "sram_' sram_smoke.ucf > $(SMI_BUILD)/smi_sram.ucf
	cat smi_sram.ucf >> $(SMI_BUILD)/smi_sram.ucf
	printf '%s\n' 'verilog work smi_sram.v' > $(SMI_BUILD)/smi_sram.prj
	printf '%s\n' run '-ifn smi_sram.prj' '-ifmt mixed' '-top smi_sram' \
	    '-ofn smi_sram.ngc' '-ofmt NGC' '-p xc6slx9-2-tqg144' > $(SMI_BUILD)/smi_sram.xst

smi-bitstream: smi-prepare
	cd $(SMI_BUILD) && xst -ifn smi_sram.xst -ofn smi_sram.syr
	cd $(SMI_BUILD) && ngdbuild -p xc6slx9-2-tqg144 -uc smi_sram.ucf smi_sram.ngc smi_sram.ngd
	cd $(SMI_BUILD) && map -w -p xc6slx9-2-tqg144 -o smi_sram_map.ncd smi_sram.ngd smi_sram.pcf
	cd $(SMI_BUILD) && par -w smi_sram_map.ncd smi_sram.ncd smi_sram.pcf
	cd $(SMI_BUILD) && bitgen -w -g UnusedPin:Pullnone smi_sram.ncd smi_sram.bit smi_sram.pcf

.PHONY: smi-host-check
smi-host-check:
	mkdir -p $(SMI_BUILD)
	$(CC) -std=c11 -Wall -Wextra -Werror -fsyntax-only smi_sram_test.c
	$(CC) -std=c11 -Wall -Wextra -Werror -DSIMULATE -o $(SMI_BUILD)/host_test smi_sram_test.c
	$(SMI_BUILD)/host_test
	$(SMI_BUILD)/host_test --sweep

.PHONY: ipl-check ipl-bitstream
ipl-check:
	cd ../.. && $(MAKE) build/ros.hex
	mkdir -p ../../build/informer213
	cd ../.. && iverilog -g2012 -s smi_ipl_tb -o build/informer213/ipl rtl/*.v benches/informer213/smi_ipl*.v
	cd ../.. && vvp build/informer213/ipl

ipl-bitstream: ipl-check
	cd ../.. && ISE_TOP=smi_ipl python3 scripts/ise.py
