// ---- Constrained-random programs (no UVM, deterministic LCG) ---------------
// ALU (reg/imm, S random), LDR/STR with base R0=0, occasional BEQ skipping 1.
task automatic t_random(input int idx, input logic [31:0] seed);
  logic [31:0] r;
  int          rd, rn, rm, imm, b;
  t_begin($sformatf("RANDOM_%0d", idx), "REQ-RANDOM,REQ-INTEG");
  rng_state = seed;
  set_reg(0, 32'h0);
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
      4'd0, 4'd1:   emit(r[4] ? I_ADDS(rd, rn, rm)  : I_ADD(rd, rn, rm));
      4'd2, 4'd3:   emit(r[4] ? I_SUBS(rd, rn, rm)  : I_SUB(rd, rn, rm));
      4'd4:         emit(r[4] ? I_ANDS(rd, rn, rm)  : I_AND(rd, rn, rm));
      4'd5:         emit(r[4] ? I_ORRS(rd, rn, rm)  : I_ORR(rd, rn, rm));
      4'd6:         emit(r[4] ? I_ADDSI(rd, rn, imm) : I_ADDI(rd, rn, imm));
      4'd7:         emit(r[4] ? I_SUBSI(rd, rn, imm) : I_SUBI(rd, rn, imm));
      4'd8:         emit(I_ANDI(rd, rn, imm));
      4'd9:         emit(I_ORRI(rd, rn, imm));
      4'd10, 4'd11: emit(I_STR(rd, 0, 4 * (rnd() % 64)));
      4'd12, 4'd13: emit(I_LDR(rd, 0, 4 * (rnd() % 64)));
      default: begin
        // BEQ over the next (random ALU) instruction: taken iff Z=1
        b = cur_n; emit(I_BEQ(0));
        emit(I_ADDSI(rd, rn, imm));
        patch_beq(b, cur_n);
      end
    endcase
  end
endtask
