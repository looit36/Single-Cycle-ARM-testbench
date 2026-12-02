# Nhiệm vụ đợt 2: hoàn thiện báo cáo theo yêu cầu đề

Quy tắc chung (giống đợt trước):
- KHÔNG chạy lệnh shell. Chỉ đọc và ghi file.
- Tuân thủ `_unslop_rules.md` (không em dash `---` trong văn bản, không cụm sáo rỗng).
- Mọi số liệu, tên test, tên tín hiệu lấy đúng từ file nguồn trong `_tb/` (đặc biệt `_tb/simulation.log`, `_tb/test_summary.txt`, `_tb/test_*.svh`, `_tb/verification_plan.md`, `_tb/arm.sv`, `_tb/datapath.sv`). Không bịa.
- Trong văn bản dùng đường dẫn thật của project (`tests/...`, `tb/...`, `rtl/...`, `results/...`), không ghi `_tb/`.
- Trong `lstlisting` không có chữ tiếng Việt có dấu.
- Bảng dài dùng `longtable` với cột `p{...}`, font `\small`, không tràn lề phải.

## Việc 1: sửa bố cục Chương 2 (`Chapter2.tex`)
1. Hình `fig:tbarch`: nhãn mũi tên Driver -> DUT ("clk, reset, nạp IMEM/RF/DMEM") đang bị khối DUT che. Tăng khoảng cách giữa Driver và DUT hoặc xuống dòng nhãn để không bị che.
2. Hình `fig:timing`: ba nhãn phía trên (posedge clk: DUT chốt PC, thanh ghi; negedge clk: Monitor lấy mẫu...; posedge clk: DUT chốt lệnh tiếp theo) đang đè lên nhau. Đặt nhãn so le hai tầng độ cao, hoặc xuống dòng, sao cho không chữ nào chạm nhau.
3. Hai hình này đang dùng `[H]` nên bị đẩy sang trang sau, để lại khoảng trắng gần nửa trang ở trang trước. Đổi thành `[htbp]` cho hai hình này (vẫn giữ label), để LaTeX tự xếp.

## Việc 2: bảng yêu cầu và ma trận truy vết (`Chapter3.tex`)
Đề yêu cầu "test plan truy vết được tới yêu cầu". Thêm vào Chương 3, ngay sau mục "Quy ước chung" và TRƯỚC bảng tổng hợp test case:
- Mục `\section{Danh sách yêu cầu kiểm chứng}`: bảng longtable chuyển từ phần bảng REQ trong `_tb/verification_plan.md` (cột: Mã yêu cầu, Nội dung, Cách kiểm tra/tín hiệu). Giữ đúng mã `REQ-...`.
- Mục `\section{Ma trận truy vết yêu cầu và test}`: bảng longtable cột: Mã yêu cầu, Các test kiểm tra yêu cầu này (ghi TÊN test, không ghi số thứ tự). Xây bảng này bằng cách đọc cột yêu cầu (cột cuối) của `_tb/test_summary.txt`: mỗi test có danh sách `REQ-...`; gom ngược lại theo từng REQ. Như vậy ma trận khớp 100% với kết quả mô phỏng.
- Trong bảng tổng hợp 24 test hiện có (cột "Yêu cầu"), các nhãn đang viết tắt (ADD, OPZERO...). Đổi thành đúng mã `REQ-ADD`, `REQ-OPZERO`... như trong `_tb/test_summary.txt`. Nếu cột bị chật thì giảm cỡ chữ cột đó xuống `\scriptsize`.

## Việc 3: mô tả 14 test còn lại (`Chapter3.tex`)
Đề yêu cầu mỗi test có: mục tiêu, dữ liệu đầu vào, chuỗi lệnh, kết quả kỳ vọng, tín hiệu quan sát, tiêu chí PASS/FAIL. 10 test đã có mục riêng. 14 test còn lại là:
ADD_SUB_EQUAL, ADD_SUB_ALL_DEST, ADD_SUB_RAW_CHAIN, LOGIC_IMM_ONE_OPERAND, MEM_ADDR_SWEEP, BRANCH_FLAG_PERSIST, BRANCH_BEQ_BACKWARD_TAKEN, INTEG_BOOK_NOT_TAKEN, INTEG_DATA_FLOW, RANDOM_1, RANDOM_2, RANDOM_3, RESET_MID_RETAIN, RESET_FLAGS_CLEAR.
Thêm mục `\section{Mô tả các test còn lại}` đặt SAU các mục test PASS chi tiết, gồm một longtable với các cột: Test, Mục tiêu, Dữ liệu vào và chuỗi lệnh (tóm tắt), Kết quả kỳ vọng (giá trị chính), Kết quả (PASS, số chu kỳ, checks).
- Chuỗi lệnh lấy từ `_tb/test_*.svh` và từ các dòng `[DRV]` liệt kê chương trình trong `_tb/simulation.log` (mỗi test có khối `[DRV] ===== TEST n: TÊN ...` liệt kê lệnh).
- Kết quả kỳ vọng: lấy giá trị cuối từ dòng `[SB ] final DUT regs:` của đúng test đó trong `_tb/simulation.log` (vì test PASS nên DUT = Reference Model), chỉ ghi các thanh ghi/ô nhớ mà test cố ý kiểm tra.
- Với RANDOM_1..3: ghi seed hoặc cách sinh chương trình ngẫu nhiên (đọc `_tb/test_random.svh`), số lệnh, các loại lệnh, không cần liệt kê giá trị.
- Cột "Tín hiệu quan sát" và "Tiêu chí PASS/FAIL" giống nhau cho mọi test: ghi MỘT câu trước bảng: "Tín hiệu quan sát và tiêu chí PASS/FAIL của các test dưới đây giống mục 3.1: Scoreboard so sánh mọi trường trong Bảng 2.1 ở từng chu kỳ; test PASS khi errors=0." (tham chiếu bảng bằng `\ref{tab:sb_fields}`).

## Việc 4: luồng thực thi trong Chương 1 (`Chapter1.tex`)
Đề yêu cầu báo cáo phân tích "luồng thực thi của Single-Cycle Processor". Thêm mục `\section{Luồng thực thi từng loại lệnh}` sau bảng tín hiệu điều khiển:
- Một đoạn ngắn: trong một chu kỳ, lệnh đi qua Fetch (PC -> Instruction Memory), Decode (Controller, Register File), Execute (ALU), Memory (Data Memory), Writeback (Result -> Register File), và PC cập nhật ở cạnh lên.
- Một bảng longtable: hàng là ADD/SUB/AND/ORR (thanh ghi), ADD/SUB (immediate), LDR, STR, BEQ; cột: đường đi dữ liệu tóm tắt (ví dụ LDR: Rn -> SrcA, ExtImm (imm12) -> SrcB, ALU cộng -> địa chỉ, Data Memory đọc -> ReadData -> Result -> Rd), giá trị RegWrite, MemWrite, MemtoReg, ALUSrc, ImmSrc, RegSrc, ALUControl, PCSrc. Giá trị tín hiệu PHẢI lấy từ bảng `controls` trong `decoder` của `_tb/arm.sv` (thứ tự bit: RegSrc[1:0], ImmSrc[1:0], ALUSrc, MemtoReg, RegW, MemW, Branch, ALUOp) và ALU decoder. BEQ: PCSrc = Branch AND CondEx, CondEx = Z (giải thích condcheck).
- Một đoạn giải thích BEQ: PC đích = PC + 8 + 4 x imm24 (vì đọc R15 = PC+8), liên hệ với `PCPlus8` trên hình datapath.

## Việc 5: tràn lề (`Chapter4.tex`)
Có đoạn tràn lề phải tới 87 pt quanh dòng 283 và vài đoạn 20-30 pt. Thường do `\texttt{...}` dài không ngắt được. Chèn `\allowbreak` sau dấu chấm, dấu gạch dưới hoặc dấu phẩy trong các tên dài, hoặc diễn đạt lại câu. Không đổi nội dung.

Cuối cùng liệt kê ngắn những gì đã thay đổi. Bỏ qua phần góp ý ngữ pháp trong GEMINI.md.
