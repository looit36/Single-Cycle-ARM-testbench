# Chay simple_tb. Trong ModelSim: File > Change Directory > thu muc sim,
# roi Tools > TCL > Execute Macro > simple.do
vlib work
vmap work work
vlog -sv ../rtl/top.sv ../rtl/arm.sv ../rtl/datapath.sv ../tb/simple_tb.sv
vsim -voptargs=+acc work.simple_tb
add wave -radix hexadecimal sim:/simple_tb/clk sim:/simple_tb/reset \
         sim:/simple_tb/dut/PC sim:/simple_tb/dut/Instr \
         sim:/simple_tb/dut/u_arm/u_dp/u_rf/rf
run -all
wave zoom full
