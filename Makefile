VERILATOR = verilator
TOP_MODULE = equ
CXX = g++

SV_SRCS = src/DA_FIR.sv src/fir.sv src/StateMachine.sv src/da_processor.sv src/register.sv src/rams_sp_rom_1.sv src/equ.sv
CPP_SRCS = tb/tb_main.cpp

VERILATOR_FLAGS = --cc --exe --build --trace
VERILATOR_FLAGS += -Wno-lint -Wno-UNOPTFLAT

all:
	$(VERILATOR) $(VERILATOR_FLAGS) --top-module $(TOP_MODULE) $(SV_SRCS) $(CPP_SRCS)

clean:
	rm -rf obj_dir dump.vcd

run: all
	./obj_dir/V$(TOP_MODULE)

wave:
	gtkwave dump.vcd &
