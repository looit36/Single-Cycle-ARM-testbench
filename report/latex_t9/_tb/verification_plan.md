# Phần B – Verification Plan / Test Plan

## B.1 Yêu cầu cần kiểm chứng (requirement)

| ID | Yêu cầu | Cách kiểm tra (Scoreboard so với Reference Model) |
|---|---|---|
| REQ-ADD | ADD ghi `Rn+Op2` vào `Rd` đúng; cập nhật NZCV khi S=1 | `RegWrite.addr/data`, `FLAGS`, trạng thái R0–R14 |
| REQ-SUB | SUB ghi `Rn−Op2` vào `Rd`; C = not-borrow, V = tràn có dấu | như trên |
| REQ-AND / REQ-ORR | AND, ORR từng bit; S=1 chỉ đổi N,Z (C,V giữ nguyên) | như trên |
| REQ-LDR | `LDR` đọc đúng địa chỉ `Rn+imm12`, đúng dữ liệu, ghi đúng `Rd` | `MemRead.addr/data`, `RegWrite.*` |
| REQ-STR | `STR` có `MemWrite`, đúng địa chỉ, đúng dữ liệu; không ghi thanh ghi | `MemWrite.*`, `RegWrite=0`, so sánh toàn bộ Data Memory |
| REQ-BEQ | Nhánh theo cờ Z; `PCnext = PC+8+4·off` khi taken, `PC+4` khi not-taken | `NextPC`, `PC` chu kỳ kế tiếp, lệnh bị bỏ qua không có tác dụng phụ |
| REQ-FLAGS | Lệnh không có S không đổi cờ; cờ được giữ giữa các lệnh | `FLAGS(NZCV)` mỗi chu kỳ |
| REQ-PC / REQ-BACKWARD | PC tuần tự +4; nhánh tiến/lùi, nhảy xa | `PC`, `NextPC` |
| REQ-OPZERO / REQ-OPEQ / REQ-PATTERN / REQ-BOUNDARY | Toán hạng 0, bằng nhau, mẫu bit 0/1/xen kẽ, giá trị biên (0x7FFFFFFF, 0x80000000, −1) | như các yêu cầu trên |
| REQ-DEST / REQ-RAW | Mọi thanh ghi R0–R14 là đích hợp lệ; kết quả lệnh trước dùng cho lệnh sau | trạng thái thanh ghi, `RegWrite.*` |
| REQ-MEMADDR / REQ-OVERWRITE | Nhiều địa chỉ (0x00…0xFC), ghi đè, đọc lại | `MemWrite/MemRead.addr`, trạng thái dmem |
| REQ-INTEG | Chương trình đủ 7 lệnh, dữ liệu truyền giữa các lệnh | trạng thái cuối khớp Reference Model |
| REQ-RESET / REQ-SEQ | Reset đưa PC=0 và NZCV=0; chạy lại chương trình sau reset | `PC`, `FLAGS`, kết quả chạy lại |
| REQ-RANDOM | Chương trình ngẫu nhiên có ràng buộc (ALU, LDR/STR, BEQ) | toàn bộ các kiểm tra trên |

## B.2 Quy ước chung của mọi test

- **Input**: nội dung `R0–R14` và Data Memory ban đầu do test khai báo (nạp trực tiếp vào DUT và Reference Model).
  Mọi thanh ghi/ô nhớ không khai báo = 0. Mỗi test bắt đầu bằng một xung reset (PC=0, NZCV=0).
- **Kết thúc test**: chương trình kết thúc bằng `B .` (`EAFFFFFE`). Khi Reference Model thực thi lệnh này, test dừng
  (watchdog: 400 chu kỳ → FAIL "TIMEOUT").
- **Tiêu chí PASS** (áp dụng cho mọi test): *tất cả* kiểm tra sau đều đúng ở *mọi* chu kỳ: PC, từ lệnh,
  R0–R14, NZCV, toàn bộ 64 ô Data Memory (trạng thái trước lệnh), RegWrite (en/addr/data), MemWrite (en/addr/data),
  MemRead (addr/data), NextPC; cộng với so sánh trạng thái cuối. Bất kỳ sai khác nào → FAIL kèm giá trị DUT/EXPECTED.
- Lệnh "poison" (ví dụ `ADD R12,R12,#1` sau BEQ taken) đặt ở chỗ phải bị bỏ qua; nếu CPU thực thi nhầm, trạng thái R12 sai → FAIL.

## B.3 Bảng test case

Cột "Kỳ vọng chính" là giá trị tính tay độc lập với mô phỏng (một số test chỉ nêu ý nghĩa vì giá trị do Reference Model tính).

| # | Test | Mục tiêu | Dữ liệu vào | Chuỗi lệnh (tóm tắt) | Kỳ vọng chính | Yêu cầu |
|---|---|---|---|---|---|---|
| 1 | `ADD_SUB_ZERO` | Toán hạng 0 | R1=R2=0, R3=0xF0, R4=0x7FFFFFFF | `ADD R5,R1,R2` (0+0), `ADD R6,R3,R1`, `ADD R7,R1,R3`, `SUB R8,R3,R1`, `SUB R9,R1,R1`, `ADDS R10,R1,#0`, `SUB R11,R3,#0`, `SUBS R12,R1,R3` | R5=0, R6=R7=R8=0xF0, R9=0, R10=0, R11=0xF0, R12=0xFFFFFF10, N=1 | ADD, SUB, OPZERO |
| 2 | `ADD_SUB_EQUAL` | Hai toán hạng bằng nhau | R1=R2=0x12345678, R3=−1, R4=0x80000000 | `SUB`, `SUBS` (Z=1,C=1), `ADD`, `ADDS R8,R3,R3`, `SUBS R9,R4,R4`, `ADD R10,R4,R4` | R5=R6=0, R7=0x2468ACF0, R8=0xFFFFFFFE (N,C), R9=0, R10=0 | ADD, SUB, OPEQ |
| 3 | `ADD_SUB_SIGNED_BOUNDARY` | Số âm, biên, tràn, hằng 8-bit | R1=−1, R2=1, R3=0x80000000, R4=0x7FFFFFFF, R5=−2, R6=100 | 11 lệnh ADD/SUB/ADDS/SUBS (reg & imm) | `ADDS R7,R1,R2`=0 (Z,C); `ADDS R9,R4,R2`=0x80000000 (N,V); `SUBS R10,R3,R2`=0x7FFFFFFF (C,V); `ADDS R12,R3,R3`=0 (Z,C,V) | ADD, SUB, BOUNDARY |
| 4 | `ADD_SUB_ALL_DEST` | Ghi đúng mọi thanh ghi đích | R1=0x11111111, R2=0x22222222 | `ADD/SUB Rk` cho k=0,3..14, rồi đích = nguồn (R1, R2) | R0, R4, R6… = 0x33333333; R3, R5… = 0x11111111; | ADD, SUB, DEST |
| 5 | `ADD_SUB_RAW_CHAIN` | Phụ thuộc dữ liệu liên tiếp | R1=1, R2=2 | 8 lệnh, mỗi lệnh dùng kết quả lệnh trước | R1=6, R2=4, R3=0 → …, trạng thái cuối khớp model | ADD, SUB, RAW |
| 6 | `LOGIC_PATTERNS` | Mẫu 0, 1, xen kẽ | R1=0, R2=0xFFFFFFFF, R3=0xAAAAAAAA, R4=0x55555555, R5=0xFFFF, R6=0x80000001, R7=0xF0F0F0F0 | AND/ORR/ANDS/ORRS nhiều tổ hợp, đích R0 | `AND R8,R2,R3`=0xAAAAAAAA; `ORR R9,R3,R4`=0xFFFFFFFF; `AND R10,R3,R4`=0; `ANDS R8,R6,R2` → N=1; `ORRS R9,R1,R1` → Z=1 | AND, ORR, PATTERN |
| 7 | `LOGIC_IMM_ONE_OPERAND` | Chỉ một toán hạng có bit 1, hằng 8-bit | R1=0xDEADBEEF, R2=0 | `ANDI/ORRI/ANDSI/ORRSI`, `AND R9,R1,R2`, `ORR R10,R2,R1` | R3=0xEF, R4=0xA5, R5=0, R6=0xDEADBEFF, R9=0, R10=0xDEADBEEF | AND, ORR, OPZERO |
| 8 | `MEM_LD_BASIC` | LDR nhiều địa chỉ, mẫu dữ liệu, base ≠ 0 | dmem[0..7], [16], [32], [63] khác nhau (0, 0xDEADBEEF, 0xAAAAAAAA, 0x55555555, 0xFFFFFFFF, …), R10=0x40 | 13 `LDR` (offset 0…252, base R0 hoặc R10) | mỗi `Rd` = đúng từ nhớ; R9=0xCAFEF00D (0xFC), R12=0x0BADF00D (0x80) | LDR, MEMADDR, PATTERN |
| 9 | `MEM_ST_OVERWRITE_READBACK` | STR, ghi đè, đọc lại | dmem toàn "poison" 0xA5A5_00xx; R1..R6 = mẫu | 5 `STR`, 2 `LDR`, 2 `STR` ghi đè, 5 `LDR` | R7=0x11111111, R8=0x22222222, sau ghi đè R9=0x55555555, R11=0xAAAAAAAA, R12=0 (ghi 0 đè poison) | STR, LDR, OVERWRITE |
| 10 | `MEM_ADDR_SWEEP` | Quét địa chỉ 0x00…0xFC | R1..R13 = giá trị khác nhau | 13 `STR` tới 13 địa chỉ (gồm 0x7C, 0x80, 0xFC) + 13 `LDR` đọc lại | mỗi `LDR` trả đúng giá trị đã ghi; không "alias" giữa 0x00/0x80, 0x7C/0xFC | STR, LDR, MEMADDR |
| 11 | `BRANCH_BEQ_TAKEN` | BEQ taken, nhảy qua 1 và 4 lệnh | R1=R2=5 | `SUBS`(Z=1), `BEQ`→+1, poison, `ADD`, `BEQ`→+4, 4×poison, `ADD` | R12=0 (mọi poison bị bỏ qua), R5=10, R6=12 | BEQ, TAKEN, PC |
| 12 | `BRANCH_BEQ_NOT_TAKEN` | BEQ not-taken (3 lần, cờ từ SUBS/ANDS) | R1=5, R2=6 | `SUBS`(Z=0), `BEQ`, lệnh thân… | R12=R11=R10=1 (lệnh sau BEQ vẫn chạy), R9=1 | BEQ, NOTTAKEN |
| 13 | `BRANCH_FLAG_PERSIST` | Lệnh không-S không đổi cờ | R1=R2=9, R3=1 | `SUBS`(Z=1) → `ADD`,`ORR` không S → `BEQ` taken; `SUBS`(Z=0) → `SUB` kết quả 0, `AND` kết quả 0 không S → `BEQ` not-taken | taken lần 1 (R12=0), not-taken lần 2 (R11=1) | BEQ, FLAGS |
| 14 | `BRANCH_LOOP_BACKWARD` | Vòng lặp đếm: BEQ not-taken ×2 rồi taken | R1=3 | `SUBS R1,R1,#1`, `ADD R2,R2,#10`, `BEQ` thoát, `B` lùi | R1=0, R2=30, R3=30 | BEQ, BACKWARD |
| 15 | `BRANCH_BEQ_BACKWARD_TAKEN` | BEQ taken với offset âm | R1=0 | `B` qua thân, `SUBS`(Z=1), `BEQ` lùi vào thân, `B` ra | R10=1, R11=1, R4=0 | BEQ, BACKWARD |
| 16 | `INTEG_BOOK_TAKEN` | Chương trình đề bài: ADD→SUB→AND→ORR→STR→LDR→SUBS+BEQ taken | R2=0x0F0F0F0F, R3=0x00FF00FF | 10 lệnh (`STR/LDR [R0,#0x20]`) | R1=0x100E100E, R4=R2, R5=0x000E000E, R6=R7=0x0F0F0F0F, R8=0, BEQ taken, R12=0, R9=0x1E1E1E1E | INTEG, TAKEN |
| 17 | `INTEG_BOOK_NOT_TAKEN` | Như 16 nhưng LDR từ địa chỉ khác → BEQ not-taken | dmem[9]=0x13572468 | `LDR R7,[R0,#0x24]` | R7=0x13572468, Z=0, R12=1 | INTEG, NOTTAKEN |
| 18 | `INTEG_DATA_FLOW` | Tổng mảng + tự kiểm tra | dmem[0..5]=1..6 | 6 `LDR`, 5 `ADD`, `STR`, `LDR`, `SUBS #21`, `BEQ`, `ORR`, `AND` | R3=R4=21, R5=0, BEQ taken, R12=0 | INTEG, RAW |
| 19–21 | `RANDOM_1/2/3` | Ngẫu nhiên có ràng buộc (3 seed cố định) | 14 thanh ghi + 64 ô nhớ ngẫu nhiên | 48 lệnh: ADD/SUB/AND/ORR (reg/imm, S ngẫu nhiên), LDR/STR (base R0), BEQ nhảy qua 1 lệnh | khớp Reference Model | RANDOM, INTEG |
| 22 | `RESET_MID_RETAIN` | Reset giữa chương trình; thanh ghi/bộ nhớ giữ nguyên, chạy lại từ PC=0 | chuỗi ADD/SUB/STR/LDR/ORR | xung reset sau lệnh thứ 3 | PC=0, NZCV=0 ngay sau reset; chạy lại cho kết quả khác (trạng thái cũ còn) và khớp model | RESET, SEQ |
| 23 | `RESET_MID_REINIT` | Reset giữa chừng + nạp lại dữ liệu ("khởi tạo lại và chạy lại") | như trên | reset sau lệnh thứ 4, nạp lại R/dmem | kết quả cuối = chạy sạch | RESET, SEQ |
| 24 | `RESET_FLAGS_CLEAR` | Reset phải xoá cờ Z | R1=7 | `BEQ` (PC=0) / `ADD` / `SUBS`(Z=1) / `ADD`×2; reset sau lệnh thứ 4 | lần chạy lại: `BEQ` ở PC=0 phải **not-taken** (Z=0) → R10=2 cuối cùng | RESET, FLAGS, BEQ |

Ghi chú: các giá trị nêu "tại lệnh" (ví dụ `ADDS R7,R1,R2`=0 ở test 3) là kết quả của chính lệnh đó, thanh ghi có thể bị lệnh sau
ghi đè trong trạng thái cuối. Các giá trị trên đã được đối chiếu với dòng `final DUT regs` của từng test trong `results/simulation.log`.

## B.4 Ma trận truy vết yêu cầu → test

| Yêu cầu | Test |
|---|---|
| REQ-ADD / REQ-SUB | 1, 2, 3, 4, 5, 13, 14, 16, 17, 18, 19–21 |
| REQ-AND / REQ-ORR | 6, 7, 16, 17, 18, 19–21 |
| REQ-LDR | 8, 9, 10, 16, 17, 18, 19–21, 22, 23 |
| REQ-STR | 9, 10, 16, 17, 18, 19–21, 22, 23 |
| REQ-BEQ taken | 11, 13, 14, 15, 16, 18, 19–21 |
| REQ-BEQ not-taken | 12, 13, 14, 17, 24, 19–21 |
| REQ-FLAGS | 3, 13, 24 |
| REQ-INTEG | 16, 17, 18, 19–21 |
| REQ-RESET / REQ-SEQ | 22, 23, 24 (và xung reset đầu mỗi test) |

## B.5 Coverage cần theo dõi và ngưỡng

Các bin được tăng từ lệnh **đã thực thi và đã được Scoreboard kiểm tra** (`tb/coverage.sv`); kết quả thực tế ở
`results/coverage_summary.txt`.

| Mục | Yêu cầu tối thiểu | Bin |
|---|---|---|
| Instruction | 7/7 lệnh | ADD, SUB, AND, ORR, LDR, STR, BEQ (+ dạng reg/imm/S) |
| Branch | BEQ taken và not-taken | taken, not-taken, tiến, tiến xa, lùi, `B` always |
| Memory | LD và ST, nhiều địa chỉ, nhiều mẫu dữ liệu | số từ đọc/ghi khác nhau, địa chỉ 0x00 & 0xFC, dữ liệu 0/1s/xen kẽ/khác, ghi đè, LDR-sau-STR |
| Operand | 0, bằng/khác nhau, mẫu bit | A=0, B=0, cả hai 0, bằng, khác, 0xFFFFFFFF, xen kẽ, đúng một toán hạng 0, MSB=1, carry, overflow, kết quả 0/âm |
| Integration | ≥ 1 chương trình nhiều loại lệnh | số chương trình thực thi đủ 7 loại lệnh, phụ thuộc RAW, số xung reset |
