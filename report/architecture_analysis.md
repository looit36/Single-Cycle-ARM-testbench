# Phần A – Phân tích kiến trúc CPU ARM Single-Cycle (7 lệnh)

DUT là bộ xử lý ARM Single-Cycle trong sách *Digital Design and Computer Architecture – ARM Edition*
(Harris & Harris, Ch.7), nằm trong `rtl/`. Một lệnh được thực thi trọn vẹn trong **một chu kỳ clock**:
tại sườn lên, PC, thanh ghi đích, Data Memory và cờ trạng thái được cập nhật đồng thời.

## A.1 Danh sách tín hiệu và khối

| Khối (file) | Vai trò | Tín hiệu chính |
|---|---|---|
| `top` (`rtl/top.sv`) | Nối CPU với bộ nhớ | `clk, reset` → `WriteData, DataAdr, MemWrite` |
| `imem` | Instruction Memory 64 từ, đọc bất đồng bộ | `a = PC` → `rd = Instr` (chỉ số = `PC[7:2]`) |
| `dmem` | Data Memory 64 từ, đọc bất đồng bộ, ghi đồng bộ | `a = ALUResult`, `wd = WriteData`, `we = MemWrite` → `rd = ReadData` |
| `controller` = `decoder` + `condlogic` | Giải mã lệnh, kiểm tra điều kiện, giữ cờ NZCV | `Instr[31:12]`, `ALUFlags` → `RegSrc, ImmSrc, ALUSrc, ALUControl, MemtoReg, RegWrite, MemWrite, PCSrc` |
| `datapath` | PC, Register File, ALU, mux | `PC, PCNext, PCPlus4, PCPlus8, SrcA, SrcB, ExtImm, ALUResult, Result` |
| `regfile` | 15 thanh ghi R0–R14, 2 cổng đọc + 1 cổng ghi; R15 = `PC+8` | `ra1, ra2, wa3, wd3, we3, r15` |
| `alu` | ADD/SUB/AND/ORR + cờ NZCV | `ALUControl[1:0]` = 00 ADD, 01 SUB, 10 AND, 11 ORR |
| `extend` | Mở rộng hằng | `ImmSrc` = 00: imm8, 01: imm12, 10: imm24<<2 (có dấu) |
| `flopr`, `flopenr` | PC (reset bất đồng bộ), thanh ghi cờ (có enable) | `FlagWrite` là enable của thanh ghi cờ |

## A.2 Mã hoá lệnh (32 bit) của 7 lệnh

| Nhóm | Bit 31:28 | 27:26 | Các trường còn lại | Ghi chú |
|---|---|---|---|---|
| Data-processing (ADD, SUB, AND, ORR) | cond | `00` | `I`[25], `cmd`[24:21], `S`[20], `Rn`[19:16], `Rd`[15:12], `Src2`[11:0] | `cmd`: AND=0000, SUB=0010, ADD=0100, ORR=1100. `I=0`: `Rm`=Src2[3:0] (không dịch); `I=1`: imm8 = Src2[7:0] |
| Memory (LDR, STR) | cond | `01` | `I`[25]=0, `P`=1, `U`=1, `B`=0, `W`=0, `L`[20] (1=LDR, 0=STR), `Rn`, `Rd`, `imm12` | địa chỉ = `Rn + imm12` |
| Branch (B, BEQ) | cond | `10` | `1`[25], `L`[24]=0, `imm24`[23:0] | đích = `PC + 8 + 4·SignExt(imm24)` |

`cond` = `1110` (AL – luôn thực hiện) hoặc `0000` (EQ – chỉ khi cờ Z = 1).
**BEQ** chính là lệnh B với `cond = EQ`; ARM không có lệnh "so sánh rồi nhảy" như `BEQ R6,R7,LABEL` của
đề minh họa. Vì bộ decoder của sách không hỗ trợ `CMP` (cmd `1010` cho `ALUControl = x`), nhóm dùng
`SUBS Rtmp, Ra, Rb` (S = 1) để đặt cờ Z rồi `BEQ` – đúng quy ước "cú pháp/mã hoá/PC theo giáo trình".

Ví dụ: `ADD R1,R2,R3` = `E0821003`; `LDR R7,[R0,#0x20]` = `E5907020`; `STR R6,[R0,#0x20]` = `E5806020`;
`BEQ +0` = `0A000000`; `B .` (halt) = `EAFFFFFE`.

## A.3 Bộ giải mã (Main Decoder + ALU Decoder)

`controls = {RegSrc[1:0], ImmSrc[1:0], ALUSrc, MemtoReg, RegW, MemW, Branch, ALUOp}`

| Lệnh | Op | RegSrc | ImmSrc | ALUSrc | MemtoReg | RegW | MemW | Branch | ALUOp |
|---|---|---|---|---|---|---|---|---|---|
| DP, `I=0` (ADD/SUB/AND/ORR reg) | 00 | 00 | 00 | 0 | 0 | 1 | 0 | 0 | 1 |
| DP, `I=1` (…imm) | 00 | 00 | 00 | 1 | 0 | 1 | 0 | 0 | 1 |
| LDR | 01 | 00 | 01 | 1 | 1 | 1 | 0 | 0 | 0 |
| STR | 01 | 10 | 01 | 1 | x (1) | 0 | 1 | 0 | 0 |
| B / BEQ | 10 | 01 | 10 | 1 | 0 | 0 | 0 | 1 | 0 |

- `ALUOp = 1` → `ALUControl` theo `Funct[4:1]` (ADD 00, SUB 01, AND 10, ORR 11); `ALUOp = 0` → ADD (tính địa chỉ / đích nhánh).
- `FlagW[1] = S` (cập nhật N,Z); `FlagW[0] = S & (ADD|SUB)` (cập nhật C,V). Lệnh logic **không** thay đổi C, V.
- `condlogic`: `CondEx = condcheck(Cond, Flags)`; `RegWrite = RegW & CondEx`, `MemWrite = MemW & CondEx`,
  `PCSrc = (Branch | (Rd==15 & RegW)) & CondEx`, `FlagWrite = FlagW & CondEx`.
- `RegSrc[0]` = 1 (nhánh) chọn `RA1 = R15` để lấy `PC+8`; `RegSrc[1]` = 1 (STR) chọn `RA2 = Rd` để lấy dữ liệu cần ghi.

## A.4 Luồng thực thi trong một chu kỳ

1. **Fetch**: `Instr = imem[PC]`; `PCPlus4 = PC+4`, `PCPlus8 = PC+8`.
2. **Decode**: decoder sinh tín hiệu điều khiển; `RA1/RA2` chọn thanh ghi nguồn; `extend` tạo `ExtImm`.
3. **Execute**: `SrcA = RF[RA1]` (hoặc `PC+8`), `SrcB = ALUSrc ? ExtImm : RF[RA2]`; ALU cho `ALUResult` và `ALUFlags`.
4. **Memory**: `LDR`: `ReadData = dmem[ALUResult]`; `STR`: nếu `MemWrite`, `dmem[ALUResult] <= WriteData` (sườn lên).
5. **Write-back**: `Result = MemtoReg ? ReadData : ALUResult`; nếu `RegWrite`, `RF[Rd] <= Result`.
6. **Next PC**: `PCNext = PCSrc ? Result : PCPlus4`. Với nhánh, `Result = ALUResult = (PC+8) + (imm24<<2)`.

| Lệnh | Quan sát khi kiểm chứng |
|---|---|
| ADD/SUB/AND/ORR | `RegWrite=1`, `Rd`, `Result`, cờ NZCV nếu `S=1` |
| LDR | `DataAdr = Rn+imm12`, `ReadData`, `Result = ReadData` ghi vào `Rd` |
| STR | `MemWrite=1`, `DataAdr`, `WriteData = RF[Rd]`, không ghi thanh ghi |
| BEQ | `Flags.Z`, `PCSrc`, `PCNext` (= `PC+4` hoặc đích nhánh) |

## A.5 Quan hệ với kiến thức Chương 5–7 (cho phần vấn đáp)

| Chương | Khối trong CPU | Điều cần kiểm tra |
|---|---|---|
| Ch.5 Arithmetic | `alu`, `adder` (PC+4, PC+8) | kết quả, cờ N/Z/C/V, toán hạng 0, tràn số |
| Ch.5 Sequential | `flopr` (PC), `flopenr` (cờ) | reset đưa PC/cờ về 0, chỉ cập nhật đúng lúc (enable) |
| Ch.5 Memory arrays | `regfile`, `imem`, `dmem` | đọc/ghi đúng địa chỉ, ghi đè, R15 = PC+8 |
| Ch.5 Logic arrays | decoder (bảng `controls`) | mỗi lệnh ra đúng tổ hợp tín hiệu điều khiển |
| Ch.6 Machine language / addressing | trường lệnh, `extend` | register, immediate, base+offset, PC-relative |
| Ch.7 Single-cycle | `datapath` + `controller` | trạng thái kiến trúc sau mỗi lệnh khớp ISA |

## A.6 Giới hạn của DUT (rút ra từ việc đọc RTL – ảnh hưởng đến phạm vi test)

- Hằng số dạng ARM có **rotate** không được hỗ trợ: `extend` chỉ lấy `Instr[7:0]` → test chỉ dùng `rot = 0`.
- Bit `U` (cộng/trừ offset), `P`, `W`, `B` của LDR/STR bị bỏ qua (luôn cộng offset dương) → test chỉ dùng offset dương.
- Toán hạng thanh ghi có dịch (`shamt`, `sh`) không được hỗ trợ → test dùng `shamt = 0`.
- Điều kiện thực thi: RTL hiện thực đủ 15 điều kiện, nhưng dự án chỉ kiểm chứng AL và EQ.
- `regfile` và `dmem` **không có reset**; reset chỉ xoá PC và các cờ NZCV.
- Data Memory 64 từ (địa chỉ 0x00–0xFC); địa chỉ ngoài vùng cho dữ liệu `x`.
