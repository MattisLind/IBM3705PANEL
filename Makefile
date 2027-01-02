.PHONY: check reference wave fpga
check: check-ipl reference build/obj/Vccu
	build/obj/Vccu

reference:
	mkdir -p build
	python3 scripts/reference.py

build/obj/Vccu: rtl/ccu.v sim/check.cpp
	mkdir -p build
	verilator --cc --exe --build -j 4 --trace --Mdir build/obj rtl/ccu.v $(CURDIR)/sim/check.cpp

wave: reference build/obj/Vccu
	build/obj/Vccu trace

fpga: reference
	python3 scripts/ise.py

.PHONY: resources-ccu resources fpga
resources-ccu: export ISE_TOP=ccu
resources-ccu: resources
resources: fpga

# Linux host reference. Never mount the live TK4- installation into the guest.
HOST_IMAGE = ibm3705-host:24.04
HOST_RUN = docker run --rm --network none -v "$(CURDIR)/build/host:/work" \
	-v "$(CURDIR)/build/r5:/r5:ro" -v "$(CURDIR)/scripts/host:/src:ro" $(HOST_IMAGE)
.PHONY: host-build host-check host-mvs
host-build: reference
	python3 scripts/host/prepare.py build
	docker build -t $(HOST_IMAGE) scripts/host
	$(HOST_RUN) bash -x /src/build.sh

host-check:
	$(HOST_RUN) bash /src/run.sh
	python3 -B scripts/host/check.py smoke

host-mvs:
	python3 scripts/host/prepare.py mvs
	$(HOST_RUN) bash /src/run.sh mvs
	python3 -B scripts/host/check.py mvs

.PHONY: host-ncp-start host-ncp-check
host-ncp-start:
	$(HOST_RUN) bash /src/lab.sh

host-ncp-check:
	python3 -B scripts/host/check.py ncp

IPL_RTL = rtl/ipl.v rtl/ccu.v rtl/ca2.v rtl/scanner.v rtl/sdlc_line.v rtl/bsc_line.v

.PHONY: check-ipl replay-smoke replay-ncp replay-break replay-write replay-write2 replay-write3 replay-load
build/ipl/Vipl: $(IPL_RTL) sim/replay.cpp sim/load_check.h
	mkdir -p build
	verilator --cc --exe --build -j 4 --Mdir build/ipl --top-module ipl $(IPL_RTL) $(CURDIR)/sim/replay.cpp

check-ipl: reference build/ipl/Vipl
	build/ipl/Vipl builtin

replay-smoke replay-ncp replay-break replay-write replay-write2 replay-write3 replay-load: reference build/ipl/Vipl
	python3 -B scripts/host/replay.py $(@:replay-%=%)
	build/ipl/Vipl $(@:replay-%=%)

.PHONY: live-ncp
live-ncp: replay-ncp
	python3 -B scripts/host/live.py

.PHONY: live-break
live-break: replay-break
	python3 -B scripts/host/live.py break

.PHONY: live-write
live-write: replay-write
	python3 -B scripts/host/live.py write

.PHONY: live-write2
live-write2: replay-write2
	python3 -B scripts/host/live.py write2

.PHONY: live-write3
live-write3: replay-write3
	python3 -B scripts/host/live.py write3

.PHONY: live-load
live-load: replay-load
	python3 -B scripts/host/live.py load

.PHONY: check-ca2
check: check-ca2
check-ca2: build/adapter/Vca2
	build/adapter/Vca2

build/adapter/Vca2: rtl/ca2.v sim/ca2.cpp
	mkdir -p build
	verilator --cc --exe --build -j 4 --Mdir build/adapter rtl/ca2.v $(CURDIR)/sim/ca2.cpp

.PHONY: replay-diagnostic live-diagnostic
replay-diagnostic: replay-load
	build/ipl/Vipl missing-csb

live-diagnostic: replay-diagnostic
	python3 -B scripts/host/live.py load

# Separate optional pre-NCP test, through the post-IPL diagnostic poll.
INITEST_CAPTURE ?= build/initest/test
.PHONY: replay-initest
replay-initest: reference build/initest-replay/Vipl
	python3 -B scripts/host/initest.py "$(INITEST_CAPTURE)"
	build/initest-replay/Vipl

build/initest-replay/Vipl: $(IPL_RTL) sim/initest.cpp
	mkdir -p build
	verilator --cc --exe --build -j 4 --Mdir build/initest-replay --top-module ipl $(IPL_RTL) $(CURDIR)/sim/initest.cpp

.PHONY: check-validity
check-validity:
	@mkdir -p build
	@set -e; dir=$$(mktemp -d build/validity.XXXXXX); \
	echo "Adapter scratch $$dir"; \
	verilator --cc --exe --build -j 4 --Mdir "$$dir" rtl/ca2.v "$(CURDIR)/sim/validity.cpp"; \
	"$$dir/Vca2"

INITEST_NEXT_CAPTURE ?= build/host/rtl-jsi7du7k
INITEST_CSW_CAPTURE ?= build/host/rtl-q460j4iv
.PHONY: replay-initest-next live-initest live-initest-next
.PHONY: replay-initest-03
replay-initest-next: replay-initest-03
	python3 -B scripts/host/initest_next.py "$(INITEST_CSW_CAPTURE)" complete
	build/initest-replay/Vipl write

replay-initest-03: replay-initest
	python3 -B scripts/host/initest_next.py "$(INITEST_NEXT_CAPTURE)"
	build/initest-replay/Vipl next

live-initest: replay-initest
	python3 -B scripts/host/live.py initest

live-initest-next: replay-initest-03
	python3 -B scripts/host/live.py initest-next

.PHONY: replay-initest-service live-initest-service
replay-initest-service: replay-initest-next
	build/initest-replay/Vipl service

live-initest-service: replay-initest-service
	python3 -B scripts/host/live.py initest-service

INITEST_SERVICE_CAPTURE ?= build/host/rtl-1cks3xzy
.PHONY: replay-initest-chain live-initest-chain
replay-initest-chain: replay-initest-service
	python3 -B scripts/host/initest_next.py "$(INITEST_SERVICE_CAPTURE)" service
	build/initest-replay/Vipl chain

live-initest-chain: replay-initest-chain
	python3 -B scripts/host/live.py initest-chain

INITEST_CHAIN_CAPTURE ?= build/host/rtl-ua_zru38
.PHONY: replay-initest-second
replay-initest-second: replay-initest-chain
	python3 -B scripts/host/initest_next.py "$(INITEST_CHAIN_CAPTURE)" second
	build/initest-replay/Vipl second

INITEST_MORE_CAPTURE ?= build/host/rtl-qzk5gd2d
.PHONY: replay-initest-more live-initest-more live-initest-second
live-initest-second: replay-initest-second
	python3 -B scripts/host/live.py initest-second

replay-initest-more: replay-initest-second
	python3 -B scripts/host/initest_more.py "$(INITEST_MORE_CAPTURE)"
	build/initest-replay/Vipl more

live-initest-more: replay-initest-more
	python3 -B scripts/host/live.py initest-more

.PHONY: check-storage
check: check-storage
check-storage:
	@set -e; mkdir -p build; for size in 64 256; do \
	  dir=build/adapter-$$size; \
	  verilator --cc --exe --build -j 4 -GSTORAGE_KIB=$$size --Mdir "$$dir" rtl/ca2.v "$(CURDIR)/sim/ca2.cpp"; \
	  "$$dir/Vca2" $$size; \
	done

.PHONY: replay-initest-256 initest-records
initest-records: replay-initest-more
	python3 -B scripts/host/initest_records.py

build/initest-256/Vipl: $(IPL_RTL) sim/initest.cpp
	verilator --cc --exe --build -j 4 -GSTORAGE_KIB=256 --Mdir build/initest-256 --top-module ipl $(IPL_RTL) $(CURDIR)/sim/initest.cpp

replay-initest-256: replay-initest-more build/initest-256/Vipl
	build/initest-256/Vipl more

.PHONY: check-initest-slice
check-initest-slice: replay-initest-next build/initial-slice/Vccu
	build/initial-slice/Vccu

build/initial-slice/Vccu: rtl/ccu.v sim/initial_slice.cpp
	verilator --cc --exe --build -j 4 --Mdir build/initial-slice rtl/ccu.v $(CURDIR)/sim/initial_slice.cpp

.PHONY: replay-initest-d live-initest-d
replay-initest-d: replay-initest-256
	build/initest-256/Vipl section-d

live-initest-d: replay-initest-d
	python3 -B scripts/host/live.py initest-section-d

INITEST_E_CAPTURE ?= build/host/rtl-rg44nre0
.PHONY: replay-initest-e check-initest-plan live-initest-plan
replay-initest-e: replay-initest-d
	python3 -B scripts/host/initest_more.py "$(INITEST_E_CAPTURE)"
	build/initest-256/Vipl section-e

check-initest-plan: replay-initest-e
	python3 -B scripts/host/initest_plan.py
	build/initest-256/Vipl plan

live-initest-plan: check-initest-plan
	python3 -B scripts/host/live.py initest-plan

INITEST_EXTENDED_CAPTURE ?= build/host/rtl-n93dlhbw
.PHONY: replay-initest-extended replay-initest-yes live-initest-yes
replay-initest-extended: replay-initest-e
	python3 -B scripts/host/initest_more.py "$(INITEST_EXTENDED_CAPTURE)"
	build/initest-256/Vipl extended

replay-initest-yes: replay-initest-extended
	build/initest-256/Vipl yes

live-initest-yes: replay-initest-yes
	python3 -B scripts/host/live.py initest-yes

.PHONY: replay-assign live-assign
build/ipl/Vipl: sim/assignment.h
replay-assign: replay-diagnostic
	python3 -B scripts/host/assignment.py
	build/ipl/Vipl assign

live-assign: replay-assign
	python3 -B scripts/host/live.py assign

.PHONY: replay-activate live-activate
replay-activate: replay-assign
	build/ipl/Vipl activate

live-activate: replay-activate
	python3 -B scripts/host/live.py activate

INITEST_HANDOFF_CAPTURE ?= build/host/rtl-00llnjbu
.PHONY: check-initest-handoff
check-initest-handoff: replay-initest-yes replay-load
	python3 -B scripts/host/initest_records.py extended
	python3 -B scripts/host/initest_more.py "$(INITEST_HANDOFF_CAPTURE)" handoff

.PHONY: check-adapters
check: check-adapters
check-adapters: reference build/ipl/Vipl
	build/ipl/Vipl adapters

.PHONY: replay-peer
replay-peer: replay-activate
	build/ipl/Vipl peer

.PHONY: replay-line23
replay-line23: replay-peer
	build/ipl/Vipl probe-activation

.PHONY: replay-connected
replay-connected: replay-peer
	build/ipl/Vipl connected
	build/ipl/Vipl late-dsr

.PHONY: live-connected
live-connected: replay-connected
	python3 -B scripts/host/live.py connected

.PHONY: live-inactivate23
live-inactivate23: replay-connected
	python3 -B scripts/host/live.py inactivate23

.PHONY: replay-select23
replay-select23: replay-connected
	build/ipl/Vipl select23
	build/ipl/Vipl select23-late

.PHONY: live-select23
live-select23: replay-select23
	python3 -B scripts/host/live.py select23

.PHONY: replay-write23
replay-write23: replay-select23
	python3 -B scripts/host/live.py extract-inact
	build/ipl/Vipl write23
	build/ipl/Vipl write23-late

.PHONY: live-write23
live-write23: replay-write23
	python3 -B scripts/host/live.py write23

.PHONY: replay-noop23
replay-noop23: replay-write23
	python3 -B scripts/host/live.py extract-noop
	build/ipl/Vipl noop23
	build/ipl/Vipl noop23-late

.PHONY: live-noop23
live-noop23: replay-noop23
	python3 -B scripts/host/live.py noop23

.PHONY: replay-select52
replay-select52: replay-noop23
	python3 -B scripts/host/live.py extract-52
	build/ipl/Vipl select52
	build/ipl/Vipl select52-late

.PHONY: live-select52
live-select52: replay-select52
	python3 -B scripts/host/live.py select52

.PHONY: replay-read02
replay-read02: replay-select52
	python3 -B scripts/host/live.py extract-02
	build/ipl/Vipl read02
	build/ipl/Vipl read02-late

.PHONY: live-read02
live-read02: replay-read02
	python3 -B scripts/host/live.py read02

.PHONY: live-reactivate23
live-reactivate23: replay-read02
	python3 -B scripts/host/live.py reactivate23

.PHONY: replay-act31
replay-act31: replay-read02
	python3 -B scripts/host/live.py extract-act31
	build/ipl/Vipl act31
	build/ipl/Vipl act31-late

.PHONY: live-act31
live-act31: replay-act31
	python3 -B scripts/host/live.py act31

.PHONY: replay-act09
replay-act09: replay-act31
	python3 -B scripts/host/live.py extract-act09
	build/ipl/Vipl act09
	build/ipl/Vipl act09-late

.PHONY: live-act09
live-act09: replay-act09
	python3 -B scripts/host/live.py act09

.PHONY: replay-act03
replay-act03: replay-act09
	python3 -B scripts/host/live.py extract-act03
	build/ipl/Vipl act03
	build/ipl/Vipl act03-late

.PHONY: live-act03
live-act03: replay-act03
	python3 -B scripts/host/live.py act03

.PHONY: replay-act32
replay-act32: replay-act03
	python3 -B scripts/host/live.py extract-act32
	build/ipl/Vipl act32
	build/ipl/Vipl act32-late

.PHONY: live-act32
live-act32: replay-act32
	python3 -B scripts/host/live.py act32

.PHONY: replay-act02
replay-act02: replay-act32
	python3 -B scripts/host/live.py extract-act02
	build/ipl/Vipl act02
	build/ipl/Vipl act02-late

.PHONY: live-act02
live-act02: replay-act02
	python3 -B scripts/host/live.py act02

.PHONY: replay-idle20 live-pu20
replay-idle20: replay-connected
	build/ipl/Vipl idle20

live-pu20: replay-connected
	python3 -B scripts/host/live.py pu20

.PHONY: replay-pu20 live-pu-read
replay-pu20: replay-connected
	build/ipl/Vipl pu20

live-pu-read: replay-pu20
	python3 -B scripts/host/live.py pu-read
build/ipl/Vipl: sim/sdlc.h

.PHONY: check-sdlc replay-link20 peer20 live-contact20
check: check-sdlc
check-sdlc:
	mkdir -p build
	iverilog -g2012 -s sdlc_tb -o build/sdlc-test rtl/sdlc_line.v sim/sdlc_tb.v
	vvp build/sdlc-test

replay-link20: replay-pu20
	build/ipl/Vipl link20

peer20: replay-pu20
	python3 -B scripts/host/serial20.py

live-contact20: replay-link20
	python3 -B scripts/host/live.py contact20

.PHONY: replay-actpu replay-lus live-actpu live-lus
replay-actpu: replay-link20
	build/ipl/Vipl actpu

replay-lus: replay-actpu
	build/ipl/Vipl lus

live-actpu: replay-actpu
	python3 -B scripts/host/live.py actpu

live-lus: replay-lus
	python3 -B scripts/host/live.py lus

.PHONY: replay-display replay-enter replay-bsc23 live-display live-enter live-bsc23
replay-display: replay-actpu
	build/ipl/Vipl display

replay-enter: replay-display
	python3 -B scripts/host/stations.py enter
	build/ipl/Vipl enter

replay-bsc23: replay-lus
	python3 -B scripts/host/stations.py bsc23
	build/ipl/Vipl bsc23

live-display: replay-display
	python3 -B scripts/host/live.py display

live-enter: replay-enter
	python3 -B scripts/host/live.py enter

live-bsc23: replay-bsc23
	python3 -B scripts/host/live.py bsc23

.PHONY: replay-tso20 live-tso20
replay-tso20: replay-display
	python3 -B scripts/host/stations.py tso20
	python3 -B scripts/host/check_tso20.py
	build/ipl/Vipl tso20

live-tso20: replay-tso20
	python3 -B scripts/host/live.py tso20

.PHONY: check-bsc replay-bsc-poll live-bsc-poll
check: check-bsc check-scanner check-elaboration
.PHONY: check-scanner check-elaboration
check-elaboration:
	iverilog -g2012 -s controller -tnull rtl/controller.v $(IPL_RTL)
	verilator --lint-only --top-module controller rtl/controller.v $(IPL_RTL)

SCANNER_TEST = rtl/scanner.v rtl/sdlc_line.v rtl/bsc_line.v sim/scanner_tb.v
check-scanner:
	mkdir -p build
	iverilog -g2012 -s scanner_tb -o build/scanner-test $(SCANNER_TEST)
	vvp build/scanner-test

check-bsc:
	mkdir -p build
	iverilog -g2012 -s bsc_tb -o build/bsc-test $(SCANNER_TEST) sim/bsc_tb.v
	vvp build/bsc-test
	python3 -B scripts/host/bsc23.py

replay-bsc-poll: replay-bsc23
	@set -e; log=$$(mktemp build/poll-XXXXXXXX); echo "$$log"; \
	build/ipl/Vipl bsc-poll >"$$log" 2>&1; \
	python3 -B scripts/host/check_dual.py --ibm "$$log"

live-bsc-poll: replay-bsc-poll
	python3 -B scripts/host/live.py bsc-poll

.PHONY: replay-bsc-terminal live-bsc-terminal
replay-bsc-terminal: replay-bsc-poll
	python3 -B scripts/host/bsc23.py extract
	python3 -B scripts/host/tso20.py build/key23.terminal
	build/ipl/Vipl bsc-terminal

live-bsc-terminal: replay-bsc-terminal
	python3 -B scripts/host/live.py bsc-terminal

.PHONY: replay-bsc-tso live-bsc-tso
replay-bsc-tso: replay-bsc-terminal
	python3 -B scripts/host/tso23.py
	python3 -B scripts/host/tso20.py build/tso23.terminal
	build/ipl/Vipl bsc-tso

live-bsc-tso: replay-bsc-tso
	python3 -B scripts/host/live.py bsc-tso

.PHONY: replay-bsc-variants
replay-bsc-variants: replay-bsc-tso
	build/ipl/Vipl bsc-retry
	build/ipl/Vipl bsc-ack180
	build/ipl/Vipl bsc-ack200

# Panel and ALD bootstrap with the existing CCU and channel model.
.PHONY: check-ald-ipl wave-ald-ipl
ALD_SOURCES := $(filter-out %_tb.v,$(wildcard docs/ald/*.v))
build/ald/ipl.vvp: sim/ald_ipl_tb.v sim/ald_ipl.v $(ALD_SOURCES) $(IPL_RTL)
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s ald_ipl_tb -o $@ $^

build/ros.hex:
	$(MAKE) reference

check-ald-ipl: build/ald/ipl.vvp build/ros.hex
	vvp $<

wave-ald-ipl: build/ald/ipl.vvp build/ros.hex
	vvp $< +wave

.PHONY: check-ald check-ald-sheets check-ald-wiring update-ald-wiring
.PHONY: check-ald-native-ipl wave-ald-native-ipl
build/ald/native-ipl.vvp: sim/ald_native_ipl_tb.v sim/ald_machine.v rtl/ald_ram.v rtl/ca2.v $(ALD_SOURCES)
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s ald_native_ipl_tb -o $@ $^

check-ald-native-ipl: build/ald/native-ipl.vvp build/ros.hex
	@test -f build/steps && test -f build/event || $(MAKE) reference
	vvp $<
	vvp $< +delayed
	python3 scripts/ald/compare_ipl.py

wave-ald-native-ipl: build/ald/native-ipl.vvp build/ros.hex
	vvp $< +wave

check-ald: check-ald-native-ipl check-ald-program check-ald-memory check-ald-wiring check-ald-execute-wiring check-ald-sheets check-ald-ipl

check-ald-wiring:
	python3 scripts/ald/check_connections.py

update-ald-wiring:
	python3 scripts/ald/check_connections.py --update

check-ald-sheets:
	mkdir -p build/ald
	@set -e; tmp=build/ald/sheets-$$$$.vvp; trap 'rm -f "$$tmp"' EXIT; \
	for bench in docs/ald/*_tb.v; do \
		top=$${bench##*/}; top=$${top%.v}; \
		iverilog -g2012 -Wall -Wno-timescale -s "$$top" \
			-o "$$tmp" "$$bench" $(ALD_SOURCES); \
		vvp "$$tmp"; \
		mv "$$tmp" "build/ald/$$top.vvp"; \
	done

.PHONY: check-ald-clock wave-ald-clock
build/ald/clock.vvp: docs/ald/cc_timing_sheets_tb.v docs/ald/cc_timing_sheets.v \
                    $(wildcard docs/ald/cc00?.v) docs/ald/ald_polarity_hold.v docs/ald/ald_set_reset.v
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s cc_timing_sheets_tb -o $@ $^

check-ald-clock: build/ald/clock.vvp
	vvp $<

wave-ald-clock: build/ald/clock.vvp
	vvp $< +wave

# Standalone Volume III datapath, with CC006 and CC007 driving the timed test.
.PHONY: check-ald-registers check-ald-datapath wave-ald-datapath
build/ald/datapath.vvp: docs/ald/datapath_tb.v $(ALD_SOURCES)
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s datapath_tb -o $@ $^

check-ald-registers: check-ald-datapath

check-ald-datapath: build/ald/datapath.vvp
	vvp $<

wave-ald-datapath: build/ald/datapath.vvp
	vvp $< +wave

.PHONY: check-ald-execute wave-ald-execute
build/ald/execute.vvp: docs/ald/execute_tb.v $(ALD_SOURCES)
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s execute_tb -o $@ $^

check-ald-execute: build/ald/execute.vvp
	vvp $<

wave-ald-execute: build/ald/execute.vvp
	vvp $< +wave

.PHONY: check-ald-storage-clock check-ald-mbus wave-ald-mbus
check-ald-storage-clock: check-ald-clock check-ald-execute

build/ald/mbus.vvp: docs/ald/cs005_tb.v docs/ald/cs005.v
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s cs005_tb -o $@ $^

check-ald-mbus: build/ald/mbus.vvp check-ald-execute
	vvp $<

wave-ald-mbus: build/ald/mbus.vvp wave-ald-execute
	vvp $< +wave

.PHONY: check-ald-store wave-ald-store
build/ald/store.vvp: docs/ald/store_tb.v $(ALD_SOURCES)
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s store_tb -o $@ $^

check-ald-store: build/ald/store.vvp check-ald-execute
	vvp $<

wave-ald-store: wave-ald-execute

.PHONY: check-ald-address check-ald-parity wave-ald-address wave-ald-parity
build/ald/address.vvp build/ald/parity.vvp: build/ald/%.vvp: docs/ald/%_tb.v $(ALD_SOURCES)
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s $*_tb -o $@ $^

check-ald-address: build/ald/address.vvp check-ald-execute
	vvp $<

check-ald-parity: build/ald/parity.vvp check-ald-datapath check-ald-store
	vvp $<

wave-ald-address: build/ald/address.vvp
	vvp $< +wave +trace

wave-ald-parity: build/ald/parity.vvp
	vvp $< +wave

.PHONY: check-ald-execute-wiring update-ald-execute-wiring check-ald-phase45
check-ald-execute-wiring:
	python3 scripts/ald/check_connections.py --execute

update-ald-execute-wiring:
	python3 scripts/ald/check_connections.py --execute --update

# Address and parity pull in execute, datapath and store via prerequisites.
check-ald-phase45: check-ald-wiring check-ald-execute-wiring check-ald-storage-clock \
                   check-ald-mbus check-ald-address check-ald-parity

.PHONY: check-ald-memory wave-ald-memory
build/ald/machine.vvp: sim/ald_machine_tb.v sim/ald_machine.v rtl/ald_ram.v $(ALD_SOURCES)
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s ald_machine_tb -o $@ $(filter %.v,$^)

build/ald/machine-late.vvp: sim/ald_machine_tb.v sim/ald_machine.v rtl/ald_ram.v $(ALD_SOURCES)
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s ald_machine_tb -Pald_machine_tb.SAMPLE_NS=55.0 -o $@ $(filter %.v,$^)

build/ald/ram.vvp: sim/ald_ram_tb.v rtl/ald_ram.v
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s ald_ram_tb -o $@ $^

check-ald-memory: build/ald/machine.vvp build/ald/machine-late.vvp build/ald/ram.vvp
	vvp build/ald/ram.vvp
	vvp build/ald/machine-late.vvp
	vvp $<
	vvp $< +bad_instruction
	vvp $< +bad_operand

wave-ald-memory: build/ald/machine.vvp
	vvp $< +wave

.PHONY: check-ald-program wave-ald-program
build/ald/machine.vvp build/ald/machine-late.vvp build/ald/program.vvp: sim/ald_machine_helpers.vh
build/ald/program.vvp: sim/ald_program_tb.v sim/ald_machine.v rtl/ald_ram.v $(ALD_SOURCES)
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s ald_program_tb -o $@ $(filter %.v,$^)

ALD_PROGRAMS := immediate register logic shift branch memory character count link counted extension return lanes
check-ald-program wave-ald-program: build/ald/program.vvp
	@set -e; for suite in $(ALD_PROGRAMS); do \
		vvp $< +suite=$$suite $(if $(filter wave-ald-program,$@),+wave); \
	done

# Phase 7. The two simulators exchange only the sparse pre-reset image.
build/ald/rtl-program.vvp: sim/rtl_program_tb.v rtl/ccu.v
	mkdir -p build/ald
	iverilog -g2012 -Wall -Wno-timescale -s rtl_program_tb -o $@ $^

.PHONY: trace-ald-compare
trace-ald-compare: build/ald/program.vvp build/ald/rtl-program.vvp build/ros.hex
	mkdir -p build/ald/compare
	@set -e; for suite in $(ALD_PROGRAMS); do \
		vvp build/ald/program.vvp +suite=$$suite +compare $(COMPARE_WAVE); \
		vvp build/ald/rtl-program.vvp +suite=$$suite $(COMPARE_WAVE); \
	done

.PHONY: check-ald-compare wave-ald-compare check-ald-compare-strict
wave-ald-compare: COMPARE_WAVE=+wave
.PHONY: check-ald-compare-stalls
check-ald-compare-stalls: trace-ald-compare
	@set -e; for suite in $(ALD_PROGRAMS); do \
		vvp build/ald/rtl-program.vvp +suite=$$suite +stall; \
	done
	python3 -B scripts/ald/compare.py --stall $(ALD_PROGRAMS)

check-ald-compare wave-ald-compare: trace-ald-compare
	python3 -B scripts/ald/compare.py $(ALD_PROGRAMS)

check-ald-compare-strict: trace-ald-compare
	python3 -B scripts/ald/compare.py --strict $(ALD_PROGRAMS)

.PHONY: test-ald-compare
test-ald-compare: trace-ald-compare
	python3 -B scripts/ald/test_compare.py
