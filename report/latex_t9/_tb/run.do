# ===========================================================================
# ARM single-cycle verification - ModelSim batch script
#
#   cd ARM_Verification/sim
#   vsim -c -do run.do            (batch, all tests, writes ../results/*)
#   vsim -do run.do               (GUI: loads waves and stops at the end)
#
# Optional environment variables (used by run_mutants.ps1):
#   ARM_DEFS      extra vlog switches, e.g. "+define+BUG_SUB_AS_ADD"
#   ARM_PLUSARGS  extra vsim plusargs, e.g. "+TEST=BRANCH +QUIET"
#   ARM_LOG       transcript log file    (default ../results/simulation.log)
#   ARM_WLF       waveform database      (default ../results/waveforms/arm_verification.wlf)
# ===========================================================================
onerror {quit -f -code 1}

set defs {}
if {[info exists env(ARM_DEFS)]} { set defs [split $env(ARM_DEFS) " "] }
set pargs {}
if {[info exists env(ARM_PLUSARGS)]} { set pargs [split $env(ARM_PLUSARGS) " "] }
set logf  "../results/simulation.log"
if {[info exists env(ARM_LOG)]} { set logf $env(ARM_LOG) }
set wlff  "../results/waveforms/arm_verification.wlf"
if {[info exists env(ARM_WLF)]} { set wlff $env(ARM_WLF) }

file mkdir ../results/waveforms
file mkdir ../results/mutants

if {[file isdirectory work]} { vdel -lib work -all }
vlib work
vmap work work

# 1) compile: RTL (DUT) first, then the testbench package and components
vlog -sv -work work {*}$defs \
    ../rtl/top.sv ../rtl/arm.sv ../rtl/datapath.sv

vlog -sv -work work {*}$defs \
    +incdir+../tests/test_add_sub +incdir+../tests/test_logic \
    +incdir+../tests/test_memory  +incdir+../tests/test_branch \
    +incdir+../tests/test_integration +incdir+../tests/test_random \
    +incdir+../tests/test_reset \
    ../tb/tb_pkg.sv ../tb/monitor.sv ../tb/reference_model.sv \
    ../tb/scoreboard.sv ../tb/coverage.sv ../tb/driver.sv ../tb/tb_top.sv

# 2) simulate
vsim -voptargs=+acc -l $logf -wlf $wlff {*}$pargs work.tb_top
log -r /*

if {![batch_mode]} {
    add wave -divider {Clock / reset}
    add wave sim:/tb_top/clk sim:/tb_top/reset
    add wave -divider {Fetch}
    add wave -radix hexadecimal sim:/tb_top/dut/PC sim:/tb_top/dut/Instr
    add wave -divider {Control}
    add wave sim:/tb_top/dut/u_arm/RegWrite sim:/tb_top/dut/MemWrite \
             sim:/tb_top/dut/u_arm/MemtoReg  sim:/tb_top/dut/u_arm/PCSrc
    add wave -radix binary sim:/tb_top/dut/u_arm/u_ctrl/u_cl/Flags
    add wave -divider {Datapath}
    add wave -radix hexadecimal sim:/tb_top/dut/DataAdr sim:/tb_top/dut/WriteData \
             sim:/tb_top/dut/ReadData sim:/tb_top/dut/u_arm/u_dp/Result \
             sim:/tb_top/dut/u_arm/u_dp/PCNext
    add wave -divider {Reference model}
    add wave -radix hexadecimal sim:/tb_pkg::ref_pc
    add wave -divider {Register file / data memory}
    add wave -radix hexadecimal sim:/tb_top/dut/u_arm/u_dp/u_rf/rf
}

run -all

if {[batch_mode]} {
    quit -f
} else {
    wave zoom full
}
