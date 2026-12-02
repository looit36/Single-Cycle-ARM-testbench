# Phần C – Kiến trúc môi trường kiểm chứng, kết quả và tổng kết

## C.1 Kiến trúc môi trường verification

```
                       +-----------------------------  tb_top (sequencer ở sườn xuống clock) --------------------+
 tests/*.svh           |                                                                                         |
 (chương trình + dữ    |   Driver ──clk, reset, nạp imem / R0-R14 / dmem (back-door)──► DUT: rtl/top (ARM 1 chu kỳ)|
  liệu ban đầu)  ──────┤      │                                                         │                         |
                       |      └─ cùng chương trình ─► Reference Model                   ▼                         |
                       |                               (PC, R0-R14, dmem, NZCV)     Monitor                      |
                       |                                       │ expected                │ observed              |
                       |                                       └────────► Scoreboard ◄───┘                       |
                       |                                                   │  PASS/FAIL + log                    |
                       |                                                   └──► Coverage ──► coverage_summary    |
                       +-----------------------------------------------------------------------------------------+
```

| Thành phần | File | Nhiệm vụ |
|---|---|---|
| Test cases | `tests/*/*.svh` | Chương trình + dữ liệu ban đầu bằng mini-assembler (`I_ADD`, `I_LDR`, `I_BEQ`…) trong `tb/tb_pkg.sv`. 24 test: từng lệnh, biên, branch, memory, tích hợp, ngẫu nhiên, reset |
| Driver | `tb/driver.sv` | Tạo clock (10 ns) và reset; nạp chương trình vào `imem`, thanh ghi vào `regfile`, dữ liệu vào `dmem`; phát xung reset đầu test và giữa test; chờ halt/timeout; kích hoạt so sánh trạng thái cuối |
| DUT | `rtl/*.sv` | CPU ARM Single-Cycle theo giáo trình |
| Monitor | `tb/monitor.sv` | Mỗi chu kỳ (sườn xuống) lấy PC, Instr, RegWrite (en/addr/data), MemWrite, MemRead, ALUResult/DataAdr, PCnext/PCSrc, NZCV; chụp trạng thái R0–R14 và dmem; in dòng `[MON]` |
| Reference Model | `tb/reference_model.sv` | Mô hình hành vi độc lập từ bảng mã hoá lệnh: tự giải mã, tự tính ALU/cờ/địa chỉ/PC kế tiếp; giữ PC, R0–R14, dmem, NZCV riêng; **không dùng tín hiệu/module nào của DUT**, lấy lệnh từ bản sao chương trình của chính nó |
| Scoreboard | `tb/scoreboard.sv` | So sánh Monitor với Reference Model ở mỗi chu kỳ (PC, lệnh, 15 thanh ghi, NZCV, 64 ô nhớ, RegWrite, MemWrite, MemRead, NextPC) và trạng thái cuối; in `PASS/FAIL` kèm giá trị DUT/EXPECTED; bảng tổng kết |
| Coverage / Report | `tb/coverage.sv` | Bộ đếm bin tăng từ lệnh đã thực thi và đã kiểm tra → `coverage_summary.txt` (không dùng `covergroup` để tương thích ModelSim Starter) |

Điểm thiết kế đáng chú ý:
- **Một chu kỳ = một lệnh** nên Scoreboard kiểm tra *toàn bộ trạng thái kiến trúc sau từng lệnh*, không chỉ kết quả cuối.
  Một lỗi được báo ngay tại lệnh gây lỗi và (do trạng thái sai còn lan ra) ở các chu kỳ sau; log in tối đa 12 dòng lỗi/test.
- **Thứ tự xác định** (không có race): sequencer chạy ở sườn xuống, gọi lần lượt Monitor → Reference Model (predict) →
  Scoreboard → Reference Model (commit) → Coverage. Các thành phần trao đổi qua biến trong package `tb_pkg`.
- **Xung reset** đặt cách sườn lên 1–4 ns (không bao giờ cắt ngang một sườn clock) nên PC/cờ (reset bất đồng bộ) được xoá mà không
  làm hỏng nửa chừng một lệnh; Reference Model mô hình đúng hành vi "reset chỉ xoá PC và NZCV, không xoá thanh ghi/bộ nhớ".
- **Halt**: mọi chương trình kết thúc bằng `B .`; Reference Model phát hiện và dừng test, có watchdog 400 chu kỳ.

## C.2 Kết quả mô phỏng (bằng chứng: `results/`)

Chạy `vsim -c -do run.do` với ModelSim-Intel FPGA ASE 20.1:

| Chỉ số | Giá trị |
|---|---|
| Số test | **24 / 24 PASS** (`results/test_summary.txt`, dòng `VERIFICATION RESULT: PASS`) |
| Số lệnh thực thi và kiểm tra | 400 (mỗi lệnh ≈ 90 phép so sánh) |
| Số phép so sánh | **37 146 đạt, 0 lỗi** |
| Lỗi/cảnh báo biên dịch | 0 / 0 |
| Coverage | tất cả bin ở mức "PASS" (≥ ngưỡng) – xem `results/coverage_summary.txt` |

Tóm tắt coverage thực đo:

| Mục | Kết quả đo được |
|---|---|
| Instruction | 7/7: ADD 111, SUB 68, AND 30, ORR 30, LDR 60, STR 42, BEQ 31 lần; dạng register 157, immediate 82, có S-bit 80 |
| Branch | BEQ taken 7, not-taken 24; tiến 6 (trong đó nhảy xa 1), lùi 1; `B` always 28 (gồm halt) |
| Memory | 30 từ khác nhau được đọc, 27 từ được ghi; địa chỉ 0x00 và 0xFC đều được truy cập; dữ liệu 0 / 0xFFFFFFFF / xen kẽ / khác cho cả LDR và STR; 3 lần ghi đè; 24 lần LDR sau STR cùng địa chỉ |
| Operand | A=0 (33), B=0 (19), cả hai 0 (6), bằng nhau (39), khác nhau (200), 0xFFFFFFFF, xen kẽ, MSB=1, carry (65), overflow (12), kết quả 0 (30) / âm (74) |
| Integration | 6 chương trình thực thi đủ 7 loại lệnh (3 `INTEG_*`, 3 `RANDOM_*`); 37 lần phụ thuộc RAW; 3 xung reset giữa test |

Waveform tiêu biểu (`results/waveforms/integ_book_taken.png`, tạo từ VCD của test `INTEG_BOOK_TAKEN`):

![waveform](../results/waveforms/integ_book_taken.png)

Đọc waveform: `E0821003` (`ADD R1,R2,R3`) cho `Result = 100E100E`; `E5806020` (STR) bật `MemWrite` ở 75–85 ns với `DataAdr = 00000020`,
`WriteData = 0F0F0F0F`; `E5907020` (LDR) đọc lại `ReadData = 0F0F0F0F`; `E0568007` (`SUBS R8,R6,R7`) cho kết quả 0 nên cờ
`NZCV` chuyển `0000 → 0110` (Z=1, C=1); `0A000000` (BEQ) làm `PCSrc = 1` và PC nhảy `0x1C → 0x24`, bỏ qua lệnh poison tại `0x20`.

## C.3 Lỗi phát hiện và cách debug

**Kết quả với RTL gốc**: không phát hiện sai khác nào giữa DUT (RTL theo giáo trình) và Reference Model trên 24 test – trong phạm vi
7 lệnh đã nêu, CPU đúng. Nhóm nêu rõ điều này thay vì tạo lỗi giả.

Để chứng minh môi trường **có khả năng bắt lỗi** (một testbench chỉ báo PASS thì chưa chứng minh được gì), nhóm làm *mutation testing*:
chèn từng lỗi vào RTL qua macro `BUG_*` và chạy lại toàn bộ môi trường (`sim/run_mutants.ps1`, kết quả `results/mutation_summary.txt`).

| Lỗi cài vào DUT | Phát hiện? | Test FAIL | Lỗi đầu tiên trong log |
|---|---|---|---|
| `BUG_SUB_AS_ADD` – SUB chạy như ADD | CÓ | 19/24 | `ADD_SUB_ZERO cyc=8 SUBS R12,R1,R3: RegWrite.data DUT=000000f0 EXPECTED=ffffff10` |
| `BUG_AND_AS_OR` – AND chạy như ORR | CÓ | 9/24 | `LOGIC_PATTERNS cyc=1 AND R8,R2,R3: RegWrite.data DUT=ffffffff EXPECTED=aaaaaaaa` |
| `BUG_BEQ_INVERT` – điều kiện EQ bị đảo | CÓ | 12/24 | `BRANCH_BEQ_TAKEN cyc=2 BEQ: NextPC DUT=00000008 EXPECTED=0000000c`, sau đó `PC`, `INSTR` lệch |
| `BUG_BRANCH_NO_SHIFT` – offset nhánh không `<<2` | CÓ | 24/24 | `B .` (halt) cũng lỗi: `NextPC DUT=00000026 EXPECTED=00000020` |
| `BUG_FLAGS_IGNORE_S` – cờ cập nhật dù S=0 | CÓ | 21/24 | `ADD_SUB_ZERO cyc=2 (ADD R6,R3,R1 không có S): FLAGS(NZCV) DUT=0100 EXPECTED=0000` (log in dạng hex `00000004`) |
| `BUG_LDR_NO_MEMTOREG` – LDR ghi địa chỉ thay vì dữ liệu | CÓ | 11/24 | `MEM_LD_BASIC cyc=2 LDR R2,[R0,#4]: RegWrite.data DUT=00000004 EXPECTED=deadbeef` |
| `BUG_DMEM_ALIAS` – dmem chỉ giải mã 5 bit chỉ số | CÓ | 5/24 | `MEM_LD_BASIC cyc=9 LDR R9,[R0,#252]: MemRead.data DUT=00000000 EXPECTED=cafef00d` |

**7/7 lỗi bị phát hiện.** Các nhận xét rút ra khi phân tích log:
- `BUG_DMEM_ALIAS` chỉ bị bắt bởi `MEM_LD_BASIC`, `MEM_ADDR_SWEEP` và `RANDOM_*`; test `MEM_ST_OVERWRITE_READBACK` (chỉ dùng địa chỉ ≤ 0x20)
  **không** bắt được. Đây là lý do cần test quét địa chỉ lên tới 0xFC – bằng chứng cho yêu cầu "nhiều địa chỉ".
- `BUG_FLAGS_IGNORE_S` được thiết kế để bị bắt bởi `BRANCH_FLAG_PERSIST` (lệnh không-S không được đổi Z), và cũng lộ ra ở hầu hết test
  nhờ so sánh NZCV mọi chu kỳ.
- `BUG_BRANCH_NO_SHIFT` làm hỏng cả lệnh `B .` kết thúc test nên mọi test FAIL – lỗi nhánh được báo ngay ở `NextPC`.

**Quy trình debug** khi một test FAIL: (1) đọc dòng `**FAIL**` đầu tiên trong `simulation.log` – cho biết test, chu kỳ, PC, tên
trường và giá trị DUT/EXPECTED; (2) tra dòng `[MON]` cùng chu kỳ để xem lệnh và các tín hiệu Monitor quan sát được; (3) mở
`results/waveforms/*.wlf` (hoặc `vsim -do run.do` ở GUI) và xem `PC, Instr, ALUResult, Result, RegWrite, MemWrite, PCSrc, Flags` ở thời điểm đó.
Ví dụ với `BUG_SUB_AS_ADD`: `DUT=0xF0` = `0 + 0xF0` thay vì `0 − 0xF0 = 0xFFFFFF10` → ALU không đảo `b` khi `ALUControl[0]=1`.

## C.4 Giới hạn và hướng cải tiến

Giới hạn (nêu thẳng để không tuyên bố quá mức):
- Kết quả chạy trên **ModelSim-Intel FPGA ASE 20.1**; đề nêu 10.5b. Code dùng tập con SystemVerilog đơn giản (module, task,
  package, packed struct, `string`), không dùng class/covergroup/assertion để giữ tương thích, nhưng chưa được chạy trên đúng 10.5b.
- Chỉ kiểm chứng điều kiện AL và EQ; hằng số rotate ≠ 0, shift thanh ghi, offset âm (U=0), `CMP`, `BL`, ghi vào R15 không thuộc
  phạm vi (DUT cũng không hỗ trợ đầy đủ). Reference Model báo "TESTBENCH ERROR" nếu chương trình dùng lệnh ngoài phạm vi.
- Reset chỉ được kiểm tra dưới dạng xung ngắn giữa hai sườn clock. Theo phân tích RTL (chưa kiểm chứng bằng mô phỏng): nếu giữ reset
  qua sườn clock thì lệnh tại PC=0 vẫn có thể ghi `regfile`/`dmem` vì chúng không có reset.
- Data Memory chỉ 64 từ (0x00–0xFC); không kiểm tra địa chỉ không căn lề hoặc ngoài vùng.
- Coverage là bộ đếm thủ công (không phải functional coverage chuẩn); không có code coverage (line/branch) của RTL.
- Truy cập DUT bằng đường dẫn phân cấp (`tb_top.dut.…`) nên Monitor/Driver gắn với tên instance của RTL.
- Mutation chỉ gồm 7 lỗi do nhóm chọn; "7/7 bị bắt" không có nghĩa mọi lỗi có thể có đều bị bắt.

Hướng cải tiến: thêm assertion SVA cho các bất biến (ví dụ `MemWrite → !RegWrite`); dùng covergroup/code coverage khi có Questa;
mở rộng ISA (CMP, BNE, offset âm, rotate) cùng Reference Model; random có ràng buộc dài hơn với nhiều seed; kiểm tra reset đồng bộ
nhiều chu kỳ; tách Monitor khỏi tên instance bằng `interface`/`bind`.

## C.5 Tái lập kết quả và kịch bản demo

1. `cd ARM_Verification\sim` → `vsim -c -do run.do` (vài giây). Mở `results/test_summary.txt` và `results/coverage_summary.txt`.
2. Chạy từng nhóm: `set ARM_PLUSARGS=+TEST=BRANCH` rồi chạy lại; xem dòng `[MON]`/`[SB ]` của `BRANCH_BEQ_TAKEN`.
3. Chứng minh Scoreboard bắt lỗi: `powershell -ExecutionPolicy Bypass -File run_mutants.ps1` → 7/7 `Detected = YES`.
4. Xem waveform: `vsim -view results\waveforms\arm_verification.wlf` hoặc ảnh `integ_book_taken.png`.

Chi tiết lệnh và tuỳ chọn: `README.md`.
