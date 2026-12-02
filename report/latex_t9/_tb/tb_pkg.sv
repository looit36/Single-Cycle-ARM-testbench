`timescale 1ns/1ps
// ===========================================================================
// tb_pkg : shared types, "channels" between verification components,
//          mini-assembler (instruction encoders), disassembler and the
//          test-case library (tests/*.svh are included below).
//
// Components communicate through package variables so that the order of
// evaluation is fully deterministic (see tb_top sequencer).
// ===========================================================================
package tb_pkg;

  localparam int IMEM_WORDS = 64;
  localparam int DMEM_WORDS = 64;
  localparam int NREGS      = 15;          // R0..R14 are physical, R15 = PC
  localparam int MAX_CYCLES = 400;         // watchdog per test
  localparam logic [31:0] HALT_INSTR = 32'hEAFFFFFE;   // "B ." (branch to self)

  typedef enum int {K_NONE, K_ADD, K_SUB, K_AND, K_ORR,
                    K_LDR, K_STR, K_BEQ, K_B, K_SKIP, K_UNSUP} kind_t;

  // One executed instruction as seen by Monitor / predicted by Reference Model
  typedef struct packed {
    logic [31:0] pc;
    logic [31:0] instr;
    logic [31:0] next_pc;
    logic        reg_we;
    logic [3:0]  reg_addr;
    logic [31:0] reg_data;
    logic        mem_we;
    logic        mem_re;
    logic [31:0] mem_addr;
    logic [31:0] mem_wdata;
    logic [31:0] mem_rdata;
    logic [3:0]  flags;          // {N,Z,C,V} BEFORE the instruction executes
  } txn_t;

  // ------------------------------------------------------------------ channels
  txn_t         mon_txn;                       // Monitor  -> Scoreboard
  logic [31:0]  mon_regs [0:NREGS-1];          // DUT architectural state snapshot
  logic [31:0]  mon_mem  [0:DMEM_WORDS-1];

  txn_t         exp_txn;                       // Reference Model -> Scoreboard
  kind_t        exp_kind;
  logic         exp_taken, exp_halt, exp_flagwe;
  logic [3:0]   exp_newflags;
  logic [31:0]  exp_a, exp_b, exp_res;
  logic         exp_carry, exp_ovf, exp_use_imm, exp_sbit;

  logic [31:0]  ref_pc;                        // Reference Model architectural state
  logic [3:0]   ref_flags;
  logic [31:0]  ref_regs [0:NREGS-1];
  logic [31:0]  ref_mem  [0:DMEM_WORDS-1];

  // run control
  bit  run_active;
  bit  test_done;
  int  cyc_in_test;
  int  total_cycles;

  // ----------------------------------------------------- current test (Driver)
  string        cur_name, cur_req;
  logic [31:0]  cur_prog      [0:IMEM_WORDS-1];
  logic [31:0]  cur_init_regs [0:NREGS-1];
  logic [31:0]  cur_init_mem  [0:DMEM_WORDS-1];
  int           cur_n;
  int           cur_reset_after;               // -1 = no mid-test reset
  bit           cur_reinit;                    // re-initialise regs/mem after reset

  // ----------------------------------------------------------- opcode helpers
  localparam logic [3:0] OP_AND = 4'b0000, OP_SUB = 4'b0010,
                         OP_ADD = 4'b0100, OP_ORR = 4'b1100;

  function automatic logic [31:0] dp_r(input logic [3:0] op, input bit s,
                                       input int rd, rn, rm);
    logic [3:0] d, n, m;
    d = rd; n = rn; m = rm;
    return {4'hE, 2'b00, 1'b0, op, s, n, d, 8'h00, m};
  endfunction

  function automatic logic [31:0] dp_i(input logic [3:0] op, input bit s,
                                       input int rd, rn, imm);
    logic [3:0] d, n;
    logic [7:0] i8;
    d = rd; n = rn; i8 = imm;
    return {4'hE, 2'b00, 1'b1, op, s, n, d, 4'h0, i8};
  endfunction

  // register forms
  function automatic logic [31:0] I_ADD (input int rd, rn, rm); return dp_r(OP_ADD, 0, rd, rn, rm); endfunction
  function automatic logic [31:0] I_ADDS(input int rd, rn, rm); return dp_r(OP_ADD, 1, rd, rn, rm); endfunction
  function automatic logic [31:0] I_SUB (input int rd, rn, rm); return dp_r(OP_SUB, 0, rd, rn, rm); endfunction
  function automatic logic [31:0] I_SUBS(input int rd, rn, rm); return dp_r(OP_SUB, 1, rd, rn, rm); endfunction
  function automatic logic [31:0] I_AND (input int rd, rn, rm); return dp_r(OP_AND, 0, rd, rn, rm); endfunction
  function automatic logic [31:0] I_ANDS(input int rd, rn, rm); return dp_r(OP_AND, 1, rd, rn, rm); endfunction
  function automatic logic [31:0] I_ORR (input int rd, rn, rm); return dp_r(OP_ORR, 0, rd, rn, rm); endfunction
  function automatic logic [31:0] I_ORRS(input int rd, rn, rm); return dp_r(OP_ORR, 1, rd, rn, rm); endfunction
  // immediate forms (8-bit immediate, rotate = 0)
  function automatic logic [31:0] I_ADDI  (input int rd, rn, imm); return dp_i(OP_ADD, 0, rd, rn, imm); endfunction
  function automatic logic [31:0] I_ADDSI (input int rd, rn, imm); return dp_i(OP_ADD, 1, rd, rn, imm); endfunction
  function automatic logic [31:0] I_SUBI  (input int rd, rn, imm); return dp_i(OP_SUB, 0, rd, rn, imm); endfunction
  function automatic logic [31:0] I_SUBSI (input int rd, rn, imm); return dp_i(OP_SUB, 1, rd, rn, imm); endfunction
  function automatic logic [31:0] I_ANDI  (input int rd, rn, imm); return dp_i(OP_AND, 0, rd, rn, imm); endfunction
  function automatic logic [31:0] I_ANDSI (input int rd, rn, imm); return dp_i(OP_AND, 1, rd, rn, imm); endfunction
  function automatic logic [31:0] I_ORRI  (input int rd, rn, imm); return dp_i(OP_ORR, 0, rd, rn, imm); endfunction
  function automatic logic [31:0] I_ORRSI (input int rd, rn, imm); return dp_i(OP_ORR, 1, rd, rn, imm); endfunction

  // memory: LDR/STR Rd,[Rn,#off]  (P=1,U=1,B=0,W=0, immediate offset)
  function automatic logic [31:0] mem_i(input bit l, input int rd, rn, off);
    logic [3:0]  d, n;
    logic [11:0] o;
    d = rd; n = rn; o = off;
    return {4'hE, 3'b010, 1'b1, 1'b1, 1'b0, 1'b0, l, n, d, o};
  endfunction
  function automatic logic [31:0] I_LDR(input int rd, rn, off); return mem_i(1, rd, rn, off); endfunction
  function automatic logic [31:0] I_STR(input int rd, rn, off); return mem_i(0, rd, rn, off); endfunction

  // branch: target = PC + 8 + 4*off  (off in words, two's complement)
  function automatic logic [31:0] I_BEQ(input int off);
    logic [23:0] o; o = off;
    return {4'h0, 4'b1010, o};
  endfunction
  function automatic logic [31:0] I_B(input int off);
    logic [23:0] o; o = off;
    return {4'hE, 4'b1010, o};
  endfunction

  // ------------------------------------------------------ test building blocks
  task automatic t_begin(input string name, input string req);
    cur_name = name; cur_req = req; cur_n = 0;
    cur_reset_after = -1; cur_reinit = 0;
    for (int i = 0; i < IMEM_WORDS; i++) cur_prog[i]      = HALT_INSTR;
    for (int i = 0; i < NREGS;      i++) cur_init_regs[i] = 32'h0;
    for (int i = 0; i < DMEM_WORDS; i++) cur_init_mem[i]  = 32'h0;
  endtask

  task automatic set_reg(input int r, input logic [31:0] v);
    cur_init_regs[r] = v;
  endtask

  task automatic set_mem(input int widx, input logic [31:0] v);
    cur_init_mem[widx] = v;
  endtask

  task automatic emit(input logic [31:0] ins);
    cur_prog[cur_n] = ins;
    cur_n = cur_n + 1;
  endtask

  // patch a branch located at index "at" so that it jumps to index "to"
  task automatic patch_beq(input int at, input int to);
    cur_prog[at] = I_BEQ(to - (at + 2));
  endtask
  task automatic patch_b(input int at, input int to);
    cur_prog[at] = I_B(to - (at + 2));
  endtask

  // deterministic LCG so that random tests are identical in every simulator
  logic [31:0] rng_state;
  function automatic logic [31:0] rnd();
    rng_state = rng_state * 32'd1664525 + 32'd1013904223;
    return {rng_state[31:16] ^ rng_state[15:0], rng_state[31:16]};
  endfunction

  // classify a data word (for coverage and for readable logs)
  function automatic string pat_name(input logic [31:0] v);
    if (v === 32'h0000_0000)      return "ZERO";
    else if (v === 32'hFFFF_FFFF) return "ALL1";
    else if (v === 32'hAAAA_AAAA) return "ALT_A";
    else if (v === 32'h5555_5555) return "ALT_5";
    else                          return "OTHER";
  endfunction

  // ------------------------------------------------------------ disassembler
  function automatic string disasm(input logic [31:0] i);
    string m, s;
    int    off;
    if (^i === 1'bx) return "<X>";
    case (i[27:26])
      2'b00: begin
        case (i[24:21])
          4'b0100: m = "ADD";
          4'b0010: m = "SUB";
          4'b0000: m = "AND";
          4'b1100: m = "ORR";
          default: m = "DP?";
        endcase
        if (i[20]) m = {m, "S"};
        if (i[25]) s = $sformatf("%s R%0d, R%0d, #%0d", m, i[15:12], i[19:16], i[7:0]);
        else       s = $sformatf("%s R%0d, R%0d, R%0d", m, i[15:12], i[19:16], i[3:0]);
      end
      2'b01: begin
        if (i[20]) s = $sformatf("LDR R%0d, [R%0d, #%0d]", i[15:12], i[19:16], i[11:0]);
        else       s = $sformatf("STR R%0d, [R%0d, #%0d]", i[15:12], i[19:16], i[11:0]);
      end
      2'b10: begin
        off = $signed({{8{i[23]}}, i[23:0]});
        if (i[31:28] == 4'h0) s = $sformatf("BEQ %0d (PC+8+4*%0d)", off, off);
        else if (i === HALT_INSTR) s = "B . (halt)";
        else s = $sformatf("B %0d (PC+8+4*%0d)", off, off);
      end
      default: s = "???";
    endcase
    return s;
  endfunction

  // substring search (for +TEST=<name> selection)
  function automatic bit contains(input string hay, input string needle);
    int hl, nl;
    hl = hay.len(); nl = needle.len();
    if (nl == 0) return 1;
    for (int k = 0; k + nl <= hl; k++)
      if (hay.substr(k, k + nl - 1) == needle) return 1;
    return 0;
  endfunction

  // ---------------------------------------------------------- test case library
  `include "test_add_sub.svh"
  `include "test_logic.svh"
  `include "test_memory.svh"
  `include "test_branch.svh"
  `include "test_integration.svh"
  `include "test_random.svh"
  `include "test_reset.svh"

  localparam int NUM_TESTS = 24;

  task automatic load_test(input int id);
    case (id)
      0:  t_add_sub_zero();
      1:  t_add_sub_equal();
      2:  t_add_sub_signed();
      3:  t_add_sub_all_dest();
      4:  t_add_sub_raw_chain();
      5:  t_logic_patterns();
      6:  t_logic_imm_one_operand();
      7:  t_mem_ld_basic();
      8:  t_mem_st_overwrite();
      9:  t_mem_addr_sweep();
      10: t_branch_beq_taken();
      11: t_branch_beq_not_taken();
      12: t_branch_flag_persist();
      13: t_branch_loop_backward();
      14: t_branch_beq_backward();
      15: t_integ_book_taken();
      16: t_integ_book_not_taken();
      17: t_integ_data_flow();
      18: t_random(1, 32'h1234_5678);
      19: t_random(2, 32'h0BAD_CAFE);
      20: t_random(3, 32'hDEAD_BEEF);
      21: t_reset_mid_retain();
      22: t_reset_mid_reinit();
      23: t_reset_flags_clear();
      default: t_begin("INVALID", "-");
    endcase
  endtask

endpackage
