// ADD and SUB tests

// Test ADD and SUB with zero operands; expect correct sum, diff, and flags.
task automatic t_add_sub_zero();
  t_begin("ADD_SUB_ZERO", "REQ-ADD,REQ-SUB,REQ-OPZERO");
  set_reg(1, 0);
  set_reg(2, 0);
  set_reg(3, 32'h0000_00F0);
  set_reg(4, 32'h7FFF_FFFF);
  emit(I_ADD  (5, 1, 2));     // 0 + 0 = 0
  emit(I_ADD  (6, 3, 1));     // x + 0 = x
  emit(I_ADD  (7, 1, 3));     // 0 + x = x
  emit(I_SUB  (8, 3, 1));     // x - 0 = x
  emit(I_SUB  (9, 1, 1));     // 0 - 0 = 0
  emit(I_ADDSI(10, 1, 0));    // 0 + 0 = 0, Z=1
  emit(I_SUBI (11, 3, 0));    // x - 0 = x
  emit(I_SUBS (12, 1, 3));    // 0 - x, N=1
endtask

// Test ADD and SUB with equal operands; expect x-x=0 and Z=1 on SUBS.
task automatic t_add_sub_equal();
  t_begin("ADD_SUB_EQUAL", "REQ-ADD,REQ-SUB,REQ-OPEQ");
  set_reg(1, 32'h1234_5678);
  set_reg(2, 32'h1234_5678);
  set_reg(3, 32'hFFFF_FFFF);
  set_reg(4, 32'h8000_0000);
  emit(I_SUB (5, 1, 2));      // x - x = 0
  emit(I_SUBS(6, 1, 2));      // x - x = 0, Z=1, C=1
  emit(I_ADD (7, 1, 2));      // 2 * x
  emit(I_ADDS(8, 3, 3));      // -1 + -1 = -2, C=1, N=1
  emit(I_SUBS(9, 4, 4));      // MIN - MIN = 0, Z=1
  emit(I_ADD (10, 4, 4));     // 0x80000000 * 2 = 0 (no flags)
endtask

// Test signed boundary values and immediates; expect right carry and overflow flags.
task automatic t_add_sub_signed();
  t_begin("ADD_SUB_SIGNED_BOUNDARY", "REQ-ADD,REQ-SUB,REQ-BOUNDARY");
  set_reg(1, 32'hFFFF_FFFF);
  set_reg(2, 1);
  set_reg(3, 32'h8000_0000);
  set_reg(4, 32'h7FFF_FFFF);
  set_reg(5, 32'hFFFF_FFFE);
  set_reg(6, 100);
  emit(I_ADDS (7, 1, 2));     // -1 + 1 = 0, C=1, Z=1
  emit(I_SUBS (8, 2, 1));     // 1 - (-1) = 2
  emit(I_ADDS (9, 4, 2));     // MAX + 1, V=1, N=1
  emit(I_SUBS (10, 3, 2));    // MIN - 1, V=1
  emit(I_SUB  (11, 1, 3));    // -1 - MIN = MAX
  emit(I_ADDS (12, 3, 3));    // MIN + MIN = 0, C=1, V=1, Z=1
  emit(I_ADD  (13, 5, 6));    // -2 + 100 = 98
  emit(I_SUB  (14, 6, 5));    // 100 - (-2) = 102
  emit(I_ADDI (7, 1, 255));   // -1 + 255 = 254
  emit(I_SUBSI(8, 5, 2));     // -2 - 2 = -4
  emit(I_SUBI (9, 6, 255));   // 100 - 255 = -155
endtask

// Test writing every register R0..R14; expect all registers to hold right results.
task automatic t_add_sub_all_dest();
  t_begin("ADD_SUB_ALL_DEST", "REQ-ADD,REQ-SUB,REQ-DEST");
  set_reg(1, 32'h1111_1111);
  set_reg(2, 32'h2222_2222);
  emit(I_ADD(0, 1, 2));
  for (int k = 3; k <= 14; k++) begin
    if (k % 2) emit(I_SUB(k, 2, 1));
    else       emit(I_ADD(k, 1, 2));
  end
  emit(I_ADD(1, 1, 2));       // dest same as source
  emit(I_SUB(2, 1, 2));
endtask

// Test back-to-back dependent ADD and SUB; expect each step to see the new value.
task automatic t_add_sub_raw_chain();
  t_begin("ADD_SUB_RAW_CHAIN", "REQ-ADD,REQ-SUB,REQ-RAW");
  set_reg(1, 1);
  set_reg(2, 2);
  emit(I_ADD(1, 1, 2));       // R1 = 3
  emit(I_ADD(1, 1, 1));       // R1 = 6
  emit(I_SUB(2, 1, 2));       // R2 = 4
  emit(I_ADD(3, 2, 1));       // R3 = 10
  emit(I_SUB(3, 3, 3));       // R3 = 0
  emit(I_ADD(4, 3, 2));       // R4 = 4
  emit(I_SUB(5, 4, 1));       // R5 = -2
  emit(I_ADD(6, 5, 5));       // R6 = -4
endtask
