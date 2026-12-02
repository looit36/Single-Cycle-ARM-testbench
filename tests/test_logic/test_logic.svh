// AND and ORR tests

// Test AND and ORR with bit patterns (0, all 1s, 0xAAAA, 0x5555); expect right bits and flags.
task automatic t_logic_patterns();
  t_begin("LOGIC_PATTERNS", "REQ-AND,REQ-ORR,REQ-PATTERN");
  set_reg(1, 0);
  set_reg(2, 32'hFFFF_FFFF);
  set_reg(3, 32'hAAAA_AAAA);
  set_reg(4, 32'h5555_5555);
  set_reg(5, 32'h0000_FFFF);
  set_reg(6, 32'h8000_0001);
  set_reg(7, 32'hF0F0_F0F0);
  emit(I_AND (8,  2, 3));     // all1 & alt = alt
  emit(I_ORR (9,  3, 4));     // alt | ~alt = all1
  emit(I_AND (10, 3, 4));     // alt & ~alt = 0
  emit(I_ORR (11, 1, 1));     // 0 | 0 = 0
  emit(I_AND (12, 1, 2));     // 0 & all1 = 0
  emit(I_ORR (13, 1, 5));     // 0 | x = x
  emit(I_AND (14, 2, 2));     // all1 & all1 = all1
  emit(I_ORR (0,  2, 4));     // write to R0
  emit(I_ANDS(8,  6, 2));     // N=1
  emit(I_ORRS(9,  1, 1));     // Z=1
  emit(I_ANDS(10, 7, 5));     // 0x0000_F0F0
  emit(I_ORRS(11, 5, 7));
  emit(I_AND (12, 5, 7));
endtask

// Test immediate AND/ORR and zero operands; expect right masked values and N/Z flags.
task automatic t_logic_imm_one_operand();
  t_begin("LOGIC_IMM_ONE_OPERAND", "REQ-AND,REQ-ORR,REQ-OPZERO,REQ-IMM");
  set_reg(1, 32'hDEAD_BEEF);
  set_reg(2, 0);
  emit(I_ANDI (3, 1, 8'hFF));
  emit(I_ORRI (4, 2, 8'hA5));
  emit(I_ANDI (5, 1, 8'h00));
  emit(I_ORRI (6, 1, 8'hFF));
  emit(I_ANDSI(7, 2, 8'hFF)); // Z=1
  emit(I_ORRSI(8, 1, 8'h00)); // N=1
  emit(I_AND  (9, 1, 2));     // x & 0 = 0
  emit(I_ORR  (10, 2, 1));    // 0 | x = x
endtask
