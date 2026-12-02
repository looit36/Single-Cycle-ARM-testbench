`timescale 1ns/1ps
// ===========================================================================
// tb_top : top-level of the verification environment
//
//   Driver ---> DUT (ARM single-cycle "top") ---> Monitor
//                                                    |
//   Test cases (tests/*.svh) ---> Reference Model ---+--> Scoreboard --> log
//                                                    '--> Coverage  --> summary
//
// Sequencer: once per instruction (falling clock edge) the components are
// evaluated in a fixed order: Monitor -> Reference Model (predict) ->
// Scoreboard (compare) -> Reference Model (commit) -> Coverage.
//
// Plusargs:  +TEST=<substring>   run only tests whose name contains it
//            +PREFIX=<path>      prefix for result files (default ../results/)
//            +QUIET              suppress per-cycle [MON] lines
// ===========================================================================
module tb_top;
  import tb_pkg::*;

  logic        clk, reset;
  logic [31:0] WriteData, DataAdr;
  logic        MemWrite;

  top dut(.clk(clk), .reset(reset),
          .WriteData(WriteData), .DataAdr(DataAdr), .MemWrite(MemWrite));

  driver          u_drv(.clk(clk), .reset(reset));
  monitor         u_mon();
  reference_model u_ref();
  scoreboard      u_sb();
  coverage        u_cov();

  // ------------------------------------------------------------- sequencer
  always @(negedge clk) begin
    if (run_active && !test_done) begin
      cyc_in_test++;
      total_cycles++;
      u_mon.sample();
      u_ref.predict();
      u_sb.check();
      u_ref.commit();
      u_cov.sample();
      if (exp_halt) test_done = 1'b1;
    end
  end

  // --------------------------------------------------------------- main flow
  string prefix, sel, vcdfile;
  initial begin
    run_active = 0; test_done = 0; cyc_in_test = 0; total_cycles = 0;
    if (!$value$plusargs("PREFIX=%s", prefix)) prefix = "../results/";
    if ($test$plusargs("QUIET")) u_mon.mon_verbose = 0;
    if (!$value$plusargs("TEST=%s", sel)) sel = "";
    if ($value$plusargs("VCD=%s", vcdfile)) begin   // optional VCD of the DUT
      $dumpfile(vcdfile);
      $dumpvars(0, tb_top.clk, tb_top.reset, tb_top.dut);
    end

    $display("[TB ] ARM single-cycle verification started, %0d tests available, filter='%0s'",
             NUM_TESTS, sel);
    repeat (3) @(posedge clk);

    for (int id = 0; id < NUM_TESTS; id++) begin
      tb_pkg::load_test(id);
      if (contains(cur_name, sel)) u_drv.run_test(id);
    end

    u_sb.summary({prefix, "test_summary.txt"});
    u_cov.report({prefix, "coverage_summary.txt"});
    $display("[TB ] simulation finished at %0t, %0d instructions executed", $time, total_cycles);
    $finish;
  end

  // global watchdog
  initial begin
    #2_000_000;
    $display("[TB ] **FAIL** global watchdog expired");
    $finish;
  end
endmodule
