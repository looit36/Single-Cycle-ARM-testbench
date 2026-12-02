# Usage (GUI): set env ARM_TEST, ARM_OUT, optional ARM_DEFS; vsim -do wave_one.do
set tname $env(ARM_TEST)
set outf  $env(ARM_OUT)
set defs {}
if {[info exists env(ARM_DEFS)]} { set defs [split $env(ARM_DEFS) " "] }
if {[file isdirectory work]} { vdel -lib work -all }
vlib work
vmap work work
vlog -sv -work work {*}$defs ../rtl/top.sv ../rtl/arm.sv ../rtl/datapath.sv
vlog -sv -work work {*}$defs \
    +incdir+../tests/test_add_sub +incdir+../tests/test_logic \
    +incdir+../tests/test_memory  +incdir+../tests/test_branch \
    +incdir+../tests/test_integration +incdir+../tests/test_random \
    +incdir+../tests/test_reset \
    ../tb/tb_pkg.sv ../tb/monitor.sv ../tb/reference_model.sv \
    ../tb/scoreboard.sv ../tb/coverage.sv ../tb/driver.sv ../tb/tb_top.sv
vsim -voptargs=+acc -l ${outf}.log +TEST=$tname +PREFIX=${outf}_ work.tb_top
config wave -signalnamewidth 1
add wave -divider {Clock / reset}
add wave sim:/tb_top/clk sim:/tb_top/reset
add wave -divider {Fetch}
add wave -radix hexadecimal sim:/tb_top/dut/PC sim:/tb_top/dut/Instr
add wave -divider {Control}
add wave sim:/tb_top/dut/u_arm/RegWrite sim:/tb_top/dut/MemWrite sim:/tb_top/dut/u_arm/MemtoReg sim:/tb_top/dut/u_arm/PCSrc
add wave -radix binary sim:/tb_top/dut/u_arm/u_ctrl/u_cl/Flags
add wave -divider {Reference model}
add wave -radix hexadecimal sim:/tb_pkg::ref_pc
add wave -divider {Datapath}
add wave -radix hexadecimal sim:/tb_top/dut/DataAdr sim:/tb_top/dut/WriteData sim:/tb_top/dut/ReadData sim:/tb_top/dut/u_arm/u_dp/Result
onfinish stop
run -all
view -undock wave
update
catch {configure wave -namecolwidth 200 -valuecolwidth 110}
update
set fd [open ${outf}.done w]
close $fd
while {![file exists ${outf}.go]} { after 300; update }
update
wave zoom full
update
after 800
update
set fd [open ${outf}.done2 w]
close $fd
while {![file exists ${outf}.bye]} { after 300; update }
quit -f
