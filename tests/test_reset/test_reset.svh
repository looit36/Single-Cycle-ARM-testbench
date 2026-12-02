// ---- Reset / sequential behaviour -------------------------------------------
// A reset pulse is applied between two clock edges, right after the edge that
// commits cycle number "cur_reset_after". PC and flags must return to 0.

task automatic reset_program();
  set_reg(0, 32'h0); set_reg(1, 32'd1); set_reg(2, 32'd2);
  emit(I_ADD (1, 1, 2));
  emit(I_ADD (3, 1, 1));
  emit(I_SUB (2, 3, 1));
  emit(I_STR (3, 0, 32'h10));
  emit(I_ADD (4, 3, 2));
  emit(I_LDR (5, 0, 32'h10));
  emit(I_ORR (6, 5, 4));
endtask

// reset in the middle; registers/memory keep their values and the program re-runs
task automatic t_reset_mid_retain();
  t_begin("RESET_MID_RETAIN", "REQ-RESET,REQ-SEQ");
  reset_program();
  cur_reset_after = 3; cur_reinit = 0;
endtask

// reset in the middle, state re-initialised -> identical to a clean run
task automatic t_reset_mid_reinit();
  t_begin("RESET_MID_REINIT", "REQ-RESET,REQ-SEQ");
  reset_program();
  cur_reset_after = 4; cur_reinit = 1;
endtask

// flags must be cleared by reset: BEQ at address 0 sees Z=0 after the re-start
task automatic t_reset_flags_clear();
  int b;
  t_begin("RESET_FLAGS_CLEAR", "REQ-RESET,REQ-FLAGS,REQ-BEQ");
  set_reg(1, 32'd7);
  b = cur_n; emit(I_BEQ(0));          // 0: uses stale flags if reset is broken
  emit(I_ADDI(10, 10, 1));            // 1: runs only when Z==0
  patch_beq(b, cur_n);
  emit(I_SUBS(3, 1, 1));              // 2: Z=1
  emit(I_ADDI(11, 11, 1));            // 3
  emit(I_ADDI(12, 12, 1));            // 4
  cur_reset_after = 4; cur_reinit = 0;
endtask
