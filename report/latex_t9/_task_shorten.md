# Nhiệm vụ: rút gọn báo cáo

Quy tắc chung:
- KHÔNG chạy lệnh shell. Chỉ đọc và ghi file `Chapter2.tex`, `Chapter3.tex`, `Chapter4.tex`.
- Tuân thủ `_unslop_rules.md`.
- Không bịa số liệu. Mọi số liệu, giá trị kỳ vọng, tên test lấy từ nội dung đang có trong `Chapter3.tex` (đã được kiểm chứng) và `_tb/test_summary.txt`.
- Giữ LaTeX hợp lệ, bảng dùng `longtable` với cột `p{...}`, `\small` hoặc `\scriptsize`, không tràn lề.
- Giữ các label đang được `\ref` ở nơi khác (ví dụ `tab:sb_fields`, `fig:tbarch`, `fig:timing`). Nếu xóa một label thì sửa mọi `\ref` tới nó.

## Việc 1: bỏ trích code nguồn
- Trong `Chapter2.tex` và `Chapter4.tex`: XÓA mọi khối `lstlisting` chứa mã nguồn SystemVerilog (code của driver, monitor, reference model, scoreboard, coverage, tb_top, test_branch.svh, các đoạn `ifdef BUG_` của mutant), cùng các gạch đầu dòng "Trích đoạn mã nguồn". Nội dung code đó thay bằng 1-2 câu mô tả bằng lời (ví dụ "Hàm predict() giải mã lệnh, tính kết quả kỳ vọng và PC kế tiếp").
- GIỮ: các khối lstlisting là log mô phỏng (dòng `[SB ] ...`), và khối lệnh chạy ngắn ở mục cách chạy lại mô phỏng (`cd ...`, `vsim -c -do run.do`). Khối `run.do` dài thì xóa, thay bằng một câu.
- Mục 2.5 (một test được định nghĩa thế nào): bỏ đoạn code `BRANCH_BEQ_TAKEN`, giữ danh sách hàm `t_begin`, `set_reg`, `set_mem`, `emit`, `patch_beq`, `patch_b`, và mô tả bằng lời chương trình BRANCH_BEQ_TAKEN trong 3-4 câu (SUBS đặt Z, BEQ nhảy qua lệnh poison...). Giữ đoạn giải thích BEQ của ARM cần SUBS/CMP.
- Ở Chương 4, mỗi mutant: thay đoạn code bằng một câu mô tả lỗi và vị trí (file, module). Bỏ chi tiết lặp lại; mỗi mutant giữ: lỗi được chèn (1 câu), log FAIL (giữ nguyên), waveform (giữ nguyên `\wavefig`), giải thích (rút còn 2-3 câu).

## Việc 2: gom gọn Chương 3
Cấu trúc mới của Chương 3 (thay toàn bộ nội dung hiện tại):

### 3.1 Quy ước chung
Giữ nguyên.

### 3.2 Yêu cầu kiểm chứng và truy vết
GỘP bảng "Danh sách yêu cầu kiểm chứng" và bảng "Ma trận truy vết" thành MỘT longtable, cột: Mã yêu cầu, Nội dung yêu cầu (ngắn), Test kiểm tra. Nội dung test của từng REQ giữ đúng như ma trận hiện tại (đã kiểm chứng). Tên test dùng `\texttt` cỡ `\scriptsize` với `\allowbreak`.

### 3.3 Test plan 24 test case
MỘT longtable duy nhất cho cả 24 test (thay bảng tổng hợp cũ, 10 mục `\testcase` chi tiết và bảng 14 test còn lại). Cột: Test (`\scriptsize\texttt`), Mục tiêu, Dữ liệu vào và chuỗi lệnh (tóm tắt), Kết quả kỳ vọng (giá trị chính), Kết quả (PASS, số chu kỳ, số checks). Thứ tự theo `_tb/test_summary.txt`.
- Với 10 test đang có mục chi tiết: rút gọn nội dung từ macro `\testcase` hiện có (mục tiêu, dữ liệu vào, chuỗi lệnh, kết quả kỳ vọng) thành một hàng bảng, giữ các giá trị số chính.
- Với 14 test còn lại: lấy từ bảng "Mô tả các test còn lại" hiện có.
- Mỗi ô ngắn gọn (tối đa khoảng 3-4 dòng). Chuỗi lệnh dài thì tóm tắt (ví dụ "15 lệnh: SUB/ADD vòng qua R0..R14").
- Trước bảng một câu: tín hiệu quan sát và tiêu chí PASS/FAIL giống nhau cho mọi test, xem mục 3.1 và Bảng `\ref{tab:sb_fields}`; test PASS khi `errors=0`.
Đây là bảng đáp ứng yêu cầu đề "mỗi test case mô tả mục tiêu, dữ liệu đầu vào, chuỗi lệnh, kết quả kỳ vọng, tín hiệu quan sát, tiêu chí PASS/FAIL".

### 3.4 Minh chứng mô phỏng tiêu biểu
Chỉ giữ 4 test, mỗi nhóm chức năng một test: `ADD_SUB_SIGNED_BOUNDARY` (ALU), `MEM_ST_OVERWRITE_READBACK` (bộ nhớ), `BRANCH_BEQ_TAKEN` (rẽ nhánh), `INTEG_BOOK_TAKEN` (tích hợp). Mỗi test một `\subsection`, gồm:
- 1-2 câu nêu test kiểm tra gì (tham chiếu hàng trong bảng 3.3).
- Log: giữ khối lstlisting log hiện có của test đó nhưng rút còn tối đa 6 dòng quan trọng nhất + dòng `TEST ... : PASS` (có thể thay dòng bị bỏ bằng `...`). Dòng giữ lại phải chép nguyên văn.
- Câu đọc waveform hiện có (giữ, có thể rút gọn) và lệnh `\wavefig{...}` hiện có (giữ nguyên tên file, caption, label).
Sau 4 test, một câu: waveform của các test còn lại và log đầy đủ nằm trong `results/waveforms_modelsim/` và `results/simulation.log`.
XÓA các mục chi tiết của 6 test còn lại (ADD_SUB_ZERO, LOGIC_PATTERNS, MEM_LD_BASIC, BRANCH_BEQ_NOT_TAKEN, BRANCH_LOOP_BACKWARD, RESET_MID_REINIT) cùng waveform của chúng. Nếu có `\ref` tới các label waveform bị xóa ở chương khác thì sửa lại.

Cuối cùng liệt kê ngắn những gì đã thay đổi. Bỏ qua góp ý ngữ pháp trong GEMINI.md.
