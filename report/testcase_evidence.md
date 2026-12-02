# Minh chứng Chi tiết các Test Case Tiêu biểu

Tài liệu này trình bày đặc tả chi tiết và minh chứng log mô phỏng (trích nguyên văn từ `report/_evidence_extract.txt`) cho 7 test case tiêu biểu bao phủ các nhóm kiểm chứng: số học có dấu/biên, logic, bộ nhớ, rẽ nhánh `BEQ` (taken/not-taken), chương trình tích hợp đủ 7 lệnh, và reset xóa cờ.

---

## 1. `ADD_SUB_SIGNED_BOUNDARY`

- **Mục tiêu**: Kiểm chứng lệnh `ADD`, `SUB`, `ADDS`, `SUBS` (dạng thanh ghi và hằng số 8-bit) với số âm, giá trị biên có dấu (`0x7FFFFFFF`, `0x80000000`, `-1 = 0xFFFFFFFF`), và cập nhật chính xác các cờ `N, Z, C, V` khi xảy ra nhớ (carry) hoặc tràn có dấu (signed overflow) (`REQ-ADD`, `REQ-SUB`, `REQ-BOUNDARY`).
- **Dữ liệu đầu vào**:
  - `R1 = 0xFFFFFFFF` (`-1`), `R2 = 0x00000001` (`1`), `R3 = 0x80000000` (`INT_MIN`), `R4 = 0x7FFFFFFF` (`INT_MAX`), `R5 = 0xFFFFFFFE` (`-2`), `R6 = 0x00000064` (`100`).
  - Các thanh ghi còn lại (`R0, R7–R14`) và toàn bộ 64 ô Data Memory khởi tạo bằng `0`. Bắt đầu sau xung reset (`PC = 0x00000000`, `NZCV = 0000`).
- **Chuỗi lệnh** (`tests/test_add_sub/test_add_sub.svh` — `t_add_sub_signed`, 11 lệnh + `B .`):
  1. `0x00`: `ADDS R7, R1, R2` (`-1 + 1`)
  2. `0x04`: `SUBS R8, R2, R1` (`1 - (-1)`)
  3. `0x08`: `ADDS R9, R4, R2` (`0x7FFFFFFF + 1`)
  4. `0x0C`: `SUBS R10, R3, R2` (`0x80000000 - 1`)
  5. `0x10`: `SUB R11, R1, R3` (`-1 - 0x80000000`)
  6. `0x14`: `ADDS R12, R3, R3` (`0x80000000 + 0x80000000`)
  7. `0x18`: `ADD R13, R5, R6` (`-2 + 100`)
  8. `0x1C`: `SUB R14, R6, R5` (`100 - (-2)`)
  9. `0x20`: `ADD R7, R1, #255` (`-1 + 255`)
  10. `0x24`: `SUBS R8, R5, #2` (`-2 - 2`)
  11. `0x28`: `SUB R9, R6, #255` (`100 - 255`)
  12. `0x2C`: `B .` (`0xEAFFFFFE`, dừng test)
- **Kết quả kỳ vọng**:
  - Tại các lệnh đặt cờ biên: `ADDS R7, R1, R2 = 0x00000000` (`Z=1, C=1`); `ADDS R9, R4, R2 = 0x80000000` (`N=1, V=1`); `SUBS R10, R3, R2 = 0x7FFFFFFF` (`C=1, V=1`); `ADDS R12, R3, R3 = 0x00000000` (`Z=1, C=1, V=1`); `SUBS R8, R5, #2 = 0xFFFFFFFC` (`N=1, C=1`).
  - Trạng thái cuối: `R7 = 0x000000FE`, `R8 = 0xFFFFFFFC`, `R9 = 0xFFFFFF65`, `R10 = 0x7FFFFFFF`, `R11 = 0x7FFFFFFF`, `R12 = 0x00000000`, `R13 = 0x00000062`, `R14 = 0x00000066`, `PC = 0x0000002C`, `NZCV = 1010`.
- **Tín hiệu quan sát**: `PC`, `Instr`, `NextPC`, `RegWrite` (`reg_we`, `reg_addr`, `reg_data`), `FLAGS` (`NZCV`), trạng thái `R0–R14` và `MemWrite = 0` ở mỗi chu kỳ.
- **Tiêu chí PASS**: Toàn bộ 12 chu kỳ (11 lệnh + `B .`) khớp 100% với Reference Model ở mọi tín hiệu và trạng thái kiến trúc (`PC`, `Instr`, `R0–R14`, `NZCV`, 64 ô Data Memory, `RegWrite`, `MemWrite`, `MemRead`, `NextPC`), so sánh trạng thái cuối đúng và `errors = 0`.

### Minh chứng

```text
# [SB ] PASS   ADD_SUB_SIGNED_BOUNDARY cyc=1 PC=00000000 ADDS R7, R1, R2
# [SB ] PASS   ADD_SUB_SIGNED_BOUNDARY cyc=3 PC=00000008 ADDS R9, R4, R2
# [SB ] PASS   ADD_SUB_SIGNED_BOUNDARY cyc=4 PC=0000000c SUBS R10, R3, R2
# [SB ] PASS   ADD_SUB_SIGNED_BOUNDARY cyc=6 PC=00000014 ADDS R12, R3, R3
# [SB ] PASS   ADD_SUB_SIGNED_BOUNDARY cyc=10 PC=00000024 SUBS R8, R5, #2
# [SB ] final DUT regs: R0=00000000 R1=ffffffff R2=00000001 R3=80000000 R4=7fffffff R5=fffffffe R6=00000064 R7=000000fe
# [SB ] final DUT regs: R8=fffffffc R9=ffffff65 R10=7fffffff R11=7fffffff R12=00000000 R13=00000062 R14=00000066  PC=0000002c NZCV=1010
# [SB ] TEST ADD_SUB_SIGNED_BOUNDARY      : PASS  (cycles=12 checks=1135 errors=0)
SUMMARY: ADD_SUB_SIGNED_BOUNDARY        PASS         12    1135       0  REQ-ADD,REQ-SUB,REQ-BOUNDARY
```

[Chèn ảnh waveform tại đây]

---

## 2. `LOGIC_PATTERNS`

- **Mục tiêu**: Kiểm chứng các lệnh logic `AND`, `ORR`, `ANDS`, `ORRS` với mẫu bit toàn `0`, toàn `1`, bit xen kẽ (`0xAAAAAAAA`, `0x55555555`), mặt nạ bit, ghi vào thanh ghi đích `R0`, và xác nhận `ANDS`/`ORRS` cập nhật đúng cờ `N, Z` (giữ nguyên `C, V`) (`REQ-AND`, `REQ-ORR`, `REQ-PATTERN`).
- **Dữ liệu đầu vào**:
  - `R1 = 0x00000000`, `R2 = 0xFFFFFFFF`, `R3 = 0xAAAAAAAA`, `R4 = 0x55555555`, `R5 = 0x0000FFFF`, `R6 = 0x80000001`, `R7 = 0xF0F0F0F0`.
  - Các thanh ghi còn lại (`R0, R8–R14`) và 64 ô Data Memory = `0`. Bắt đầu sau xung reset (`PC = 0x00000000`, `NZCV = 0000`).
- **Chuỗi lệnh** (`tests/test_logic/test_logic.svh` — `t_logic_patterns`, 13 lệnh + `B .`):
  1. `0x00`: `AND R8, R2, R3`
  2. `0x04`: `ORR R9, R3, R4`
  3. `0x08`: `AND R10, R3, R4`
  4. `0x0C`: `ORR R11, R1, R1`
  5. `0x10`: `AND R12, R1, R2`
  6. `0x14`: `ORR R13, R1, R5`
  7. `0x18`: `AND R14, R2, R2`
  8. `0x1C`: `ORR R0, R2, R4` (kiểm tra ghi đích `R0`)
  9. `0x20`: `ANDS R8, R6, R2`
  10. `0x24`: `ORRS R9, R1, R1`
  11. `0x28`: `ANDS R10, R7, R5`
  12. `0x2C`: `ORRS R11, R5, R7`
  13. `0x30`: `AND R12, R5, R7`
  14. `0x34`: `B .` (`0xEAFFFFFE`, dừng test)
- **Kết quả kỳ vọng**:
  - Kết quả nổi bật tại lệnh: `AND R8, R2, R3 = 0xAAAAAAAA`; `ORR R9, R3, R4 = 0xFFFFFFFF`; `AND R10, R3, R4 = 0x00000000`; `ANDS R8, R6, R2 = 0x80000001` (`N=1, Z=0`); `ORRS R9, R1, R1 = 0x00000000` (`N=0, Z=1`); `ORRS R11, R5, R7 = 0xF0F0FFFF` (`N=1, Z=0`).
  - Trạng thái cuối: `R0 = 0xFFFFFFFF`, `R8 = 0x80000001`, `R9 = 0x00000000`, `R10 = 0x0000F0F0`, `R11 = 0xF0F0FFFF`, `R12 = 0x0000F0F0`, `R13 = 0x0000FFFF`, `R14 = 0xFFFFFFFF`, `PC = 0x00000034`, `NZCV = 1000`.
- **Tín hiệu quan sát**: `PC`, `Instr`, `NextPC`, `RegWrite` (`reg_we`, `reg_addr`, `reg_data`), `FLAGS` (`NZCV`), trạng thái `R0–R14` và `MemWrite = 0` ở mỗi chu kỳ.
- **Tiêu chí PASS**: Toàn bộ 14 chu kỳ (13 lệnh + `B .`) khớp hoàn toàn với Reference Model ở mọi tín hiệu và trạng thái kiến trúc, trạng thái cuối đúng và `errors = 0`.

### Minh chứng

```text
# [SB ] PASS   LOGIC_PATTERNS cyc=1 PC=00000000 AND R8, R2, R3
# [SB ] PASS   LOGIC_PATTERNS cyc=2 PC=00000004 ORR R9, R3, R4
# [SB ] PASS   LOGIC_PATTERNS cyc=3 PC=00000008 AND R10, R3, R4
# [SB ] PASS   LOGIC_PATTERNS cyc=9 PC=00000020 ANDS R8, R6, R2
# [SB ] PASS   LOGIC_PATTERNS cyc=10 PC=00000024 ORRS R9, R1, R1
# [SB ] PASS   LOGIC_PATTERNS cyc=12 PC=0000002c ORRS R11, R5, R7
# [SB ] final DUT regs: R0=ffffffff R1=00000000 R2=ffffffff R3=aaaaaaaa R4=55555555 R5=0000ffff R6=80000001 R7=f0f0f0f0
# [SB ] final DUT regs: R8=80000001 R9=00000000 R10=0000f0f0 R11=f0f0ffff R12=0000f0f0 R13=0000ffff R14=ffffffff  PC=00000034 NZCV=1000
# [SB ] TEST LOGIC_PATTERNS               : PASS  (cycles=14 checks=1311 errors=0)
SUMMARY: LOGIC_PATTERNS                 PASS         14    1311       0  REQ-AND,REQ-ORR,REQ-PATTERN
```

[Chèn ảnh waveform tại đây]

---

## 3. `MEM_ST_OVERWRITE_READBACK`

- **Mục tiêu**: Kiểm chứng lệnh ghi `STR` và đọc lại `LDR` tại nhiều địa chỉ (bao gồm dùng thanh ghi nền `R10 ≠ 0`), ghi đè dữ liệu mới lên ô nhớ đã ghi (gồm cả ghi `0` đè dữ liệu "poison"), xác nhận `STR` không ghi vào thanh ghi và chỉ cập nhật đúng ô nhớ mục tiêu (`REQ-STR`, `REQ-LDR`, `REQ-OVERWRITE`).
- **Dữ liệu đầu vào**:
  - Data Memory: toàn bộ 64 ô khởi tạo giá trị "poison" `dmem[i] = 0xA5A50000 + i` (`i = 0..63`).
  - Thanh ghi: `R0 = 0x00000000`, `R1 = 0x11111111`, `R2 = 0x22222222`, `R3 = 0xFFFFFFFF`, `R4 = 0x00000000`, `R5 = 0xAAAAAAAA`, `R6 = 0x55555555`, `R10 = 0x00000020`. Các thanh ghi còn lại = `0`. Bắt đầu sau xung reset (`PC = 0x00000000`, `NZCV = 0000`).
- **Chuỗi lệnh** (`tests/test_memory/test_memory.svh` — `t_mem_st_overwrite`, 14 lệnh + `B .`):
  1. `0x00`: `STR R1, [R0, #0]`
  2. `0x04`: `STR R2, [R0, #4]`
  3. `0x08`: `STR R3, [R0, #8]`
  4. `0x0C`: `STR R4, [R0, #12]` (ghi `0` đè poison)
  5. `0x10`: `STR R5, [R10, #0]` (ghi tới địa chỉ `0x20`)
  6. `0x14`: `LDR R7, [R0, #0]` (đọc lại trước khi ghi đè)
  7. `0x18`: `LDR R8, [R0, #4]`
  8. `0x1C`: `STR R6, [R0, #0]` (ghi đè địa chỉ `0x00`)
  9. `0x20`: `STR R5, [R0, #4]` (ghi đè địa chỉ `0x04`)
  10. `0x24`: `LDR R9, [R0, #0]` (đọc lại sau khi ghi đè)
  11. `0x28`: `LDR R11, [R0, #4]`
  12. `0x2C`: `LDR R12, [R0, #12]`
  13. `0x30`: `LDR R13, [R10, #0]`
  14. `0x34`: `LDR R14, [R0, #8]`
  15. `0x38`: `B .` (`0xEAFFFFFE`, dừng test)
- **Kết quả kỳ vọng**:
  - Đọc lại trước ghi đè: `R7 = 0x11111111`, `R8 = 0x22222222`.
  - Đọc lại sau ghi đè: `R9 = 0x55555555` (`0x00`), `R11 = 0xAAAAAAAA` (`0x04`), `R12 = 0x00000000` (`0x0C`, ghi `0` đè poison), `R13 = 0xAAAAAAAA` (`0x20`), `R14 = 0xFFFFFFFF` (`0x08`).
  - Các ô nhớ không bị ghi vẫn giữ nguyên giá trị poison ban đầu; `PC = 0x00000038`, `NZCV = 0000`.
- **Tín hiệu quan sát**: `PC`, `Instr`, `NextPC`, `MemWrite` (`mem_we`, `mem_addr`, `mem_wdata`), `MemRead` (`mem_re`, `mem_addr`, `mem_rdata`), `RegWrite` (`reg_we = 0` khi `STR`, `reg_we = 1` khi `LDR`), trạng thái `R0–R14` và toàn bộ 64 ô Data Memory.
- **Tiêu chí PASS**: Toàn bộ 15 chu kỳ (14 lệnh + `B .`) khớp Reference Model ở mọi tín hiệu đọc/ghi bộ nhớ, thanh ghi và 64 ô Data Memory, `errors = 0`.

### Minh chứng

```text
# [SB ] PASS   MEM_ST_OVERWRITE_READBACK cyc=1 PC=00000000 STR R1, [R0, #0]
# [SB ] PASS   MEM_ST_OVERWRITE_READBACK cyc=4 PC=0000000c STR R4, [R0, #12]
# [SB ] PASS   MEM_ST_OVERWRITE_READBACK cyc=6 PC=00000014 LDR R7, [R0, #0]
# [SB ] PASS   MEM_ST_OVERWRITE_READBACK cyc=8 PC=0000001c STR R6, [R0, #0]
# [SB ] PASS   MEM_ST_OVERWRITE_READBACK cyc=10 PC=00000024 LDR R9, [R0, #0]
# [SB ] PASS   MEM_ST_OVERWRITE_READBACK cyc=12 PC=0000002c LDR R12, [R0, #12]
# [SB ] final DUT regs: R0=00000000 R1=11111111 R2=22222222 R3=ffffffff R4=00000000 R5=aaaaaaaa R6=55555555 R7=11111111
# [SB ] final DUT regs: R8=22222222 R9=55555555 R10=00000020 R11=aaaaaaaa R12=00000000 R13=aaaaaaaa R14=ffffffff  PC=00000038 NZCV=0000
# [SB ] TEST MEM_ST_OVERWRITE_READBACK    : PASS  (cycles=15 checks=1413 errors=0)
SUMMARY: MEM_ST_OVERWRITE_READBACK      PASS         15    1413       0  REQ-STR,REQ-LDR,REQ-OVERWRITE
```

[Chèn ảnh waveform tại đây]

---

## 4. `BRANCH_BEQ_TAKEN`

- **Mục tiêu**: Kiểm chứng lệnh `BEQ` khi điều kiện thỏa (`Z = 1`, taken), tính đúng địa chỉ đích `PCnext = PC + 8 + 4·off` cho cả bước nhảy bỏ qua 1 lệnh và bỏ qua 4 lệnh, đồng thời bảo đảm mọi lệnh "poison" nằm trong vùng bị nhảy qua không được thực thi (`REQ-BEQ`, `REQ-TAKEN`, `REQ-PC`).
- **Dữ liệu đầu vào**:
  - `R1 = 5`, `R2 = 5`, `R3 = 7`. Các thanh ghi còn lại (bao gồm `R12 = 0`) và Data Memory = `0`.
  - Bắt đầu sau xung reset (`PC = 0x00000000`, `NZCV = 0000`).
- **Chuỗi lệnh** (`tests/test_branch/test_branch.svh` — `t_branch_beq_taken`, 10 lệnh trong IMEM + `B .`):
  1. `0x00`: `SUBS R4, R1, R2` (`5 - 5 = 0`, đặt `Z=1, C=1`)
  2. `0x04`: `BEQ 0 (PC+8+4*0)` (nhảy tới `0x0C`, bỏ qua 1 lệnh)
  3. `0x08`: `ADD R12, R12, #1` (poison — phải bị bỏ qua)
  4. `0x0C`: `ADD R5, R1, R2` (không có S, giữ nguyên `Z=1`)
  5. `0x10`: `BEQ 3 (PC+8+4*3)` (nhảy tới `0x24`, bỏ qua 4 lệnh)
  6. `0x14`–`0x20`: 4 lệnh `ADD R12, R12, #1` (poison — phải bị bỏ qua)
  7. `0x24`: `ADD R6, R3, R1`
  8. `0x28`: `B .` (`0xEAFFFFFE`, dừng test)
- **Kết quả kỳ vọng**:
  - Cả hai lệnh `BEQ` đều taken: `PC` chuyển `0x04 → 0x0C` và `0x10 → 0x24` (tổng cộng chỉ chạy 6 chu kỳ).
  - Toàn bộ lệnh poison bị bỏ qua nên `R12 = 0x00000000`.
  - Trạng thái cuối: `R4 = 0x00000000`, `R5 = 0x0000000A` (`10`), `R6 = 0x0000000C` (`12`), `R12 = 0x00000000`, `PC = 0x00000028`, `NZCV = 0110`.
- **Tín hiệu quan sát**: `PC`, `Instr`, `NextPC`, `FLAGS` (`NZCV`, đặc biệt cờ `Z`), `RegWrite` (`reg_we`, `reg_addr`, `reg_data`) và trạng thái `R0–R14` (đặc biệt `R12`).
- **Tiêu chí PASS**: Toàn bộ 6 chu kỳ thực thi khớp Reference Model ở mọi điểm kiểm tra (`PC`, `NextPC`, `FLAGS`, `R0–R14`, Data Memory), `R12 = 0`, `errors = 0`.

### Minh chứng

```text
# [SB ] PASS   BRANCH_BEQ_TAKEN cyc=1 PC=00000000 SUBS R4, R1, R2
# [SB ] PASS   BRANCH_BEQ_TAKEN cyc=2 PC=00000004 BEQ 0 (PC+8+4*0)
# [SB ] PASS   BRANCH_BEQ_TAKEN cyc=3 PC=0000000c ADD R5, R1, R2
# [SB ] PASS   BRANCH_BEQ_TAKEN cyc=4 PC=00000010 BEQ 3 (PC+8+4*3)
# [SB ] PASS   BRANCH_BEQ_TAKEN cyc=5 PC=00000024 ADD R6, R3, R1
# [SB ] final DUT regs: R0=00000000 R1=00000005 R2=00000005 R3=00000007 R4=00000000 R5=0000000a R6=0000000c R7=00000000
# [SB ] final DUT regs: R8=00000000 R9=00000000 R10=00000000 R11=00000000 R12=00000000 R13=00000000 R14=00000000  PC=00000028 NZCV=0110
# [SB ] TEST BRANCH_BEQ_TAKEN             : PASS  (cycles=6 checks=603 errors=0)
SUMMARY: BRANCH_BEQ_TAKEN               PASS          6     603       0  REQ-BEQ,REQ-TAKEN,REQ-PC
```

[Chèn ảnh waveform tại đây]

---

## 5. `BRANCH_BEQ_NOT_TAKEN`

- **Mục tiêu**: Kiểm chứng lệnh `BEQ` khi điều kiện không thỏa (`Z = 0`, not-taken) qua 3 lần liên tiếp với cờ `Z = 0` được tạo từ `SUBS` (kết quả âm, kết quả dương) và `ANDS`, xác nhận `PCnext = PC + 4` và các lệnh ngay sau `BEQ` vẫn được thực thi tuần tự (`REQ-BEQ`, `REQ-NOTTAKEN`, `REQ-PC`).
- **Dữ liệu đầu vào**:
  - `R1 = 5`, `R2 = 6`. Các thanh ghi còn lại (`R0, R3–R14`) và Data Memory = `0`.
  - Bắt đầu sau xung reset (`PC = 0x00000000`, `NZCV = 0000`).
- **Chuỗi lệnh** (`tests/test_branch/test_branch.svh` — `t_branch_beq_not_taken`, 11 lệnh + `B .`):
  1. `0x00`: `SUBS R4, R1, R2` (`5 - 6 = -1`, `Z=0`)
  2. `0x04`: `BEQ 0 (PC+8+4*0)` (not-taken)
  3. `0x08`: `ADD R12, R12, #1` (phải chạy)
  4. `0x0C`: `ADD R5, R1, R2` (`5 + 6 = 11`)
  5. `0x10`: `SUBS R6, R2, R1` (`6 - 5 = 1`, `Z=0`)
  6. `0x14`: `BEQ 0 (PC+8+4*0)` (not-taken)
  7. `0x18`: `ADD R11, R11, #1` (phải chạy)
  8. `0x1C`: `ANDS R7, R1, R2` (`5 & 6 = 4`, `Z=0`)
  9. `0x20`: `BEQ 0 (PC+8+4*0)` (not-taken)
  10. `0x24`: `ADD R10, R10, #1` (phải chạy)
  11. `0x28`: `ADD R9, R9, #1`
  12. `0x2C`: `B .` (`0xEAFFFFFE`, dừng test)
- **Kết quả kỳ vọng**:
  - Cả 3 lệnh `BEQ` đều not-taken, `PC` tăng tuần tự `+4` ở tất cả các chu kỳ.
  - Mọi lệnh sau `BEQ` đều thực thi: `R12 = 1`, `R11 = 1`, `R10 = 1`, `R9 = 1`.
  - Trạng thái cuối: `R4 = 0xFFFFFFFF`, `R5 = 0x0000000B`, `R6 = 0x00000001`, `R7 = 0x00000004`, `R9 = R10 = R11 = R12 = 0x00000001`, `PC = 0x0000002C`, `NZCV = 0010`.
- **Tín hiệu quan sát**: `PC`, `Instr`, `NextPC`, `FLAGS` (`NZCV`), `RegWrite` (`reg_we`, `reg_addr`, `reg_data`) và trạng thái `R0–R14`.
- **Tiêu chí PASS**: Toàn bộ 12 chu kỳ (11 lệnh + `B .`) khớp Reference Model ở mọi tín hiệu và trạng thái kiến trúc, `errors = 0`.

### Minh chứng

```text
# [SB ] PASS   BRANCH_BEQ_NOT_TAKEN cyc=1 PC=00000000 SUBS R4, R1, R2
# [SB ] PASS   BRANCH_BEQ_NOT_TAKEN cyc=2 PC=00000004 BEQ 0 (PC+8+4*0)
# [SB ] PASS   BRANCH_BEQ_NOT_TAKEN cyc=3 PC=00000008 ADD R12, R12, #1
# [SB ] PASS   BRANCH_BEQ_NOT_TAKEN cyc=6 PC=00000014 BEQ 0 (PC+8+4*0)
# [SB ] PASS   BRANCH_BEQ_NOT_TAKEN cyc=7 PC=00000018 ADD R11, R11, #1
# [SB ] PASS   BRANCH_BEQ_NOT_TAKEN cyc=9 PC=00000020 BEQ 0 (PC+8+4*0)
# [SB ] PASS   BRANCH_BEQ_NOT_TAKEN cyc=10 PC=00000024 ADD R10, R10, #1
# [SB ] final DUT regs: R0=00000000 R1=00000005 R2=00000006 R3=00000000 R4=ffffffff R5=0000000b R6=00000001 R7=00000004
# [SB ] final DUT regs: R8=00000000 R9=00000001 R10=00000001 R11=00000001 R12=00000001 R13=00000000 R14=00000000  PC=0000002c NZCV=0010
# [SB ] TEST BRANCH_BEQ_NOT_TAKEN         : PASS  (cycles=12 checks=1129 errors=0)
SUMMARY: BRANCH_BEQ_NOT_TAKEN           PASS         12    1129       0  REQ-BEQ,REQ-NOTTAKEN,REQ-PC
```

[Chèn ảnh waveform tại đây]

---

## 6. `INTEG_BOOK_TAKEN`

- **Mục tiêu**: Kiểm chứng tích hợp toàn bộ 7 loại lệnh của CPU (`ADD`, `SUB`, `AND`, `ORR`, `STR`, `LDR`, `BEQ`) trong một chương trình liên hoàn theo đề bài, có phụ thuộc dữ liệu RAW giữa các lệnh và rẽ nhánh `BEQ` taken (`REQ-INTEG`, `REQ-TAKEN`).
- **Dữ liệu đầu vào**:
  - `R0 = 0x00000000`, `R2 = 0x0F0F0F0F`, `R3 = 0x00FF00FF`. Các thanh ghi còn lại và toàn bộ 64 ô Data Memory = `0`.
  - Bắt đầu sau xung reset (`PC = 0x00000000`, `NZCV = 0000`).
- **Chuỗi lệnh** (`tests/test_integration/test_integration.svh` — `t_integ_book_taken`, 10 lệnh trong IMEM + `B .`):
  1. `0x00`: `ADD R1, R2, R3`
  2. `0x04`: `SUB R4, R1, R3`
  3. `0x08`: `AND R5, R1, R4`
  4. `0x0C`: `ORR R6, R5, R2`
  5. `0x10`: `STR R6, [R0, #32]` (ghi vào địa chỉ `0x20`)
  6. `0x14`: `LDR R7, [R0, #32]` (đọc lại từ địa chỉ `0x20`)
  7. `0x18`: `SUBS R8, R6, R7` (`R6 - R7 = 0`, đặt `Z=1, C=1`)
  8. `0x1C`: `BEQ 0 (PC+8+4*0)` (taken, nhảy tới `0x24`)
  9. `0x20`: `ADD R12, R12, #1` (poison — phải bị bỏ qua)
  10. `0x24`: `ADD R9, R7, R6`
  11. `0x28`: `B .` (`0xEAFFFFFE`, dừng test)
- **Kết quả kỳ vọng**:
  - `R1 = 0x100E100E`, `R4 = 0x0F0F0F0F` (`= R2`), `R5 = 0x000E000E`, `R6 = 0x0F0F0F0F`.
  - `STR` ghi `0x0F0F0F0F` vào địa chỉ `0x20` (`dmem[8]`), `LDR` đọc lại `R7 = 0x0F0F0F0F`.
  - `SUBS` cho `R8 = 0x00000000` (`NZCV = 0110`), `BEQ` taken bỏ qua lệnh poison tại `0x20` (`R12 = 0x00000000`), `R9 = 0x1E1E1E1E`, `PC = 0x00000028`.
- **Tín hiệu quan sát**: `PC`, `Instr`, `NextPC`, `RegWrite` (`reg_we`, `reg_addr`, `reg_data`), `MemWrite` (`mem_we`, `mem_addr`, `mem_wdata`), `MemRead` (`mem_re`, `mem_addr`, `mem_rdata`), `FLAGS` (`NZCV`), trạng thái `R0–R14` và 64 ô Data Memory.
- **Tiêu chí PASS**: Toàn bộ 10 chu kỳ thực thi khớp Reference Model ở mọi điểm kiểm tra, `dmem[8] = 0x0F0F0F0F`, lệnh poison bị bỏ qua (`R12 = 0`), trạng thái cuối khớp hoàn toàn và `errors = 0`.

### Minh chứng

```text
# [SB ] PASS   INTEG_BOOK_TAKEN cyc=1 PC=00000000 ADD R1, R2, R3
# [SB ] PASS   INTEG_BOOK_TAKEN cyc=4 PC=0000000c ORR R6, R5, R2
# [SB ] PASS   INTEG_BOOK_TAKEN cyc=5 PC=00000010 STR R6, [R0, #32]
# [SB ] PASS   INTEG_BOOK_TAKEN cyc=6 PC=00000014 LDR R7, [R0, #32]
# [SB ] PASS   INTEG_BOOK_TAKEN cyc=7 PC=00000018 SUBS R8, R6, R7
# [SB ] PASS   INTEG_BOOK_TAKEN cyc=8 PC=0000001c BEQ 0 (PC+8+4*0)
# [SB ] PASS   INTEG_BOOK_TAKEN cyc=9 PC=00000024 ADD R9, R7, R6
# [SB ] final DUT regs: R0=00000000 R1=100e100e R2=0f0f0f0f R3=00ff00ff R4=0f0f0f0f R5=000e000e R6=0f0f0f0f R7=0f0f0f0f
# [SB ] final DUT regs: R8=00000000 R9=1e1e1e1e R10=00000000 R11=00000000 R12=00000000 R13=00000000 R14=00000000  PC=00000028 NZCV=0110
# [SB ] TEST INTEG_BOOK_TAKEN             : PASS  (cycles=10 checks=959 errors=0)
SUMMARY: INTEG_BOOK_TAKEN               PASS         10     959       0  REQ-INTEG,REQ-TAKEN
```

[Chèn ảnh waveform tại đây]

---

## 7. `RESET_FLAGS_CLEAR`

- **Mục tiêu**: Kiểm chứng xung `reset` giữa chương trình phải đưa `PC = 0` và xóa thanh ghi cờ `NZCV = 0000` (đặc biệt xóa cờ `Z = 1` từ lần chạy trước), đảm bảo khi chạy lại từ `PC = 0`, lệnh `BEQ` tại `0x00` phải **not-taken** chứ không bị ảnh hưởng bởi cờ cũ (`REQ-RESET`, `REQ-FLAGS`, `REQ-BEQ`).
- **Dữ liệu đầu vào**:
  - `R1 = 7`. Các thanh ghi còn lại (`R0, R2–R14`) và 64 ô Data Memory = `0`.
  - Tham số reset giữa chừng: `reset_after = 4`, `reinit = 0` (cấp xung reset ngay sau khi lệnh chu kỳ 4 hoàn tất; không nạp lại thanh ghi/bộ nhớ).
- **Chuỗi lệnh** (`tests/test_reset/test_reset.svh` — `t_reset_flags_clear`, 5 lệnh + `B .`):
  1. `0x00`: `BEQ 0 (PC+8+4*0)` (chỉ nhảy qua `0x04` nếu `Z=1`)
  2. `0x04`: `ADD R10, R10, #1` (chỉ chạy khi `BEQ` not-taken, tức `Z=0`)
  3. `0x08`: `SUBS R3, R1, R1` (`7 - 7 = 0`, đặt `Z=1, C=1`)
  4. `0x0C`: `ADD R11, R11, #1` *(sau chu kỳ 4 này, Driver cấp xung `reset`)*
  5. `0x10`: `ADD R12, R12, #1`
  6. `0x14`: `B .` (`0xEAFFFFFE`, dừng test)
- **Kết quả kỳ vọng**:
  - Chu kỳ 1–4 (trước reset): `BEQ` tại `0x00` not-taken → `R10 = 1` → `SUBS` đặt `Z=1, C=1` → `R11 = 1`.
  - Xung `reset` sau chu kỳ 4 đưa `PC` về `0x00000000` và xóa `NZCV` về `0000` (`R10 = 1, R11 = 1` giữ nguyên).
  - Chu kỳ 5–10 (sau reset): `BEQ` tại `0x00` thấy `Z = 0` nên tiếp tục **not-taken** → `R10` tăng lên `2`, `SUBS` đặt lại `NZCV = 0110`, `R11` tăng lên `2`, `R12` tăng lên `1`, kết thúc tại `0x14`.
  - Trạng thái cuối: `R1 = 0x00000007`, `R3 = 0x00000000`, `R10 = 0x00000002`, `R11 = 0x00000002`, `R12 = 0x00000001`, `PC = 0x00000014`, `NZCV = 0110`.
- **Tín hiệu quan sát**: `reset`, `PC`, `Instr`, `NextPC`, `FLAGS` (`NZCV` trước và ngay sau xung reset), `RegWrite` (`reg_we`, `reg_addr`, `reg_data`) và trạng thái `R0–R14` (đặc biệt `R10 = 2`).
- **Tiêu chí PASS**: Ngay sau xung reset `PC = 0x00000000` và `NZCV = 0000`; toàn bộ 10 chu kỳ (4 chu kỳ trước reset + 6 chu kỳ sau reset) khớp Reference Model ở mọi điểm kiểm tra, `R10 = 2`, `errors = 0`.

### Minh chứng

```text
# [SB ] PASS   RESET_FLAGS_CLEAR cyc=1 PC=00000000 BEQ 0 (PC+8+4*0)
# [SB ] PASS   RESET_FLAGS_CLEAR cyc=3 PC=00000008 SUBS R3, R1, R1
# [SB ] PASS   RESET_FLAGS_CLEAR cyc=4 PC=0000000c ADD R11, R11, #1
# [SB ] PASS   RESET_FLAGS_CLEAR cyc=5 PC=00000000 BEQ 0 (PC+8+4*0)
# [SB ] PASS   RESET_FLAGS_CLEAR cyc=6 PC=00000004 ADD R10, R10, #1
# [SB ] PASS   RESET_FLAGS_CLEAR cyc=9 PC=00000010 ADD R12, R12, #1
# [SB ] final DUT regs: R0=00000000 R1=00000007 R2=00000000 R3=00000000 R4=00000000 R5=00000000 R6=00000000 R7=00000000
# [SB ] final DUT regs: R8=00000000 R9=00000000 R10=00000002 R11=00000002 R12=00000001 R13=00000000 R14=00000000  PC=00000014 NZCV=0110
# [SB ] TEST RESET_FLAGS_CLEAR            : PASS  (cycles=10 checks=955 errors=0)
SUMMARY: RESET_FLAGS_CLEAR              PASS         10     955       0  REQ-RESET,REQ-FLAGS,REQ-BEQ
```

[Chèn ảnh waveform tại đây]
