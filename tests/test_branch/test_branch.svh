// BEQ and B branch tests (offset = target - (branch_index + 2))

// Test BEQ taken with Z=1; expect skipped instructions not to run (R12 stays 0).
task automatic t_branch_beq_taken();
  t_begin("BRANCH_BEQ_TAKEN", "REQ-BEQ,REQ-TAKEN,REQ-PC");
  set_reg(1, 5);
  set_reg(2, 5);
  set_reg(3, 7);
  emit(I_SUBS(4, 1, 2));              // 0: 5 - 5 = 0 -> Z=1
  emit(I_BEQ(0));                     // 1: taken -> 3 (0 = 3-(1+2))
  emit(I_ADDI(12, 12, 1));            // 2: skipped
  emit(I_ADD(5, 1, 2));               // 3: R5 = 10
  emit(I_BEQ(3));                     // 4: taken -> 9 (3 = 9-(4+2))
  repeat (4) emit(I_ADDI(12, 12, 1)); // 5..8: skipped
  emit(I_ADD(6, 3, 1));               // 9: R6 = 12
endtask

// Test BEQ not taken with Z=0; expect all instructions after each BEQ to run.
task automatic t_branch_beq_not_taken();
  t_begin("BRANCH_BEQ_NOT_TAKEN", "REQ-BEQ,REQ-NOTTAKEN,REQ-PC");
  set_reg(1, 5);
  set_reg(2, 6);
  emit(I_SUBS(4, 1, 2));              // 0: 5 - 6 -> Z=0
  emit(I_BEQ(0));                     // 1: not taken -> target 3 (0 = 3-(1+2))
  emit(I_ADDI(12, 12, 1));            // 2: runs
  emit(I_ADD(5, 1, 2));               // 3
  emit(I_SUBS(6, 2, 1));              // 4: 6 - 5 = 1 -> Z=0
  emit(I_BEQ(0));                     // 5: not taken -> target 7 (0 = 7-(5+2))
  emit(I_ADDI(11, 11, 1));            // 6: runs
  emit(I_ANDS(7, 1, 2));              // 7: 5 & 6 = 4 -> Z=0
  emit(I_BEQ(0));                     // 8: not taken -> target 10 (0 = 10-(8+2))
  emit(I_ADDI(10, 10, 1));            // 9: runs
  emit(I_ADDI(9, 9, 1));              // 10
endtask

// Test that non-S instructions keep old flags; expect first BEQ taken and second not taken.
task automatic t_branch_flag_persist();
  t_begin("BRANCH_FLAG_PERSIST", "REQ-BEQ,REQ-FLAGS,REQ-TAKEN,REQ-NOTTAKEN");
  set_reg(1, 9);
  set_reg(2, 9);
  set_reg(3, 1);
  emit(I_SUBS(4, 1, 2));              // 0: 9 - 9 = 0 -> Z=1
  emit(I_ADD (5, 1, 3));              // 1: non-S, Z stays 1
  emit(I_ORR (6, 3, 3));              // 2: non-S, Z stays 1
  emit(I_BEQ(0));                     // 3: taken -> 5 (0 = 5-(3+2))
  emit(I_ADDI(12, 12, 1));            // 4: skipped
  emit(I_SUBS(7, 1, 3));              // 5: 9 - 1 = 8 -> Z=0
  emit(I_SUB (8, 1, 1));              // 6: non-S, Z stays 0
  emit(I_AND (9, 0, 3));              // 7: non-S, Z stays 0
  emit(I_BEQ(0));                     // 8: not taken -> target 10 (0 = 10-(8+2))
  emit(I_ADDI(11, 11, 1));            // 9: runs
  emit(I_ADDI(10, 10, 1));            // 10
endtask

// Test a 3-iteration loop using backward B and exit BEQ; expect R2=30 and R3=30.
task automatic t_branch_loop_backward();
  t_begin("BRANCH_LOOP_BACKWARD", "REQ-BEQ,REQ-TAKEN,REQ-NOTTAKEN,REQ-BACKWARD");
  set_reg(1, 3);
  emit(I_SUBSI(1, 1, 1));             // 0: R1 = R1 - 1
  emit(I_ADDI (2, 2, 10));            // 1: R2 = R2 + 10
  emit(I_BEQ(0));                     // 2: exit -> 4 (0 = 4-(2+2))
  emit(I_B(-5));                      // 3: loop -> 0 (-5 = 0-(3+2))
  emit(I_ADD(3, 2, 0));               // 4: R3 = R2
endtask

// Test a backward BEQ when Z=1; expect body at 1 to run once and then jump to 5.
task automatic t_branch_beq_backward();
  t_begin("BRANCH_BEQ_BACKWARD_TAKEN", "REQ-BEQ,REQ-TAKEN,REQ-BACKWARD");
  emit(I_B(1));                       // 0: jump -> 3 (1 = 3-(0+2))
  emit(I_ADDI(10, 10, 1));            // 1: body, runs once
  emit(I_B(1));                       // 2: jump -> 5 (1 = 5-(2+2))
  emit(I_SUBS(4, 1, 1));              // 3: Z=1
  emit(I_BEQ(-5));                    // 4: backward taken -> 1 (-5 = 1-(4+2))
  emit(I_ADDI(11, 11, 1));            // 5: end
endtask
