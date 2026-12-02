`timescale 1ns/1ps
// ===========================================================================
// simple_tb : testbench don gian, 1 file, khong package / driver / scoreboard.
//
// Cach lam:
//   1. Viet chuong trinh (ma may hex) vao bo nho lenh.
//   2. Dat gia tri ban dau cho R1, R2.
//   3. Chay het chuong trinh.
//   4. So sanh ket qua (thanh ghi, bo nho) voi gia tri tinh tay.
//
// Lenh dung de test: ADD, SUB, AND, ORR, STR, LDR, SUBS (dat co Z), BEQ
// ===========================================================================
module simple_tb;

  logic        clk, reset;
  logic [31:0] WriteData, DataAdr;
  logic        MemWrite;

  top dut(clk, reset, WriteData, DataAdr, MemWrite);

  // Clock chu ky 10 ns
  initial clk = 0;
  always #5 clk = ~clk;

  // Dem so loi
  int errors = 0;

  // So sanh 1 thanh ghi voi gia tri mong doi
  task check_reg(input int r, input logic [31:0] expected);
    logic [31:0] got;
    got = dut.u_arm.u_dp.u_rf.rf[r];
    if (got === expected) $display("PASS  R%0d = %0d", r, got);
    else begin
      $display("FAIL  R%0d = %0d, mong doi %0d", r, got, expected);
      errors++;
    end
  endtask

  // So sanh 1 o nho du lieu (chi so tu, khong phai dia chi byte)
  task check_mem(input int word, input logic [31:0] expected);
    logic [31:0] got;
    got = dut.u_dmem.RAM[word];
    if (got === expected) $display("PASS  MEM[%0d] = %0d", word, got);
    else begin
      $display("FAIL  MEM[%0d] = %0d, mong doi %0d", word, got, expected);
      errors++;
    end
  endtask

  initial begin
    // ---- 1) Chuong trinh: R1 = 12, R2 = 10 ----
    for (int i = 0; i < 64; i++) begin
      dut.u_imem.RAM[i] = 32'hEAFFFFFE;   // mac dinh: "B ." (dung lai)
      dut.u_dmem.RAM[i] = 32'h0;
    end
    dut.u_imem.RAM[0]  = 32'hE0815002;    // ADD  R5, R1, R2      -> 22
    dut.u_imem.RAM[1]  = 32'hE0416002;    // SUB  R6, R1, R2      -> 2
    dut.u_imem.RAM[2]  = 32'hE0017002;    // AND  R7, R1, R2      -> 8
    dut.u_imem.RAM[3]  = 32'hE1818002;    // ORR  R8, R1, R2      -> 14
    dut.u_imem.RAM[4]  = 32'hE5805004;    // STR  R5, [R0, #4]    -> MEM[1] = 22
    dut.u_imem.RAM[5]  = 32'hE5909004;    // LDR  R9, [R0, #4]    -> R9 = 22
    dut.u_imem.RAM[6]  = 32'hE0514001;    // SUBS R4, R1, R1      -> 0, Z = 1
    dut.u_imem.RAM[7]  = 32'h0A000000;    // BEQ  +1 (Z=1 nen nhay, bo qua lenh ke tiep)
    dut.u_imem.RAM[8]  = 32'hE28AA001;    // ADD  R10, R10, #1    -> BI BO QUA
    dut.u_imem.RAM[9]  = 32'hE081B002;    // ADD  R11, R1, R2     -> 22
    dut.u_imem.RAM[10] = 32'hEAFFFFFE;    // B .  (dung)

    // ---- 2) Reset (nam giua 2 canh clock) ----
    reset = 0;
    #6 reset = 1;
    #3 reset = 0;

    // ---- 3) Dat gia tri ban dau cho thanh ghi ----
    for (int i = 0; i < 15; i++) dut.u_arm.u_dp.u_rf.rf[i] = 32'h0;
    dut.u_arm.u_dp.u_rf.rf[1] = 12;
    dut.u_arm.u_dp.u_rf.rf[2] = 10;

    // ---- 4) Chay: 11 lenh, du them vai chu ky ----
    repeat (15) @(posedge clk);
    #1;

    // ---- 5) Kiem tra ket qua ----
    $display("---- KET QUA ----");
    check_reg(5, 22);     // ADD
    check_reg(6, 2);      // SUB
    check_reg(7, 8);      // AND
    check_reg(8, 14);     // ORR
    check_mem(1, 22);     // STR
    check_reg(9, 22);     // LDR
    check_reg(4, 0);      // SUBS
    check_reg(10, 0);     // lenh sau BEQ phai bi bo qua
    check_reg(11, 22);    // lenh sau khi nhay

    if (errors == 0) $display("==> TAT CA PASS");
    else             $display("==> CO %0d LOI", errors);
    $finish;
  end

endmodule
