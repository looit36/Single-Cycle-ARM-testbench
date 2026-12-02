`timescale 1ns/1ps
// ===========================================================================
// Driver: generates clock and reset, loads the test program / initial data
// into the DUT memories and register file (back-door), starts the run and
// applies the mid-test reset pulse when the test asks for it.
//
// Timing (clock period 10 ns, rising edges at 5, 15, 25 ...):
//   - tb_top sequencer samples/checks at the FALLING edge (10, 20, ...)
//   - reset pulses are placed 1..4 ns after a rising edge, i.e. never across
//     an active clock edge, so the DUT PC/flags (asynchronous reset) are
//     cleared without partially executing an instruction.
// ===========================================================================
module driver(output logic clk, output logic reset);
  import tb_pkg::*;

  initial begin
    clk   = 1'b0;
    reset = 1'b0;
  end
  always #5 clk = ~clk;

  // program + data load (back-door)
  task automatic load_imem();
    for (int i = 0; i < IMEM_WORDS; i++)
      tb_top.dut.u_imem.RAM[i] = cur_prog[i];
  endtask

  task automatic load_regs_mem();
    for (int i = 0; i < NREGS; i++)
      tb_top.dut.u_arm.u_dp.u_rf.rf[i] = cur_init_regs[i];
    for (int i = 0; i < DMEM_WORDS; i++)
      tb_top.dut.u_dmem.RAM[i] = cur_init_mem[i];
  endtask

  // one reset pulse between two clock edges (called right after a rising edge)
  task automatic reset_pulse();
    #1 reset = 1'b1;
    #3 reset = 1'b0;
  endtask

  task automatic run_test(input int id);
    bit timed_out, did_reset;
    tb_pkg::load_test(id);
    $display("");
    $display("[DRV] ===== TEST %0d: %0s  (%0s) | %0d instructions, reset_after=%0d reinit=%0b =====",
             id, cur_name, cur_req, cur_n, cur_reset_after, cur_reinit);
    for (int i = 0; i < cur_n; i++)
      $display("[DRV]   %02d: %08h  %0s", i, cur_prog[i], disasm(cur_prog[i]));

    run_active = 1'b0; test_done = 1'b0; cyc_in_test = 0;
    timed_out = 1'b0; did_reset = 1'b0;
    tb_top.u_sb.begin_test();
    tb_top.u_cov.start_test();

    // 1) program into instruction memory, start-up reset pulse
    load_imem();
    @(posedge clk);
    reset_pulse();
    // 2) registers / data memory (after the pulse, before the next rising edge)
    load_regs_mem();
    tb_top.u_ref.init_state();
    $display("[DRV] reset released, PC=%08h, state loaded -> run", tb_top.dut.PC);
    run_active = 1'b1;

    // 3) run until the Reference Model sees the halt instruction
    while (!test_done && cyc_in_test < MAX_CYCLES) begin
      @(posedge clk);
      #1;
      if (!did_reset && cur_reset_after >= 0 && cyc_in_test == cur_reset_after && !test_done) begin
        did_reset = 1'b1;
        $display("[DRV] t=%0t applying reset pulse after %0d executed instructions", $time, cyc_in_test);
        #0 reset = 1'b1;                 // asserted at +1ns after the edge
        #3 reset = 1'b0;                 // released at +4ns (before next edge)
        tb_top.u_ref.apply_reset();
        tb_top.u_cov.note_reset();
        if (cur_reinit) begin
          load_regs_mem();
          tb_top.u_ref.reinit_regs_mem();
          $display("[DRV] registers and data memory re-initialised");
        end
      end
    end
    timed_out = !test_done;

    // 4) final architectural-state comparison after the halt instruction committed
    @(posedge clk);
    #1;
    run_active = 1'b0;
    tb_top.u_mon.snapshot();
    tb_top.u_sb.check_final();
    tb_top.u_sb.end_test(timed_out);
    tb_top.u_cov.end_test();
  endtask
endmodule
