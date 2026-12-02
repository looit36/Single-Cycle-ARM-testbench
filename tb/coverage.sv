`timescale 1ns/1ps
// ===========================================================================
// Coverage collector (explicit counters - works on ModelSim Starter Edition,
// which has no SystemVerilog covergroup support).
//
// Every bin is incremented only from an instruction that was actually executed
// and checked in simulation; the summary file therefore is evidence-backed by
// simulation.log.
// ===========================================================================
module coverage;
  import tb_pkg::*;

  // instruction coverage
  int c_add, c_sub, c_and, c_orr, c_ldr, c_str, c_beq_t, c_beq_nt, c_b;
  int c_form_reg, c_form_imm, c_sbit;
  // operand coverage (ALU instructions)
  int op_a_zero, op_b_zero, op_both_zero, op_eq, op_neq;
  int op_a_ones, op_b_ones, op_alt, op_one_only, op_msb;
  int op_carry, op_ovf, op_res_zero, op_res_neg;
  // memory coverage
  int m_ld_zero, m_ld_ones, m_ld_alt, m_ld_other;
  int m_st_zero, m_st_ones, m_st_alt, m_st_other;
  int m_raw, m_overwrite, m_addr_first, m_addr_last;
  bit [DMEM_WORDS-1:0] ld_seen, st_seen, t_st_seen;
  // branch coverage
  int br_fwd_t, br_bwd_t, br_far_fwd;
  // dependency / integration / reset
  int dep_raw, integ_tests, reset_pulses;
  int t_kind_mask;
  string integ_names;
  bit  prev_valid;
  logic [3:0] prev_rd;

  task automatic start_test();
    t_kind_mask = 0;
    t_st_seen   = '0;
    prev_valid  = 0;
  endtask

  function automatic int popcnt(input bit [DMEM_WORDS-1:0] v);
    int n; n = 0;
    for (int i = 0; i < DMEM_WORDS; i++) if (v[i]) n++;
    return n;
  endfunction

  task automatic note_reset();
    reset_pulses++;
    prev_valid = 0;
  endtask

  // called once per executed instruction, after the scoreboard check
  task automatic sample();
    logic [31:0] a, b;
    logic [3:0]  rn, rm;
    int          widx;
    string       p;
    bit          uses_prev;

    case (exp_kind)
      K_ADD: begin c_add++; t_kind_mask |= 1;  end
      K_SUB: begin c_sub++; t_kind_mask |= 2;  end
      K_AND: begin c_and++; t_kind_mask |= 4;  end
      K_ORR: begin c_orr++; t_kind_mask |= 8;  end
      K_LDR: begin c_ldr++; t_kind_mask |= 16; end
      K_STR: begin c_str++; t_kind_mask |= 32; end
      K_BEQ: begin
        t_kind_mask |= 64;
        if (exp_taken) c_beq_t++; else c_beq_nt++;
      end
      K_B: c_b++;
      default: ;
    endcase

    // ---- ALU operand / result bins
    if (exp_kind == K_ADD || exp_kind == K_SUB || exp_kind == K_AND || exp_kind == K_ORR) begin
      a = exp_a; b = exp_b;
      if (exp_use_imm) c_form_imm++; else c_form_reg++;
      if (exp_sbit) c_sbit++;
      if (a == 0) op_a_zero++;
      if (b == 0) op_b_zero++;
      if (a == 0 && b == 0) op_both_zero++;
      if (a == b) op_eq++; else op_neq++;
      if (a == 32'hFFFF_FFFF) op_a_ones++;
      if (b == 32'hFFFF_FFFF) op_b_ones++;
      if (a == 32'hAAAA_AAAA || a == 32'h5555_5555 ||
          b == 32'hAAAA_AAAA || b == 32'h5555_5555) op_alt++;
      if ((a == 0) != (b == 0)) op_one_only++;
      if (a[31] || b[31]) op_msb++;
      if (exp_kind == K_ADD || exp_kind == K_SUB) begin
        if (exp_carry) op_carry++;
        if (exp_ovf)   op_ovf++;
      end
      if (exp_res == 0)  op_res_zero++;
      if (exp_res[31])   op_res_neg++;
    end

    // ---- memory bins
    if (exp_kind == K_LDR || exp_kind == K_STR) begin
      widx = exp_txn.mem_addr[7:2];
      p = pat_name(exp_kind == K_LDR ? exp_txn.mem_rdata : exp_txn.mem_wdata);
      if (exp_kind == K_LDR) begin
        ld_seen[widx] = 1'b1;
        if (t_st_seen[widx]) m_raw++;                 // read-after-write
        case (p) "ZERO": m_ld_zero++; "ALL1": m_ld_ones++;
                 "ALT_A", "ALT_5": m_ld_alt++; default: m_ld_other++; endcase
      end else begin
        if (t_st_seen[widx]) m_overwrite++;           // write over written word
        st_seen[widx] = 1'b1; t_st_seen[widx] = 1'b1;
        case (p) "ZERO": m_st_zero++; "ALL1": m_st_ones++;
                 "ALT_A", "ALT_5": m_st_alt++; default: m_st_other++; endcase
      end
      if (widx == 0)  m_addr_first++;
      if (widx == 63) m_addr_last++;
    end

    // ---- branch bins
    if (exp_kind == K_BEQ && exp_taken) begin
      if (exp_txn.next_pc > exp_txn.pc) begin
        br_fwd_t++;
        if (exp_txn.next_pc - exp_txn.pc > 32'd12) br_far_fwd++;
      end else br_bwd_t++;
    end

    // ---- RAW dependency (source register == previous destination)
    rn = exp_txn.instr[19:16]; rm = exp_txn.instr[3:0];
    uses_prev = prev_valid && (exp_kind != K_B) && (exp_kind != K_BEQ) &&
                ((rn == prev_rd) || (!exp_use_imm && exp_txn.instr[27:26] == 2'b00 && rm == prev_rd));
    if (uses_prev) dep_raw++;
    prev_valid = exp_txn.reg_we;
    prev_rd    = exp_txn.reg_addr;
  endtask

  task automatic end_test();
    if (t_kind_mask == 7'h7F) begin
      integ_tests++;
      integ_names = {integ_names, " ", cur_name};
    end
  endtask

  // --------------------------------------------------------------------- report
  task automatic line(input int fd, input string name, input int hits, input int need);
    string r;
    r = (hits >= need) ? "PASS" : "MISS";
    $fdisplay(fd, "  [%0s] %-46s hits=%0d (min %0d)", r, name, hits, need);
    $display(     "[COV] [%0s] %-46s hits=%0d (min %0d)", r, name, hits, need);
  endtask

  task automatic report(input string path);
    int fd, insts, miss;
    insts = 0;
    if (c_add > 0)    insts++;
    if (c_sub > 0)    insts++;
    if (c_and > 0)    insts++;
    if (c_orr > 0)    insts++;
    if (c_ldr > 0)    insts++;
    if (c_str > 0)    insts++;
    if (c_beq_t + c_beq_nt > 0) insts++;
    fd = $fopen(path, "w");
    $display("");
    $display("==================== COVERAGE SUMMARY ====================");
    $fdisplay(fd, "COVERAGE SUMMARY (counted from executed + checked instructions)");
    $fdisplay(fd, "");
    $fdisplay(fd, "1. Instruction coverage : %0d / 7 instructions executed", insts);
    $display(     "[COV] Instruction coverage: %0d / 7", insts);
    line(fd, "ADD",                         c_add, 1);
    line(fd, "SUB",                         c_sub, 1);
    line(fd, "AND",                         c_and, 1);
    line(fd, "ORR",                         c_orr, 1);
    line(fd, "LDR",                         c_ldr, 1);
    line(fd, "STR",                         c_str, 1);
    line(fd, "BEQ (taken + not taken)",     c_beq_t + c_beq_nt, 1);
    line(fd, "register-operand form",       c_form_reg, 1);
    line(fd, "immediate-operand form",      c_form_imm, 1);
    line(fd, "S-bit (flag update) form",    c_sbit, 1);
    $fdisplay(fd, "");
    $fdisplay(fd, "2. Branch coverage");
    line(fd, "BEQ taken",                   c_beq_t, 1);
    line(fd, "BEQ not-taken",               c_beq_nt, 1);
    line(fd, "BEQ taken forward",           br_fwd_t, 1);
    line(fd, "BEQ taken forward, far (>3 instr)", br_far_fwd, 1);
    line(fd, "BEQ taken backward",          br_bwd_t, 1);
    line(fd, "B always (loop / halt)",      c_b, 1);
    $fdisplay(fd, "");
    $fdisplay(fd, "3. Memory coverage");
    line(fd, "LDR executed",                c_ldr, 1);
    line(fd, "STR executed",                c_str, 1);
    line(fd, "distinct words read (of 64)", popcnt(ld_seen), 2);
    line(fd, "distinct words written (of 64)", popcnt(st_seen), 2);
    line(fd, "first word (addr 0x00) accessed", m_addr_first, 1);
    line(fd, "last word (addr 0xFC) accessed",  m_addr_last, 1);
    line(fd, "LDR data = 0x00000000",       m_ld_zero, 1);
    line(fd, "LDR data = 0xFFFFFFFF",       m_ld_ones, 1);
    line(fd, "LDR data = alternating bits", m_ld_alt, 1);
    line(fd, "LDR data = other",            m_ld_other, 1);
    line(fd, "STR data = 0x00000000",       m_st_zero, 1);
    line(fd, "STR data = 0xFFFFFFFF",       m_st_ones, 1);
    line(fd, "STR data = alternating bits", m_st_alt, 1);
    line(fd, "STR data = other",            m_st_other, 1);
    line(fd, "STR over an already written word", m_overwrite, 1);
    line(fd, "LDR after STR to same word",  m_raw, 1);
    $fdisplay(fd, "");
    $fdisplay(fd, "4. Operand coverage (ALU instructions)");
    line(fd, "operand A = 0",               op_a_zero, 1);
    line(fd, "operand B = 0",               op_b_zero, 1);
    line(fd, "both operands = 0",           op_both_zero, 1);
    line(fd, "operands equal",              op_eq, 1);
    line(fd, "operands different",          op_neq, 1);
    line(fd, "operand = 0xFFFFFFFF (A)",    op_a_ones, 1);
    line(fd, "operand = 0xFFFFFFFF (B)",    op_b_ones, 1);
    line(fd, "operand = 0xAAAAAAAA/0x55555555", op_alt, 1);
    line(fd, "exactly one operand zero",    op_one_only, 1);
    line(fd, "operand with MSB set (negative)", op_msb, 1);
    line(fd, "ADD/SUB carry flag = 1",      op_carry, 1);
    line(fd, "ADD/SUB overflow flag = 1",   op_ovf, 1);
    line(fd, "result = 0",                  op_res_zero, 1);
    line(fd, "result negative",             op_res_neg, 1);
    $fdisplay(fd, "");
    $fdisplay(fd, "5. Integration / sequential coverage");
    line(fd, "programs executing all 7 instruction types", integ_tests, 1);
    $fdisplay(fd, "     programs:%0s", integ_names);
    line(fd, "RAW dependency (result used by next instr)", dep_raw, 1);
    line(fd, "reset pulses applied during a run", reset_pulses, 1);
    $display("[COV] integration programs:%0s", integ_names);
    $fclose(fd);
    $display("==========================================================");
  endtask
endmodule
