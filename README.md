# ARM_Verification – Kiểm chứng CPU ARM Single-Cycle (7 lệnh)

Project cuối kỳ *Thiết kế số và Vi xử lý*. Môi trường kiểm chứng SystemVerilog
(Driver – Monitor – Reference Model – Scoreboard – Coverage), không dùng UVM.

## 1. Yêu cầu
- ModelSim Intel FPGA (đề bài: 10.5b; đã chạy thử với ModelSim-Intel FPGA **ASE 20.1** tại
  `C:\intelFPGA\20.1\modelsim_ase\win32aloem`). Code chỉ dùng module/task/package/struct,
  không dùng class, covergroup hay UVM nên tương thích bản Starter/10.5b.
- Python 3 + matplotlib *(chỉ cần nếu muốn vẽ lại waveform PNG)*.

## 2. Chạy lại từ đầu (batch)
```
cd ARM_Verification\sim
set PATH=%PATH%;C:\intelFPGA\20.1\modelsim_ase\win32aloem
vsim -c -do run.do
```
`run.do` tự động: tạo thư viện `work` → biên dịch `rtl/` rồi `tb/` + `tests/` → mô phỏng toàn bộ 24 test → thoát.
Kết quả ghi vào `results/`:

| File | Nội dung |
|---|---|
| `results/simulation.log` | Log đầy đủ: chương trình từng test `[DRV]`, quan sát từng chu kỳ `[MON]`, so sánh `[SB ] PASS/FAIL`, bảng tổng kết, coverage |
| `results/test_summary.txt` | Bảng PASS/FAIL theo từng test + dòng `VERIFICATION RESULT: PASS/FAIL` |
| `results/coverage_summary.txt` | Coverage summary (lệnh, branch, memory, operand, integration) |
| `results/waveforms/arm_verification.wlf` | Waveform database (mở bằng `vsim -view results/waveforms/arm_verification.wlf`) |
| `results/waveforms/integ_book_taken.png/.vcd/.log` | Waveform tiêu biểu của chương trình tích hợp |
| `results/mutation_summary.txt`, `results/mutants/` | Kết quả mutation test (chứng minh Scoreboard bắt được lỗi) |

Chạy bằng GUI (có sẵn cửa sổ waveform): `vsim -do run.do`.

## 3. Tuỳ chọn
Chạy một nhóm test (lọc theo tên chứa chuỗi) – đặt biến môi trường trước khi gọi `vsim`:
```
set ARM_PLUSARGS=+TEST=BRANCH            :: chỉ các test BRANCH_*
set ARM_PLUSARGS=+TEST=INTEG_BOOK_TAKEN +VCD=../results/waveforms/x.vcd
set ARM_PLUSARGS=+QUIET                  :: không in dòng [MON] từng chu kỳ
vsim -c -do run.do
```
Nhóm tên test: `ADD_SUB_*`, `LOGIC_*`, `MEM_*`, `BRANCH_*`, `INTEG_*`, `RANDOM_*`, `RESET_*`.
Lưu ý: chạy một phần test sẽ ghi đè `results/test_summary.txt` và `coverage_summary.txt`
(đặt `+PREFIX=../results/tmp_` để ghi chỗ khác); chạy lại `vsim -c -do run.do` để có kết quả đầy đủ.

### Mutation regression (kiểm tra chất lượng môi trường verification)
```
cd ARM_Verification\sim
set MODELSIM_BIN=C:\intelFPGA\20.1\modelsim_ase\win32aloem
powershell -ExecutionPolicy Bypass -File run_mutants.ps1
```
Script biên dịch lại DUT với từng lỗi cài sẵn (`+define+BUG_*` trong `rtl/*.sv`) và xác nhận
Scoreboard báo FAIL cho cả 7 lỗi.

### Vẽ lại waveform PNG
```
cd ARM_Verification
python report\make_waveform.py results\waveforms\integ_book_taken.vcd results\waveforms\integ_book_taken.png 0 140
```

## 4. Cấu trúc thư mục
```
ARM_Verification/
  rtl/        top.sv (top, imem, dmem)  arm.sv (controller, decoder, condlogic)  datapath.sv (datapath, regfile, alu, ...)
  tb/         tb_pkg.sv  tb_top.sv  driver.sv  monitor.sv  reference_model.sv  scoreboard.sv  coverage.sv
  tests/      test_add_sub/ test_logic/ test_memory/ test_branch/ test_integration/ test_random/ test_reset/   (*.svh)
  sim/        run.do   run_mutants.ps1
  results/    simulation.log  test_summary.txt  coverage_summary.txt  waveforms/  mutants/
  report/     architecture_analysis.md  verification_plan.md  final_report.md  final_report.pdf  make_waveform.py
```
Báo cáo: `report/final_report.pdf` (gộp phân tích kiến trúc + Verification Plan + kết quả).

## 5. Kiến trúc môi trường (tóm tắt)
```
 tests/*.svh --> Driver --(back-door load imem/regs/dmem, clk, reset)--> DUT (rtl/top)
                                                                     |
                      Reference Model <-- cùng chương trình --+      v
                      (PC, R0-R14, dmem, NZCV)                 Monitor (PC, Instr, RegWrite, MemWrite, ALUResult, PCnext, flags, snapshot reg/mem)
                                   \                               /
                                    +----> Scoreboard <-----------+--> PASS/FAIL, log
                                                  Coverage <-- lệnh đã thực thi + đã kiểm tra
```
`tb_top` có một sequencer chạy ở sườn xuống clock theo thứ tự cố định:
Monitor → Reference Model(predict) → Scoreboard → Reference Model(commit) → Coverage.
Mỗi chu kỳ = một lệnh (single-cycle), nên so sánh được trạng thái kiến trúc sau từng lệnh.
