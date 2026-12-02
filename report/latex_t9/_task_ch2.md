# Nhiệm vụ: viết lại Chapter2.tex (xây dựng testbench)

Quy tắc chung:
- KHÔNG chạy lệnh shell. Chỉ đọc file và ghi file. Chỉ sửa `Chapter2.tex` (và thêm macro vào `main.tex` nếu thật cần).
- Đọc và tuân thủ `_unslop_rules.md` (không em dash `---`, không cụm sáo rỗng, câu cụ thể).
- Mọi tên hàm, tín hiệu, biến, file phải đúng như mã nguồn trong `_tb/`. Không bịa.
- Trong văn bản, đường dẫn phải là đường dẫn thật của project (`tb/driver.sv`, `rtl/arm.sv`, `tests/test_branch/test_branch.svh`, `sim/run.do`, `results/...`), KHÔNG được ghi `_tb/`.
- Trong `lstlisting` không có chữ tiếng Việt có dấu. Code trích phải chép NGUYÊN VĂN từ file nguồn (có thể cắt bớt dòng, đánh dấu bằng `// ...`).
- Người đọc là sinh viên mới học: giải thích vì sao, không chỉ liệt kê. Giữ các ví dụ đời thường đã có (Driver = người ra đề và bấm đồng hồ, Monitor = camera, Reference Model = đáp án mẫu, Scoreboard = giám khảo).
- Giữ LaTeX hợp lệ, bảng dùng `p{...}` để không tràn lề, tên dài trong `\texttt` chèn `\allowbreak` sau dấu chấm.

## Cấu trúc mới của Chương 2

### 2.1 Tại sao cần testbench
Giữ nội dung hiện có (DUT, stimulus, checker), viết gọn.

### 2.2 Sơ đồ khối (VẼ LẠI hình TikZ, giữ label `fig:tbarch`)
Sơ đồ phải đúng luồng dữ liệu trong code:
- Khối `tb_top` là khung bao ngoài (hình chữ nhật nét đứt) chứa tất cả, ghi chú "bộ điều phối @negedge clk".
- `Test cases (tests/*.svh)` -> `tb_pkg` (nhãn mũi tên: `load_test(id)`). `tb_pkg` là kho dữ liệu dùng chung (`cur_prog`, `cur_init_regs`, `cur_init_mem`, `mon_txn`, `exp_txn`...).
- `tb_pkg` -> `Driver` (nhãn `cur_prog, cur_init_*`); `Driver` -> `DUT` (nhãn `clk, reset, nạp IMEM/RF/DMEM`).
- `tb_pkg` -> `Reference Model` (nhãn `cur_prog, cur_init_*`). KHÔNG có mũi tên nào từ DUT vào Reference Model.
- `DUT` -> `Monitor` (nhãn `PC, Instr, RegWrite, Result, MemWrite, DataAdr, ...`).
- `Monitor` -> `Scoreboard` (nhãn `mon_txn, mon_regs, mon_mem`); `Reference Model` -> `Scoreboard` (nhãn `exp_txn, ref_regs, ref_mem`).
- `Reference Model` -> `Coverage` (nhãn `exp_*`), vì coverage.sv đọc các biến `exp_*` của Reference Model (kiểm tra lại trong `_tb/coverage.sv`), KHÔNG vẽ Monitor -> Coverage.
- `Scoreboard` -> `PASS/FAIL, test_summary.txt`; `Coverage` -> `coverage_summary.txt`.
- Hình phải vừa `\textwidth` (dùng `\resizebox{\textwidth}{!}{...}` nếu cần), chữ nhãn mũi tên cỡ `\scriptsize`, không đè nhau.
Sau hình, một đoạn giải thích luồng bằng lời.

### 2.3 Từng khối làm gì
Mỗi khối một subsection (Driver, Monitor, Reference Model, Scoreboard, Coverage, Top và Package) với: vai trò, đầu vào/đầu ra, hàm/task chính, đoạn code trích, file nguồn. Thay các đoạn code trích bằng phần QUAN TRỌNG:
- **Driver**: trích phần thân `run_test()` bước 1 và 2 (load_imem, reset_pulse, load_regs_mem, init_state, run_active) trong `_tb/driver.sv`. Thêm một đoạn "Vì sao nạp sẵn thanh ghi bằng back-door": để mỗi test ngắn, tập trung vào lệnh cần kiểm tra, không phải tốn lệnh nạp hằng số; nạp xảy ra sau xung reset và trước cạnh lên đầu tiên nên DUT và Reference Model bắt đầu từ cùng một trạng thái. Kiểm tra thời điểm này trong code trước khi viết.
- **Monitor**: trích task `sample()` trong `_tb/monitor.sv` (phần gán các trường `mon_txn`). Ghi rõ `DataAdr` chính là `ALUResult`.
- **Reference Model**: trích phần `predict()` xử lý lệnh BEQ/branch và LDR/STR trong `_tb/reference_model.sv` (cắt bớt cho gọn). Thêm đoạn "Vì sao Reference Model độc lập": file `reference_model.sv` không đọc bất kỳ tín hiệu nào của DUT (không có tham chiếu `tb_top.dut`), nó tự fetch lệnh từ `cur_prog`, tự giữ `ref_pc`, `ref_regs`, `ref_mem`, `ref_flags`. Vì vậy nếu DUT sai, Reference Model không bị sai theo.
- **Scoreboard**: trích task `check()` (phần các lệnh `cmp(...)`) trong `_tb/scoreboard.sv`. Thêm BẢNG các trường được so sánh mỗi chu kỳ, đọc từ code: `PC`, `INSTR`, `FLAGS(NZCV)`, `RegWrite`, `RegWrite.addr`, `RegWrite.data`, `MemWrite`, `MemWrite.addr`, `MemWrite.data`, `MemRead`, `MemRead.addr`, `MemRead.data`, `NextPC`, `R0..R14 (state)`, `MEM[i] (state)`; và kiểm tra cuối test `FINAL.PC`, `FINAL.FLAGS`, `FINAL.Rn`, `FINAL.MEM[i]` (kiểm tra lại đúng điều kiện từng trường trong code). Cột: Trường, So sánh gì, Ví dụ lỗi bắt được. Thêm một ví dụ dòng log FAIL thật (chép từ `_evidence/FAIL_BUG_BEQ_INVERT.txt`) và giải thích cách đọc nó.
- **Coverage**: giữ nội dung, trích `sample()` ngắn nếu phù hợp. Nêu rõ coverage chỉ đếm sau khi Scoreboard đã kiểm tra lệnh đó.
- **Top và Package**: giữ đoạn `always @(negedge clk)`.

### 2.4 Thời điểm lấy mẫu (MỚI)
Giải thích vì sao DUT ghi kết quả ở cạnh lên (`posedge clk`) còn testbench lấy mẫu ở cạnh xuống (`negedge clk`): CPU single-cycle là mạch tổ hợp giữa hai thanh ghi; nửa chu kỳ sau cạnh lên đủ để PC, Instr, ALUResult, Result ổn định; lấy mẫu ở cạnh xuống tránh race với cạnh lên. Thêm một hình TikZ giản đồ thời gian đơn giản (một chu kỳ clk, mũi tên "DUT chốt PC, thanh ghi" ở cạnh lên, mũi tên "Monitor lấy mẫu, Reference Model dự đoán, Scoreboard so sánh" ở cạnh xuống, xung reset từ +1 ns đến +4 ns sau cạnh lên theo `reset_pulse()`). Sau đó giữ danh sách 6 bước luồng chạy một chu kỳ hiện có.

### 2.5 Một test được định nghĩa và chạy thế nào
Giữ nội dung về `t_begin`, `set_reg`, `set_mem`, `emit`, `patch_beq`, `patch_b`. THÊM trích nguyên văn toàn bộ task test `BRANCH_BEQ_TAKEN` trong `_tb/test_branch.svh` và giải thích từng dòng bằng danh sách bên dưới (lệnh nào, vì sao có lệnh poison). Giải thích ngắn vì sao BEQ trong ARM cần lệnh `SUBS`/`CMP` đặt cờ Z trước (đề minh họa `BEQ R6, R7` nhưng ARM so sánh qua cờ). Giữ phần run.do.

### 2.6 Mutation test: kiểm tra chính testbench (MỚI)
Giải thích: một testbench luôn PASS chưa chắc tốt. Nhóm chèn 7 lỗi bằng macro `BUG_*` (`+define+` qua biến môi trường `ARM_DEFS`), chạy lại toàn bộ test bằng `sim/run_mutants.ps1`, kết quả ở `results/mutation_summary.txt`: 7/7 lỗi bị phát hiện. Chi tiết từng lỗi ở Chương 4 (tham chiếu bằng tên mục, không dùng \ref nếu không có label).

### 2.7 Coverage đo cái gì
Giữ nội dung hiện có.

### 2.8 Cách chạy lại mô phỏng và các file kết quả
Giữ lệnh hiện có. Bổ sung:
- Môi trường đã chạy: ModelSim Intel FPGA Starter Edition 2020.1 (đề yêu cầu tương thích 10.5b; code không dùng covergroup, class hay UVM).
- Hướng dẫn đầy đủ ở `README.md` (đọc `_tb/README.md` để tóm tắt đúng).
- Chạy một test: biến `ARM_PLUSARGS="+TEST=BRANCH"`.
- Chạy mutation: `sim/run_mutants.ps1`.
- Chụp waveform: `sim/capture_waves.ps1` dùng `sim/wave_one.do`, ảnh ở `results/waveforms_modelsim/`.
- Danh sách file kết quả: `simulation.log`, `test_summary.txt`, `coverage_summary.txt`, `mutation_summary.txt`, `mutants/`, `waveforms/`, `waveforms_modelsim/`.

Bỏ qua phần góp ý ngữ pháp trong GEMINI.md. Cuối cùng liệt kê ngắn những gì đã thay đổi.
