// LDR and STR tests

// Test basic LDR from low, middle, and last memory words; expect each register to match memory.
task automatic t_mem_ld_basic();
  t_begin("MEM_LD_BASIC", "REQ-LDR,REQ-MEMADDR,REQ-PATTERN");
  set_reg(0, 0);
  set_reg(10, 32'h40);
  set_mem(0, 32'h0000_0000);  set_mem(1, 32'hDEAD_BEEF);
  set_mem(2, 32'hAAAA_AAAA);  set_mem(3, 32'h5555_5555);
  set_mem(4, 32'hFFFF_FFFF);  set_mem(5, 32'h0000_0001);
  set_mem(6, 32'h8000_0000);  set_mem(7, 32'h1234_5678);
  set_mem(16, 32'h0000_00FF); set_mem(32, 32'h0BAD_F00D);
  set_mem(63, 32'hCAFE_F00D);
  for (int i = 0; i < 8; i++)
    emit(I_LDR(i + 1, 0, i * 4));
  emit(I_LDR(9, 0, 252));     // last word (mem[63])
  emit(I_LDR(11, 10, 0));     // base R10=0x40 -> mem[16]
  emit(I_LDR(12, 10, 64));    // 0x40 + 64 = 0x80 -> mem[32]
  emit(I_LDR(13, 0, 4));      // re-read mem[1]
  emit(I_LDR(14, 10, 188));   // 0x40 + 188 = 0xFC -> mem[63]
endtask

// Test STR, overwrite, and LDR readback; expect new stored values to replace old ones.
task automatic t_mem_st_overwrite();
  t_begin("MEM_ST_OVERWRITE_READBACK", "REQ-STR,REQ-LDR,REQ-OVERWRITE");
  for (int i = 0; i < DMEM_WORDS; i++) set_mem(i, 32'hA5A5_0000 + i);
  set_reg(0, 0);
  set_reg(1, 32'h1111_1111);  set_reg(2, 32'h2222_2222);
  set_reg(3, 32'hFFFF_FFFF);  set_reg(4, 0);
  set_reg(5, 32'hAAAA_AAAA);  set_reg(6, 32'h5555_5555);
  set_reg(10, 32'h20);
  for (int i = 0; i < 4; i++)
    emit(I_STR(i + 1, 0, i * 4));
  emit(I_STR(5, 10, 0));      // store at 0x20 using base R10
  emit(I_LDR(7, 0, 0));       // read back
  emit(I_LDR(8, 0, 4));
  emit(I_STR(6, 0, 0));       // overwrite addr 0
  emit(I_STR(5, 0, 4));       // overwrite addr 4
  emit(I_LDR(9, 0, 0));       // read back overwritten values
  emit(I_LDR(11, 0, 4));
  emit(I_LDR(12, 0, 12));
  emit(I_LDR(13, 10, 0));
  emit(I_LDR(14, 0, 8));
endtask

// Test STR and LDR across 13 memory addresses; expect each address to store and load its own value.
task automatic t_mem_addr_sweep();
  int addrs[13];
  t_begin("MEM_ADDR_SWEEP", "REQ-STR,REQ-LDR,REQ-MEMADDR");
  addrs = '{32'h00, 32'h04, 32'h1C, 32'h20, 32'h3C, 32'h40, 32'h7C,
            32'h80, 32'h84, 32'hBC, 32'hC0, 32'hF8, 32'hFC};
  set_reg(0, 0);
  for (int k = 1; k <= 13; k++) set_reg(k, 32'h0101_0101 * k + 32'h0000_00A5);
  for (int k = 0; k < 13; k++) emit(I_STR(k + 1, 0, addrs[k]));
  for (int k = 0; k < 13; k++) emit(I_LDR(14, 0, addrs[k]));
endtask
