`timescale 1ns/1ps
// ---------------------------------------------------------------------------
// Datapath and building blocks (Chapter 5 / Chapter 7)
// ---------------------------------------------------------------------------
module datapath(input  logic        clk, reset,
                input  logic [1:0]  RegSrc,
                input  logic        RegWrite,
                input  logic [1:0]  ImmSrc,
                input  logic        ALUSrc,
                input  logic [1:0]  ALUControl,
                input  logic        MemtoReg,
                input  logic        PCSrc,
                output logic [3:0]  ALUFlags,
                output logic [31:0] PC,
                input  logic [31:0] Instr,
                output logic [31:0] ALUResult, WriteData,
                input  logic [31:0] ReadData);

  logic [31:0] PCNext, PCPlus4, PCPlus8;
  logic [31:0] ExtImm, SrcA, SrcB, Result;
  logic [3:0]  RA1, RA2;

  // next PC logic
  mux2   #(32) pcmux(PCPlus4, Result, PCSrc, PCNext);
  flopr  #(32) pcreg(clk, reset, PCNext, PC);
  adder  #(32) pcadd1(PC, 32'b100, PCPlus4);
  adder  #(32) pcadd2(PCPlus4, 32'b100, PCPlus8);

  // register file logic
  mux2   #(4)  ra1mux(Instr[19:16], 4'b1111, RegSrc[0], RA1);
  mux2   #(4)  ra2mux(Instr[3:0], Instr[15:12], RegSrc[1], RA2);
  regfile      u_rf(clk, RegWrite, RA1, RA2,
                    Instr[15:12], Result, PCPlus8,
                    SrcA, WriteData);
`ifdef BUG_LDR_NO_MEMTOREG
  mux2   #(32) resmux(ALUResult, ReadData, 1'b0, Result);  // fault
`else
  mux2   #(32) resmux(ALUResult, ReadData, MemtoReg, Result);
`endif
  extend       ext(Instr[23:0], ImmSrc, ExtImm);

  // ALU logic
  mux2   #(32) srcbmux(WriteData, ExtImm, ALUSrc, SrcB);
  alu          u_alu(SrcA, SrcB, ALUControl, ALUResult, ALUFlags);
endmodule

module regfile(input  logic        clk,
               input  logic        we3,
               input  logic [3:0]  ra1, ra2, wa3,
               input  logic [31:0] wd3, r15,
               output logic [31:0] rd1, rd2);

  logic [31:0] rf[14:0];

  // three-ported register file: write on rising edge
  // (plain "always" so the testbench may back-door load rf[])
  always @(posedge clk)
    if (we3) rf[wa3] <= wd3;

  assign rd1 = (ra1 == 4'b1111) ? r15 : rf[ra1];
  assign rd2 = (ra2 == 4'b1111) ? r15 : rf[ra2];
endmodule

module extend(input  logic [23:0] Instr,
              input  logic [1:0]  ImmSrc,
              output logic [31:0] ExtImm);

  always_comb
    case (ImmSrc)
      2'b00:   ExtImm = {24'b0, Instr[7:0]};            // 8-bit unsigned immediate
      2'b01:   ExtImm = {20'b0, Instr[11:0]};           // 12-bit unsigned immediate
`ifdef BUG_BRANCH_NO_SHIFT
      2'b10:   ExtImm = {{8{Instr[23]}}, Instr[23:0]};  // fault: no <<2
`else
      2'b10:   ExtImm = {{6{Instr[23]}}, Instr[23:0], 2'b00}; // 24-bit two's complement shifted left 2
`endif
      default: ExtImm = 32'bx;
    endcase
endmodule

module alu(input  logic [31:0] a, b,
           input  logic [1:0]  ALUControl,
           output logic [31:0] Result,
           output logic [3:0]  ALUFlags);

  logic        neg, zero, carry, overflow;
  logic [31:0] condinvb;
  logic [32:0] sum;

  assign condinvb = ALUControl[0] ? ~b : b;
`ifdef BUG_SUB_AS_ADD
  assign sum = a + b;                       // fault: SUB behaves as ADD
`else
  assign sum = a + condinvb + ALUControl[0];
`endif

  always_comb
    casex (ALUControl[1:0])
      2'b0?: Result = sum;
`ifdef BUG_AND_AS_OR
      2'b10: Result = a | b;                // fault
`else
      2'b10: Result = a & b;
`endif
      2'b11: Result = a | b;
    endcase

  assign neg      = Result[31];
  assign zero     = (Result == 32'b0);
  assign carry    = (ALUControl[1] == 1'b0) & sum[32];
  assign overflow = (ALUControl[1] == 1'b0) &
                    ~(a[31] ^ b[31] ^ ALUControl[0]) &
                    (a[31] ^ sum[31]);
  assign ALUFlags = {neg, zero, carry, overflow};
endmodule

module adder #(parameter WIDTH = 8)
              (input  logic [WIDTH-1:0] a, b,
               output logic [WIDTH-1:0] y);
  assign y = a + b;
endmodule

module flopr #(parameter WIDTH = 8)
              (input  logic             clk, reset,
               input  logic [WIDTH-1:0] d,
               output logic [WIDTH-1:0] q);
  always_ff @(posedge clk, posedge reset)
    if (reset) q <= 0;
    else       q <= d;
endmodule

module flopenr #(parameter WIDTH = 8)
                (input  logic             clk, reset, en,
                 input  logic [WIDTH-1:0] d,
                 output logic [WIDTH-1:0] q);
  always_ff @(posedge clk, posedge reset)
    if (reset)   q <= 0;
    else if (en) q <= d;
endmodule

module mux2 #(parameter WIDTH = 8)
             (input  logic [WIDTH-1:0] d0, d1,
              input  logic             s,
              output logic [WIDTH-1:0] y);
  assign y = s ? d1 : d0;
endmodule
