// Integration tests using all 7 instruction types

// Test full instruction mix with BEQ taken; expect R12 to stay 0 and R9 = R7 + R6.
task automatic t_integ_book_taken();
  t_begin("INTEG_BOOK_TAKEN", "REQ-INTEG,REQ-TAKEN");
  set_reg(0, 0);
  set_reg(2, 32'h0F0F_0F0F);
  set_reg(3, 32'h00FF_00FF);
  emit(I_ADD (1, 2, 3));              // 0
  emit(I_SUB (4, 1, 3));              // 1: R4 = R2
  emit(I_AND (5, 1, 4));              // 2
  emit(I_ORR (6, 5, 2));              // 3
  emit(I_STR (6, 0, 32'h20));         // 4
  emit(I_LDR (7, 0, 32'h20));         // 5: R7 = R6
  emit(I_SUBS(8, 6, 7));              // 6: R6 - R7 = 0 -> Z=1
  emit(I_BEQ(0));                     // 7: taken -> 9 (0 = 9-(7+2))
  emit(I_ADDI(12, 12, 1));            // 8: skipped
  emit(I_ADD (9, 7, 6));              // 9
endtask

// Test full instruction mix with BEQ not taken; expect R12 to become 1.
task automatic t_integ_book_not_taken();
  t_begin("INTEG_BOOK_NOT_TAKEN", "REQ-INTEG,REQ-NOTTAKEN");
  set_reg(0, 0);
  set_reg(2, 32'h0F0F_0F0F);
  set_reg(3, 32'h00FF_00FF);
  set_mem(9, 32'h1357_2468);
  emit(I_ADD (1, 2, 3));              // 0
  emit(I_SUB (4, 1, 3));              // 1
  emit(I_AND (5, 1, 4));              // 2
  emit(I_ORR (6, 5, 2));              // 3
  emit(I_STR (6, 0, 32'h20));         // 4
  emit(I_LDR (7, 0, 32'h24));         // 5: load different address
  emit(I_SUBS(8, 6, 7));              // 6: non-zero -> Z=0
  emit(I_BEQ(0));                     // 7: not taken -> target 9 (0 = 9-(7+2))
  emit(I_ADDI(12, 12, 1));            // 8: runs
  emit(I_ADD (9, 7, 6));              // 9
endtask

// Test summing 6 array values in memory (1..6 = 21); expect BEQ taken and R12 = 0.
task automatic t_integ_data_flow();
  t_begin("INTEG_DATA_FLOW", "REQ-INTEG,REQ-RAW,REQ-TAKEN");
  set_reg(0, 0);
  for (int i = 0; i < 6; i++) set_mem(i, i + 1);
  emit(I_LDR (1, 0, 0));              // 0: R1 = 1
  emit(I_LDR (2, 0, 4));              // 1: R2 = 2
  emit(I_ADD (3, 1, 2));              // 2: R3 = 3
  for (int i = 2; i < 6; i++) begin   // 3..10: add mem[2..5] into R3
    emit(I_LDR(1, 0, i * 4));
    emit(I_ADD(3, 3, 1));
  end
  emit(I_STR  (3, 0, 32'h40));        // 11: save sum (21)
  emit(I_LDR  (4, 0, 32'h40));        // 12: load sum back
  emit(I_SUBSI(5, 4, 21));            // 13: 21 - 21 = 0 -> Z=1
  emit(I_BEQ(0));                     // 14: taken -> 16 (0 = 16-(14+2))
  emit(I_ADDI(12, 12, 1));            // 15: skipped
  emit(I_ORR  (6, 4, 5));             // 16
  emit(I_AND  (7, 6, 4));             // 17
endtask
