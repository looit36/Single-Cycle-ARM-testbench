// ---- BEQ test cases (BEQ = B with cond EQ; flags are set by SUBS) -----------

// SUBS equal -> Z=1 -> BEQ taken (skip 1 and skip 4 instructions)
task automatic t_branch_beq_taken();
  int b1, b2;
  t_begin("BRANCH_BEQ_TAKEN", "REQ-BEQ,REQ-TAKEN,REQ-PC");
  set_reg(1, 32'd5); set_reg(2, 32'd5); set_reg(3, 32'd7);
  emit(I_SUBS(4, 1, 2));              // Z=1
  b1 = cur_n; emit(I_BEQ(0));         // -> skip next
  emit(I_ADDI(12, 12, 1));            // poison (must be skipped)
  patch_beq(b1, cur_n);
  emit(I_ADD(5, 1, 2));
  b2 = cur_n; emit(I_BEQ(0));         // Z still 1 -> skip 4
  emit(I_ADDI(12, 12, 1));
  emit(I_ADDI(12, 12, 1));
  emit(I_ADDI(12, 12, 1));
  emit(I_ADDI(12, 12, 1));
  patch_beq(b2, cur_n);
  emit(I_ADD(6, 3, 1));
endtask

// SUBS different -> Z=0 -> BEQ not taken
task automatic t_branch_beq_not_taken();
  int b1, b2, b3;
  t_begin("BRANCH_BEQ_NOT_TAKEN", "REQ-BEQ,REQ-NOTTAKEN,REQ-PC");
  set_reg(1, 32'd5); set_reg(2, 32'd6);
  emit(I_SUBS(4, 1, 2));              // Z=0
  b1 = cur_n; emit(I_BEQ(0));
  emit(I_ADDI(12, 12, 1));            // must execute
  patch_beq(b1, cur_n);
  emit(I_ADD(5, 1, 2));
  emit(I_SUBS(6, 2, 1));              // 6-5 = 1, Z=0
  b2 = cur_n; emit(I_BEQ(0));
  emit(I_ADDI(11, 11, 1));            // must execute
  patch_beq(b2, cur_n);
  emit(I_ANDS(7, 1, 2));              // 5&6 = 4, Z=0
  b3 = cur_n; emit(I_BEQ(0));
  emit(I_ADDI(10, 10, 1));            // must execute
  patch_beq(b3, cur_n);
  emit(I_ADDI(9, 9, 1));
endtask

// Non-S instructions must not modify the flags used by BEQ
task automatic t_branch_flag_persist();
  int b1, b2;
  t_begin("BRANCH_FLAG_PERSIST", "REQ-BEQ,REQ-FLAGS,REQ-TAKEN,REQ-NOTTAKEN");
  set_reg(1, 32'd9); set_reg(2, 32'd9); set_reg(3, 32'd1);
  emit(I_SUBS(4, 1, 2));              // Z=1
  emit(I_ADD (5, 1, 3));              // non-S, non-zero result: Z must stay 1
  emit(I_ORR (6, 3, 3));              // non-S
  b1 = cur_n; emit(I_BEQ(0));         // taken
  emit(I_ADDI(12, 12, 1));            // poison
  patch_beq(b1, cur_n);
  emit(I_SUBS(7, 1, 3));              // 9-1 -> Z=0
  emit(I_SUB (8, 1, 1));              // non-S, zero result: Z must stay 0
  emit(I_AND (9, 0, 3));              // non-S, zero result
  b2 = cur_n; emit(I_BEQ(0));         // not taken
  emit(I_ADDI(11, 11, 1));            // must execute
  patch_beq(b2, cur_n);
  emit(I_ADDI(10, 10, 1));
endtask

// counted loop: SUBS / BEQ(exit) / B(back)  -> BEQ not-taken x2, taken x1
task automatic t_branch_loop_backward();
  int top, beq, bk;
  t_begin("BRANCH_LOOP_BACKWARD", "REQ-BEQ,REQ-TAKEN,REQ-NOTTAKEN,REQ-BACKWARD");
  set_reg(1, 32'd3);
  top = cur_n;
  emit(I_SUBSI(1, 1, 1));
  emit(I_ADDI (2, 2, 10));
  beq = cur_n; emit(I_BEQ(0));
  bk  = cur_n; emit(I_B(0));
  patch_b(bk, top);
  patch_beq(beq, cur_n);
  emit(I_ADD(3, 2, 0));
endtask

// BEQ taken with a negative (backward) offset
task automatic t_branch_beq_backward();
  int b0, body, b2, bq;
  t_begin("BRANCH_BEQ_BACKWARD_TAKEN", "REQ-BEQ,REQ-TAKEN,REQ-BACKWARD");
  b0 = cur_n; emit(I_B(0));           // 0: jump over the loop body
  body = cur_n;
  emit(I_ADDI(10, 10, 1));            // 1: body, runs once
  b2 = cur_n; emit(I_B(0));           // 2: -> end
  patch_b(b0, cur_n);
  emit(I_SUBS(4, 1, 1));              // 3: Z=1
  bq = cur_n; emit(I_BEQ(0));         // 4: backward, taken
  patch_beq(bq, body);
  patch_b(b2, cur_n);
  emit(I_ADDI(11, 11, 1));            // 5: end
endtask
