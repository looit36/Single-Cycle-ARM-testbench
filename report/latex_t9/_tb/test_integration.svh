// ---- Integration programs (all 7 instruction types) -------------------------

// Program from the project handout: ADD,SUB,AND,ORR,STR,LDR,(SUBS)+BEQ taken
task automatic t_integ_book_taken();
  int b;
  t_begin("INTEG_BOOK_TAKEN", "REQ-INTEG,REQ-TAKEN");
  set_reg(0, 32'h0); set_reg(2, 32'h0F0F_0F0F); set_reg(3, 32'h00FF_00FF);
  emit(I_ADD (1, 2, 3));
  emit(I_SUB (4, 1, 3));              // = R2
  emit(I_AND (5, 1, 4));
  emit(I_ORR (6, 5, 2));
  emit(I_STR (6, 0, 32'h20));
  emit(I_LDR (7, 0, 32'h20));
  emit(I_SUBS(8, 6, 7));              // R6-R7 = 0 -> Z=1
  b = cur_n; emit(I_BEQ(0));          // taken
  emit(I_ADDI(12, 12, 1));            // poison
  patch_beq(b, cur_n);
  emit(I_ADD (9, 7, 6));
endtask

// same program but the value read back differs -> BEQ not taken
task automatic t_integ_book_not_taken();
  int b;
  t_begin("INTEG_BOOK_NOT_TAKEN", "REQ-INTEG,REQ-NOTTAKEN");
  set_reg(0, 32'h0); set_reg(2, 32'h0F0F_0F0F); set_reg(3, 32'h00FF_00FF);
  set_mem(9, 32'h1357_2468);
  emit(I_ADD (1, 2, 3));
  emit(I_SUB (4, 1, 3));
  emit(I_AND (5, 1, 4));
  emit(I_ORR (6, 5, 2));
  emit(I_STR (6, 0, 32'h20));
  emit(I_LDR (7, 0, 32'h24));         // different address
  emit(I_SUBS(8, 6, 7));              // non-zero -> Z=0
  b = cur_n; emit(I_BEQ(0));          // not taken
  emit(I_ADDI(12, 12, 1));            // must execute
  patch_beq(b, cur_n);
  emit(I_ADD (9, 7, 6));
endtask

// array sum + self check (loads feed adds, store/load/compare/branch)
task automatic t_integ_data_flow();
  int b;
  t_begin("INTEG_DATA_FLOW", "REQ-INTEG,REQ-RAW,REQ-TAKEN");
  set_reg(0, 32'h0);
  for (int i = 0; i < 6; i++) set_mem(i, i + 1);
  emit(I_LDR (1, 0, 0));
  emit(I_LDR (2, 0, 4));
  emit(I_ADD (3, 1, 2));
  emit(I_LDR (1, 0, 8));
  emit(I_ADD (3, 3, 1));
  emit(I_LDR (1, 0, 12));
  emit(I_ADD (3, 3, 1));
  emit(I_LDR (1, 0, 16));
  emit(I_ADD (3, 3, 1));
  emit(I_LDR (1, 0, 20));
  emit(I_ADD (3, 3, 1));              // R3 = 21
  emit(I_STR (3, 0, 32'h40));
  emit(I_LDR (4, 0, 32'h40));
  emit(I_SUBSI(5, 4, 21));            // expected sum -> Z=1
  b = cur_n; emit(I_BEQ(0));          // taken (check passed)
  emit(I_ADDI(12, 12, 1));            // "error marker" must be skipped
  patch_beq(b, cur_n);
  emit(I_ORR (6, 4, 5));
  emit(I_AND (7, 6, 4));
endtask
