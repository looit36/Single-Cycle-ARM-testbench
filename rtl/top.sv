`timescale 1ns/1ps
// ---------------------------------------------------------------------------
// DUT: ARM Single-Cycle Processor (Harris & Harris, DDCA ARM Edition, Ch.7)
// Supported subset: ADD, SUB, AND, ORR, LDR, STR, B/BEQ
//
// Mutation macros (BUG_*) exist ONLY to prove that the verification
// environment detects faults. They are all disabled by default.
// ---------------------------------------------------------------------------
module top(input  logic        clk, reset,
           output logic [31:0] WriteData, DataAdr,
           output logic        MemWrite);

  logic [31:0] PC, Instr, ReadData;

  // processor + memories
  arm  u_arm (clk, reset, PC, Instr, MemWrite, DataAdr, WriteData, ReadData);
  imem u_imem(PC, Instr);
  dmem u_dmem(clk, MemWrite, DataAdr, WriteData, ReadData);
endmodule

// Instruction memory: 64 words, asynchronous read, loaded by the Driver
module imem(input  logic [31:0] a,
            output logic [31:0] rd);
  logic [31:0] RAM[63:0];
  assign rd = RAM[a[31:2]];   // word aligned
endmodule

// Data memory: 64 words, asynchronous read, synchronous write
module dmem(input  logic        clk, we,
            input  logic [31:0] a, wd,
            output logic [31:0] rd);
  logic [31:0] RAM[63:0];
`ifdef BUG_DMEM_ALIAS
  // fault: only 5 address bits decoded -> words 32..63 alias words 0..31
  wire [29:0] widx = {25'b0, a[6:2]};
`else
  wire [29:0] widx = a[31:2];
`endif
  assign rd = RAM[widx];
  always @(posedge clk)
    if (we) RAM[widx] <= wd;
endmodule
