`timescale 1ns/1ps
// ===========================================================================
// Scoreboard: compares, every cycle, what the Monitor observed on the DUT with
// what the Reference Model expects. Reports PASS/FAIL automatically.
//
// Checks per executed instruction:
//   - PC and fetched instruction word
//   - architectural state BEFORE the instruction: R0..R14, flags, data memory
//   - register write (enable / address / data)
//   - memory write (enable / address / data), memory read (address / data)
//   - next PC (branch taken / not taken)
// After the test (halt reached): final PC / registers / flags / memory.
// ===========================================================================
module scoreboard;
  import tb_pkg::*;

  localparam int MAX_PRINT = 12;     // error lines printed per test

  int checks_total, checks_pass, checks_fail;      // whole run
  int t_checks, t_errors, t_cycles;                // per test
  int tests_run, tests_passed, tests_failed;
  string res_name [0:63];
  int    res_cycles [0:63];
  int    res_checks [0:63];
  int    res_errors [0:63];
  bit    res_pass [0:63];
  string res_req [0:63];

  task automatic begin_test();
    t_checks = 0; t_errors = 0; t_cycles = 0;
  endtask

  // ---------------------------------------------------------------- primitives
  task automatic report_err(input string field, input logic [31:0] got,
                            input logic [31:0] exp);
    t_errors++; checks_fail++;
    if (t_errors <= MAX_PRINT)
      $display("[SB ] **FAIL** %0s cyc=%0d PC=%08h  %0s : DUT=%08h  EXPECTED=%08h",
               cur_name, cyc_in_test, exp_txn.pc, field, got, exp);
    else if (t_errors == MAX_PRINT + 1)
      $display("[SB ] ... further errors of this test are counted but not printed");
  endtask

  task automatic cmp(input string field, input logic [31:0] got,
                     input logic [31:0] exp);
    t_checks++; checks_total++;
    if (got === exp) checks_pass++;
    else             report_err(field, got, exp);
  endtask

  // ----------------------------------------------------------- per-cycle check
  task automatic check();
    int e0;
    string kname;
    e0 = t_errors;
    t_cycles++;

    if (exp_kind == K_UNSUP) begin
      t_errors++; checks_fail++; t_checks++; checks_total++;
      $display("[SB ] **FAIL** %0s cyc=%0d PC=%08h : TESTBENCH ERROR - instruction %08h outside modelled subset",
               cur_name, cyc_in_test, exp_txn.pc, exp_txn.instr);
    end

    // fetch / PC
    cmp("PC",          mon_txn.pc,    exp_txn.pc);
    cmp("INSTR",       mon_txn.instr, exp_txn.instr);

    // architectural state before this instruction executes
    for (int i = 0; i < NREGS; i++)
      cmp($sformatf("R%0d(state)", i), mon_regs[i], ref_regs[i]);
    cmp("FLAGS(NZCV)", {28'h0, mon_txn.flags}, {28'h0, exp_txn.flags});
    for (int i = 0; i < DMEM_WORDS; i++)
      cmp($sformatf("MEM[%0d](state)", i), mon_mem[i], ref_mem[i]);

    // register write-back
    cmp("RegWrite", {31'h0, mon_txn.reg_we}, {31'h0, exp_txn.reg_we});
    if (exp_txn.reg_we) begin
      cmp("RegWrite.addr", {28'h0, mon_txn.reg_addr}, {28'h0, exp_txn.reg_addr});
      cmp("RegWrite.data", mon_txn.reg_data, exp_txn.reg_data);
    end

    // memory write
    cmp("MemWrite", {31'h0, mon_txn.mem_we}, {31'h0, exp_txn.mem_we});
    if (exp_txn.mem_we) begin
      cmp("MemWrite.addr", mon_txn.mem_addr,  exp_txn.mem_addr);
      cmp("MemWrite.data", mon_txn.mem_wdata, exp_txn.mem_wdata);
    end

    // memory read (LDR)
    cmp("MemRead", {31'h0, mon_txn.mem_re}, {31'h0, exp_txn.mem_re});
    if (exp_txn.mem_re) begin
      cmp("MemRead.addr", mon_txn.mem_addr,  exp_txn.mem_addr);
      cmp("MemRead.data", mon_txn.mem_rdata, exp_txn.mem_rdata);
    end

    // branch / next PC
    cmp("NextPC", mon_txn.next_pc, exp_txn.next_pc);

    if (t_errors == e0)
      $display("[SB ] PASS   %0s cyc=%0d PC=%08h %0s",
               cur_name, cyc_in_test, exp_txn.pc, disasm(exp_txn.instr));
    else
      $display("[SB ] FAIL   %0s cyc=%0d PC=%08h %0s  (%0d mismatches)",
               cur_name, cyc_in_test, exp_txn.pc, disasm(exp_txn.instr), t_errors - e0);
  endtask

  // --------------------------------------------------------- end-of-test check
  task automatic check_final();
    $display("[SB ] --- final state comparison of %0s ---", cur_name);
    $display("[SB ] final DUT regs: R0=%08h R1=%08h R2=%08h R3=%08h R4=%08h R5=%08h R6=%08h R7=%08h",
             mon_regs[0], mon_regs[1], mon_regs[2], mon_regs[3], mon_regs[4], mon_regs[5], mon_regs[6], mon_regs[7]);
    $display("[SB ] final DUT regs: R8=%08h R9=%08h R10=%08h R11=%08h R12=%08h R13=%08h R14=%08h  PC=%08h NZCV=%b",
             mon_regs[8], mon_regs[9], mon_regs[10], mon_regs[11], mon_regs[12], mon_regs[13], mon_regs[14],
             tb_top.dut.PC, tb_top.dut.u_arm.u_ctrl.u_cl.Flags);
    cmp("FINAL.PC",    tb_top.dut.PC, ref_pc);
    cmp("FINAL.FLAGS", {28'h0, tb_top.dut.u_arm.u_ctrl.u_cl.Flags}, {28'h0, ref_flags});
    for (int i = 0; i < NREGS; i++)
      cmp($sformatf("FINAL.R%0d", i), mon_regs[i], ref_regs[i]);
    for (int i = 0; i < DMEM_WORDS; i++)
      cmp($sformatf("FINAL.MEM[%0d]", i), mon_mem[i], ref_mem[i]);
  endtask

  task automatic end_test(input bit timed_out);
    bit pass;
    if (timed_out) begin
      t_errors++; checks_fail++;
      $display("[SB ] **FAIL** %0s : TIMEOUT - halt instruction not reached in %0d cycles",
               cur_name, MAX_CYCLES);
    end
    pass = (t_errors == 0);
    res_name[tests_run]   = cur_name;
    res_req[tests_run]    = cur_req;
    res_cycles[tests_run] = t_cycles;
    res_checks[tests_run] = t_checks;
    res_errors[tests_run] = t_errors;
    res_pass[tests_run]   = pass;
    tests_run++;
    if (pass) tests_passed++; else tests_failed++;
    $display("[SB ] TEST %-28s : %0s  (cycles=%0d checks=%0d errors=%0d)",
             cur_name, pass ? "PASS" : "FAIL", t_cycles, t_checks, t_errors);
  endtask

  // ------------------------------------------------------------- final report
  task automatic summary(input string path);
    int fd;
    fd = $fopen(path, "w");
    for (int pass_out = 0; pass_out < 2; pass_out++) begin
      if (pass_out == 0) begin
        $display("");
        $display("==================== TEST SUMMARY ====================");
        $display("%-30s %-7s %7s %7s %7s", "Test", "Result", "Cycles", "Checks", "Errors");
        for (int i = 0; i < tests_run; i++)
          $display("%-30s %-7s %7d %7d %7d", res_name[i], res_pass[i] ? "PASS" : "FAIL",
                   res_cycles[i], res_checks[i], res_errors[i]);
        $display("------------------------------------------------------");
        $display("Tests run=%0d  passed=%0d  failed=%0d   | checks=%0d  pass=%0d  fail=%0d",
                 tests_run, tests_passed, tests_failed, checks_total, checks_pass, checks_fail);
        $display("VERIFICATION RESULT: %0s", (tests_failed == 0 && tests_run > 0) ? "PASS" : "FAIL");
        $display("======================================================");
      end else if (fd != 0) begin
        $fdisplay(fd, "%-30s %-7s %7s %7s %7s  %0s", "Test", "Result", "Cycles", "Checks", "Errors", "Requirements");
        for (int i = 0; i < tests_run; i++)
          $fdisplay(fd, "%-30s %-7s %7d %7d %7d  %0s", res_name[i], res_pass[i] ? "PASS" : "FAIL",
                    res_cycles[i], res_checks[i], res_errors[i], res_req[i]);
        $fdisplay(fd, "Tests run=%0d passed=%0d failed=%0d | checks=%0d pass=%0d fail=%0d",
                  tests_run, tests_passed, tests_failed, checks_total, checks_pass, checks_fail);
        $fdisplay(fd, "VERIFICATION RESULT: %0s", (tests_failed == 0 && tests_run > 0) ? "PASS" : "FAIL");
        $fclose(fd);
      end
    end
  endtask
endmodule
