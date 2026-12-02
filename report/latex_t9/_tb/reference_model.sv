`timescale 1ns/1ps
// ===========================================================================
// Reference Model (golden model)
//
// Independent, purely behavioural ISA model written from the instruction
// encoding of the 7-instruction subset. It does NOT use any RTL signal or
// module of the DUT. It keeps its own PC, flags, register file R0..R14 and
// data memory, and fetches instructions from its own copy of the program.
//
//   predict() : decode instruction at ref_pc, compute expected transaction
//   commit()  : update PC / registers / memory / flags
//
// Instruction subset (cond = AL (1110) or EQ (0000), immediate rot = 0,
// no shifted register operands, P=1 U=1 B=0 W=0 for LDR/STR):
//   ADD/SUB/AND/ORR (register or 8-bit immediate, optional S bit)
//   LDR/STR Rd,[Rn,#imm12]
//   B / BEQ target = PC + 8 + 4*SignExt(imm24)
// ===========================================================================
module reference_model;
  import tb_pkg::*;

  // load the initial architectural state of the current test
  task automatic init_state();
    ref_pc    = 32'h0;
    ref_flags = 4'b0000;
    for (int i = 0; i < NREGS;      i++) ref_regs[i] = cur_init_regs[i];
    for (int i = 0; i < DMEM_WORDS; i++) ref_mem[i]  = cur_init_mem[i];
  endtask

  // asynchronous reset pulse: only PC and flags are reset (registers and
  // memories are not reset by the specified hardware)
  task automatic apply_reset();
    ref_pc    = 32'h0;
    ref_flags = 4'b0000;
  endtask

  // re-initialise registers and memory (test "re-init" scenario)
  task automatic reinit_regs_mem();
    for (int i = 0; i < NREGS;      i++) ref_regs[i] = cur_init_regs[i];
    for (int i = 0; i < DMEM_WORDS; i++) ref_mem[i]  = cur_init_mem[i];
  endtask

  function automatic logic [31:0] fetch(input logic [31:0] pc);
    if (pc[1:0] != 2'b00 || pc[31:8] != 24'h0) return 32'hxxxx_xxxx;
    return cur_prog[pc[7:2]];
  endfunction

  function automatic logic [31:0] rd_reg(input logic [3:0] r, input logic [31:0] pc8);
    if (r == 4'd15) return pc8;
    return ref_regs[r];
  endfunction

  task automatic predict();
    logic [31:0] ins, pc8, a, b, res, base, addr, target;
    logic [32:0] w;
    logic        cond_ok, c, v, supported;
    logic [3:0]  rn, rd, rm;

    exp_txn      = '0;
    exp_kind     = K_NONE;
    exp_taken    = 1'b0;
    exp_halt     = 1'b0;
    exp_flagwe   = 1'b0;
    exp_newflags = ref_flags;
    exp_a = '0; exp_b = '0; exp_res = '0;
    exp_carry = 1'b0; exp_ovf = 1'b0; exp_use_imm = 1'b0; exp_sbit = 1'b0;

    ins  = fetch(ref_pc);
    pc8  = ref_pc + 32'd8;
    exp_txn.pc      = ref_pc;
    exp_txn.instr   = ins;
    exp_txn.next_pc = ref_pc + 32'd4;
    exp_txn.flags   = ref_flags;

    // condition: only AL and EQ are part of the verified subset
    supported = 1'b1;
    case (ins[31:28])
      4'b1110: cond_ok = 1'b1;
      4'b0000: cond_ok = ref_flags[2];          // Z
      default: begin cond_ok = 1'b0; supported = 1'b0; end
    endcase

    rn = ins[19:16]; rd = ins[15:12]; rm = ins[3:0];

    if (!supported) begin
      exp_kind = K_UNSUP;
    end
    else if (ins[27:26] == 2'b00) begin
      // ---------------- data processing -------------------------------------
      exp_use_imm = ins[25];
      exp_sbit    = ins[20];
      a = rd_reg(rn, pc8);
      if (ins[25]) begin
        if (ins[11:8] != 4'h0) supported = 1'b0;      // rotate not modelled
        b = {24'h0, ins[7:0]};
      end else begin
        if (ins[11:4] != 8'h00) supported = 1'b0;     // shifts not modelled
        b = rd_reg(rm, pc8);
      end
      if (rd == 4'd15) supported = 1'b0;              // writing PC not modelled
      c = 1'b0; v = 1'b0;
      case (ins[24:21])
        4'b0100: begin   // ADD
          exp_kind = K_ADD;
          w   = {1'b0, a} + {1'b0, b};
          res = w[31:0];
          c   = w[32];
          v   = (a[31] == b[31]) && (res[31] != a[31]);
        end
        4'b0010: begin   // SUB
          exp_kind = K_SUB;
          res = a - b;
          c   = (a >= b);                               // NOT borrow
          v   = (a[31] != b[31]) && (res[31] != a[31]);
        end
        4'b0000: begin exp_kind = K_AND; res = a & b; end
        4'b1100: begin exp_kind = K_ORR; res = a | b; end
        default: begin supported = 1'b0; res = 32'h0; end
      endcase
      if (!supported) exp_kind = K_UNSUP;
      exp_a = a; exp_b = b; exp_res = res; exp_carry = c; exp_ovf = v;
      if (supported) begin
        if (!cond_ok) exp_kind = K_SKIP;
        else begin
          exp_txn.reg_we   = 1'b1;
          exp_txn.reg_addr = rd;
          exp_txn.reg_data = res;
          if (ins[20]) begin
            exp_flagwe = 1'b1;
            if (exp_kind == K_ADD || exp_kind == K_SUB)
              exp_newflags = {res[31], (res == 32'h0), c, v};
            else   // logical: C and V unchanged
              exp_newflags = {res[31], (res == 32'h0), ref_flags[1:0]};
          end
        end
      end
    end
    else if (ins[27:26] == 2'b01) begin
      // ---------------- load / store ----------------------------------------
      if (ins[25] != 1'b0 || ins[24] != 1'b1 || ins[23] != 1'b1 ||
          ins[22] != 1'b0 || ins[21] != 1'b0 || rd == 4'd15)
        supported = 1'b0;
      base = rd_reg(rn, pc8);
      addr = base + {20'h0, ins[11:0]};
      if (supported && (addr[1:0] != 2'b00 || addr[31:8] != 24'h0))
        supported = 1'b0;                              // outside modelled memory
      exp_kind = supported ? (ins[20] ? K_LDR : K_STR) : K_UNSUP;
      if (supported && !cond_ok) exp_kind = K_SKIP;
      if (supported && cond_ok) begin
        exp_txn.mem_addr = addr;
        if (ins[20]) begin                             // LDR
          exp_txn.mem_re    = 1'b1;
          exp_txn.mem_rdata = ref_mem[addr[7:2]];
          exp_txn.reg_we    = 1'b1;
          exp_txn.reg_addr  = rd;
          exp_txn.reg_data  = ref_mem[addr[7:2]];
        end else begin                                 // STR
          exp_txn.mem_we    = 1'b1;
          exp_txn.mem_wdata = ref_regs[rd];
        end
      end
    end
    else if (ins[27:26] == 2'b10 && ins[25:24] == 2'b10) begin
      // ---------------- branch ----------------------------------------------
      target    = pc8 + {{6{ins[23]}}, ins[23:0], 2'b00};
      exp_kind  = (ins[31:28] == 4'b0000) ? K_BEQ : K_B;
      exp_taken = cond_ok;
      if (cond_ok) begin
        exp_txn.next_pc = target;
        if (ins == HALT_INSTR) exp_halt = 1'b1;        // branch to itself
      end
    end
    else begin
      exp_kind = K_UNSUP;
    end
  endtask

  task automatic commit();
    if (exp_txn.reg_we) ref_regs[exp_txn.reg_addr] = exp_txn.reg_data;
    if (exp_txn.mem_we) ref_mem[exp_txn.mem_addr[7:2]] = exp_txn.mem_wdata;
    if (exp_flagwe)     ref_flags = exp_newflags;
    ref_pc = exp_txn.next_pc;
  endtask
endmodule
