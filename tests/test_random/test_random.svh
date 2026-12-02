// Random program generator using deterministic LCG

// Generate 48+ random ALU, memory, and BEQ instructions; expect DUT to match reference model.
task automatic t_random(input int idx, input logic [31:0] seed);
  logic [31:0] r;
  int          rd, rn, rm, imm;
  t_begin($sformatf("RANDOM_%0d", idx), "REQ-RANDOM,REQ-INTEG");
  rng_state = seed;
  set_reg(0, 0);
  for (int k = 1; k < NREGS; k++) begin
    r = rnd();
    case (r[3:0])
      4'd0:    set_reg(k, 32'h0000_0000);
      4'd1:    set_reg(k, 32'hFFFF_FFFF);
      4'd2:    set_reg(k, 32'hAAAA_AAAA);
      4'd3:    set_reg(k, 32'h5555_5555);
      default: set_reg(k, rnd());
    endcase
  end
  for (int k = 0; k < DMEM_WORDS; k++) set_mem(k, rnd());
  while (cur_n < 48) begin
    r   = rnd();
    rd  = 1 + (rnd() % 14);
    rn  = rnd() % 15;
    rm  = rnd() % 15;
    imm = rnd() & 255;
    case (r[3:0])
      4'd0, 4'd1:   if (r[4]) emit(I_ADDS (rd, rn, rm));  else emit(I_ADD (rd, rn, rm));
      4'd2, 4'd3:   if (r[4]) emit(I_SUBS (rd, rn, rm));  else emit(I_SUB (rd, rn, rm));
      4'd4:         if (r[4]) emit(I_ANDS (rd, rn, rm));  else emit(I_AND (rd, rn, rm));
      4'd5:         if (r[4]) emit(I_ORRS (rd, rn, rm));  else emit(I_ORR (rd, rn, rm));
      4'd6:         if (r[4]) emit(I_ADDSI(rd, rn, imm)); else emit(I_ADDI(rd, rn, imm));
      4'd7:         if (r[4]) emit(I_SUBSI(rd, rn, imm)); else emit(I_SUBI(rd, rn, imm));
      4'd8:         emit(I_ANDI(rd, rn, imm));
      4'd9:         emit(I_ORRI(rd, rn, imm));
      4'd10, 4'd11: emit(I_STR(rd, 0, 4 * (rnd() % 64)));
      4'd12, 4'd13: emit(I_LDR(rd, 0, 4 * (rnd() % 64)));
      default: begin
        emit(I_BEQ(0));             // skip next instruction if Z=1
        emit(I_ADDSI(rd, rn, imm));
      end
    endcase
  end
endtask
