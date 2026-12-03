# Nhiệm vụ: trình bày gọn cột 3 và 4 của bảng `tab:test_plan` (cách B)

Quy tắc chung:
- KHÔNG chạy lệnh shell. Chỉ đọc và sửa `Chapter3.tex` (có thể thêm macro ngay đầu `Chapter3.tex`).
- Tuân thủ `_unslop_rules.md`.
- Dữ liệu duy nhất được dùng cho kết quả từng lệnh: `_per_instr.txt` (đã trích từ log mô phỏng, đã khớp Reference Model). Giá trị khởi tạo thanh ghi/bộ nhớ lấy từ nội dung hiện có trong bảng. KHÔNG tự tính, KHÔNG bịa. Mỗi giá trị bạn ghi phải tìm được nguyên văn (hoặc đổi hex/thập phân chính xác) trong `_per_instr.txt`.

## Cấu trúc bảng mới (chỉ bảng `tab:test_plan`, 12 test; KHÔNG đụng bảng `tab:test_extra`)
Hiện bảng có 5 cột: Test/Yêu cầu | Mục tiêu | Dữ liệu vào và chuỗi lệnh | Kết quả kỳ vọng | Kết quả.
GỘP cột 3 và 4 thành MỘT cột "Chương trình và kết quả kỳ vọng" (độ rộng bằng tổng hai cột cũ, khoảng 7.7 cm, giữ `>{\raggedright\arraybackslash}p{...}`). Bảng thành 4 cột: Test/Yêu cầu | Mục tiêu | Chương trình và kết quả kỳ vọng | Kết quả. Cập nhật lại hàng tiêu đề (cả `\endfirsthead` và `\endhead`).

## Nội dung ô gộp
Mỗi ô gồm các dòng ngắn, mỗi dòng một ý, cỡ chữ `\scriptsize`:
1. Dòng đầu (nếu có): `\textbf{Vào:}` giá trị khởi tạo cần thiết (ví dụ R1=-1, R2=1, R3=INT_MIN). Chỉ ghi thanh ghi/ô nhớ mà các dòng bên dưới thực sự dùng.
2. Các dòng "lệnh → kết quả": dạng `\texttt{ADDS R9,R4,R2} $\to$ \texttt{R9=0x80000000} (N,V)`. Chỉ ghi các lệnh QUAN TRỌNG của test (lệnh sinh ra giá trị biên, đổi cờ, ghi/đọc bộ nhớ, nhánh). Các lệnh bình thường liền nhau thì gộp một dòng `\ldots` kèm số lượng (ví dụ "6 lệnh ADD/SUB bình thường, kết quả R5..R10 đúng tính tay").
3. Tối đa 6 dòng "lệnh → kết quả" mỗi test. Test dài (ALL_DEST, LOGIC_PATTERNS, MEM_LD_BASIC) tóm theo nhóm, ví dụ "13 lệnh LDR từ 0x00 đến 0xFC → R1..R14 nhận đúng mẫu bit" cộng 2-3 ví dụ đại diện.
4. Với lệnh đổi cờ: cờ SAU lệnh = NZCV_before của dòng KẾ TIẾP trong `_per_instr.txt` (NZCV viết theo thứ tự N,Z,C,V; bit 1 thì ghi tên cờ, ví dụ 0110 = Z,C). Không ghi cờ nếu lệnh không đổi cờ.
5. Với BEQ/B: ghi `\texttt{BEQ ...} $\to$ PC: 0x04 $\to$ 0x0C (taken)` hoặc `(not taken)`, lấy PCnext từ file. Với lệnh poison bị nhảy qua thì ghi "bị bỏ qua, R12 giữ 0" nếu khớp nội dung hiện có.
6. Dòng cuối (nếu test có kiểm tra trạng thái cuối): `\textbf{Cuối:}` các thanh ghi/ô nhớ quan trọng, lấy từ nội dung đang có (đã được kiểm chứng) hoặc từ dòng cuối trong `_per_instr.txt`.
Dùng macro để gọn mã nguồn, ví dụ định nghĩa ở đầu Chapter3.tex:
`\newcommand{\ins}[2]{\texttt{#1} $\to$ #2\\}` và dùng `\ins{ADDS R9,R4,R2}{\texttt{R9=0x80000000} (N,V)}`.
Ô nhiều dòng xuống dòng bằng `\\` (không dùng `\par` trong ô p).

## Giữ nguyên
- Cột 1 (tên test, yêu cầu tối thiểu, chữ nghiêng), cột 2 (mục tiêu), cột "Kết quả" (PASS, chu kỳ, checks) giữ y nguyên.
- Mục 3.1, 3.2, bảng `tab:test_extra`, mục 3.4 giữ nguyên.

Cuối cùng liệt kê ngắn thay đổi. Bỏ qua góp ý ngữ pháp trong GEMINI.md.
