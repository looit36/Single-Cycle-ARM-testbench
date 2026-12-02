// Reset tests (reset pulse runs after cycle cur_reset_after)

// Shared program used by mid-test reset cases.
task automatic reset_program();
  set_reg(0, 0);
  set_reg(1, 1);
  set_reg(2, 2);
  emit(I_ADD(1, 1, 2));
  emit(I_ADD(3, 1, 1));
  emit(I_SUB(2, 3, 1));
  emit(I_STR(3, 0, 32'h10));
  emit(I_ADD(4, 3, 2));
  emit(I_LDR(5, 0, 32'h10));
  emit(I_ORR(6, 5, 4));
endtask

// Test reset after cycle 3 without re-init; expect PC=0 and regs/mem kept.
task automatic t_reset_mid_retain();
  t_begin("RESET_MID_RETAIN", "REQ-RESET,REQ-SEQ");
  reset_program();
  cur_reset_after = 3;
  cur_reinit = 0;
endtask

// Test reset after cycle 4 with re-init; expect program to restart cleanly.
task automatic t_reset_mid_reinit();
  t_begin("RESET_MID_REINIT", "REQ-RESET,REQ-SEQ");
  reset_program();
  cur_reset_after = 4;
  cur_reinit = 1;
endtask

// Test that reset clears Z flag; expect BEQ at 0 not taken after restart (R10 increments).
task automatic t_reset_flags_clear();
  t_begin("RESET_FLAGS_CLEAR", "REQ-RESET,REQ-FLAGS,REQ-BEQ");
  set_reg(1, 7);
  emit(I_BEQ(0));                     // 0: not taken when Z=0 -> target 2 (0 = 2-(0+2))
  emit(I_ADDI(10, 10, 1));            // 1: runs only when Z=0
  emit(I_SUBS(3, 1, 1));              // 2: Z=1
  emit(I_ADDI(11, 11, 1));            // 3
  emit(I_ADDI(12, 12, 1));            // 4
  cur_reset_after = 4;
  cur_reinit = 0;
endtask
