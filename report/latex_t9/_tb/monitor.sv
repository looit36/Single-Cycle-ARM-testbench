`timescale 1ns/1ps
// ===========================================================================
// Monitor: passively observes the DUT once per cycle (called by the tb_top
// sequencer at the falling clock edge, when all combinational logic of the
// current instruction has settled and before the next rising edge commits it).
//
// Observed: PC, instruction, register write (we/addr/data), memory write,
// memory read, ALU result / data address, next-PC and branch result, flags.
// It also snapshots the architectural state (R0..R14, data memory).
// ===========================================================================
module monitor;
  import tb_pkg::*;

  int mon_verbose = 1;

  task automatic sample();
    tb_pkg::txn_t t;
    t = '0;
    t.pc        = tb_top.dut.PC;
    t.instr     = tb_top.dut.Instr;
    t.next_pc   = tb_top.dut.u_arm.u_dp.PCNext;
    t.reg_we    = tb_top.dut.u_arm.RegWrite;
    t.reg_addr  = tb_top.dut.Instr[15:12];
    t.reg_data  = tb_top.dut.u_arm.u_dp.Result;
    t.mem_we    = tb_top.dut.MemWrite;
    t.mem_re    = tb_top.dut.u_arm.RegWrite & tb_top.dut.u_arm.MemtoReg;
    t.mem_addr  = tb_top.dut.DataAdr;            // ALUResult
    t.mem_wdata = tb_top.dut.WriteData;
    t.mem_rdata = tb_top.dut.ReadData;
    t.flags     = tb_top.dut.u_arm.u_ctrl.u_cl.Flags;
    mon_txn = t;
    snapshot();

    if (mon_verbose)
      $display("[MON] t=%0t cyc=%0d PC=%08h INSTR=%08h  %-26s | RegWr=%b %0s | MemWr=%b MemRd=%b ALU/Addr=%08h WD=%08h RD=%08h | PCnext=%08h PCSrc=%b NZCV=%b",
               $time, cyc_in_test, t.pc, t.instr, disasm(t.instr),
               t.reg_we, t.reg_we ? $sformatf("R%0d<=%08h", t.reg_addr, t.reg_data) : "-",
               t.mem_we, t.mem_re, t.mem_addr, t.mem_wdata, t.mem_rdata,
               t.next_pc, tb_top.dut.u_arm.PCSrc, t.flags);
  endtask

  // architectural state of the DUT (back-door read)
  task automatic snapshot();
    for (int i = 0; i < NREGS; i++)
      mon_regs[i] = tb_top.dut.u_arm.u_dp.u_rf.rf[i];
    for (int i = 0; i < DMEM_WORDS; i++)
      mon_mem[i]  = tb_top.dut.u_dmem.RAM[i];
  endtask
endmodule
