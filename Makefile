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

.PHONY: check-ipl replay-smoke replay-ncp replay-break replay-write replay-write2 replay-write3 replay-load
build/ipl/Vipl: rtl/ipl.v rtl/ccu.v rtl/ca2.v sim/replay.cpp sim/load_check.h
	mkdir -p build
	verilator --cc --exe --build -j 4 --Mdir build/ipl --top-module ipl rtl/ipl.v rtl/ccu.v rtl/ca2.v $(CURDIR)/sim/replay.cpp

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

build/initest-replay/Vipl: rtl/ipl.v rtl/ccu.v rtl/ca2.v sim/initest.cpp
	mkdir -p build
	verilator --cc --exe --build -j 4 --Mdir build/initest-replay --top-module ipl rtl/ipl.v rtl/ccu.v rtl/ca2.v $(CURDIR)/sim/initest.cpp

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

build/initest-256/Vipl: rtl/ipl.v rtl/ccu.v rtl/ca2.v sim/initest.cpp
	verilator --cc --exe --build -j 4 -GSTORAGE_KIB=256 --Mdir build/initest-256 --top-module ipl rtl/ipl.v rtl/ccu.v rtl/ca2.v $(CURDIR)/sim/initest.cpp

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
