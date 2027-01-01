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
