`timescale 1ns/1ps
// ---------------------------------------------------------------------------
// ARM processor = controller + datapath
// ---------------------------------------------------------------------------
module arm(input  logic        clk, reset,
           output logic [31:0] PC,
           input  logic [31:0] Instr,
           output logic        MemWrite,
           output logic [31:0] ALUResult, WriteData,
           input  logic [31:0] ReadData);

  logic [3:0] ALUFlags;
  logic       RegWrite, ALUSrc, MemtoReg, PCSrc;
  logic [1:0] RegSrc, ImmSrc, ALUControl;

  controller u_ctrl(clk, reset, Instr[31:12], ALUFlags,
                    RegSrc, RegWrite, ImmSrc, ALUSrc, ALUControl,
                    MemWrite, MemtoReg, PCSrc);
  datapath   u_dp(clk, reset, RegSrc, RegWrite, ImmSrc, ALUSrc, ALUControl,
                  MemtoReg, PCSrc, ALUFlags, PC, Instr,
                  ALUResult, WriteData, ReadData);
endmodule

module controller(input  logic        clk, reset,
                  input  logic [31:12] Instr,
                  input  logic [3:0]  ALUFlags,
                  output logic [1:0]  RegSrc,
                  output logic        RegWrite,
                  output logic [1:0]  ImmSrc,
                  output logic        ALUSrc,
                  output logic [1:0]  ALUControl,
                  output logic        MemWrite, MemtoReg, PCSrc);

  logic [1:0] FlagW;
  logic       PCS, RegW, MemW;

  decoder  u_dec(Instr[27:26], Instr[25:20], Instr[15:12],
                 FlagW, PCS, RegW, MemW,
                 MemtoReg, ALUSrc, ImmSrc, RegSrc, ALUControl);
  condlogic u_cl(clk, reset, Instr[31:28], ALUFlags,
                 FlagW, PCS, RegW, MemW,
                 PCSrc, RegWrite, MemWrite);
endmodule

module decoder(input  logic [1:0] Op,
               input  logic [5:0] Funct,
               input  logic [3:0] Rd,
               output logic [1:0] FlagW,
               output logic       PCS, RegW, MemW,
               output logic       MemtoReg, ALUSrc,
               output logic [1:0] ImmSrc, RegSrc, ALUControl);

  logic [9:0] controls;
  logic       Branch, ALUOp;

  // Main decoder
  always_comb
    casex (Op)
      2'b00: if (Funct[5]) controls = 10'b0000101001; // DP immediate
             else          controls = 10'b0000001001; // DP register
      2'b01: if (Funct[0]) controls = 10'b0001111000; // LDR
             else          controls = 10'b1001110100; // STR
      2'b10:               controls = 10'b0110100010; // B
      default:             controls = 10'bx;
    endcase

  assign {RegSrc, ImmSrc, ALUSrc, MemtoReg,
          RegW, MemW, Branch, ALUOp} = controls;

  // ALU decoder
  always_comb
    if (ALUOp) begin
      case (Funct[4:1])
        4'b0100: ALUControl = 2'b00;  // ADD
        4'b0010: ALUControl = 2'b01;  // SUB
        4'b0000: ALUControl = 2'b10;  // AND
        4'b1100: ALUControl = 2'b11;  // ORR
        default: ALUControl = 2'bx;
      endcase
`ifdef BUG_FLAGS_IGNORE_S
      // fault: flags are updated even when the S bit is 0
      FlagW[1] = 1'b1;
      FlagW[0] = (ALUControl == 2'b00 | ALUControl == 2'b01);
`else
      FlagW[1] = Funct[0];
      FlagW[0] = Funct[0] & (ALUControl == 2'b00 | ALUControl == 2'b01);
`endif
    end else begin
      ALUControl = 2'b00;
      FlagW      = 2'b00;
    end

  assign PCS = ((Rd == 4'b1111) & RegW) | Branch;
endmodule

module condlogic(input  logic       clk, reset,
                 input  logic [3:0] Cond,
                 input  logic [3:0] ALUFlags,
                 input  logic [1:0] FlagW,
                 input  logic       PCS, RegW, MemW,
                 output logic       PCSrc, RegWrite, MemWrite);

  logic [1:0] FlagWrite;
  logic [3:0] Flags;       // {N, Z, C, V}
  logic       CondEx;

  flopenr #(2) flagreg1(clk, reset, FlagWrite[1], ALUFlags[3:2], Flags[3:2]);
  flopenr #(2) flagreg0(clk, reset, FlagWrite[0], ALUFlags[1:0], Flags[1:0]);

  condcheck cc(Cond, Flags, CondEx);

  assign FlagWrite = FlagW & {2{CondEx}};
  assign RegWrite  = RegW  & CondEx;
  assign MemWrite  = MemW  & CondEx;
  assign PCSrc     = PCS   & CondEx;
endmodule

module condcheck(input  logic [3:0] Cond,
                 input  logic [3:0] Flags,
                 output logic       CondEx);

  logic neg, zero, carry, overflow, ge;

  assign {neg, zero, carry, overflow} = Flags;
  assign ge = (neg == overflow);

  always_comb
    case (Cond)
`ifdef BUG_BEQ_INVERT
      4'b0000: CondEx = ~zero;              // fault: EQ inverted
`else
      4'b0000: CondEx = zero;               // EQ
`endif
      4'b0001: CondEx = ~zero;              // NE
      4'b0010: CondEx = carry;              // CS
      4'b0011: CondEx = ~carry;             // CC
      4'b0100: CondEx = neg;                // MI
      4'b0101: CondEx = ~neg;               // PL
      4'b0110: CondEx = overflow;           // VS
      4'b0111: CondEx = ~overflow;          // VC
      4'b1000: CondEx = carry & ~zero;      // HI
      4'b1001: CondEx = ~(carry & ~zero);   // LS
      4'b1010: CondEx = ge;                 // GE
      4'b1011: CondEx = ~ge;                // LT
      4'b1100: CondEx = ~zero & ge;         // GT
      4'b1101: CondEx = ~(~zero & ge);      // LE
      4'b1110: CondEx = 1'b1;               // Always
      default: CondEx = 1'bx;
    endcase
endmodule
