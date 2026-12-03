# Nhiệm vụ: thống nhất thuật ngữ và định nghĩa từ viết tắt

Quy tắc chung:
- KHÔNG chạy lệnh shell. Chỉ sửa `Chapter1.tex`, `Chapter2.tex`, `Chapter3.tex`, `Chapter4.tex` (chỉ phần văn xuôi).
- Đọc và tuân thủ `_unslop_rules.md`, đặc biệt quy tắc 11 (thuật ngữ thống nhất) và 12 (từ viết tắt định nghĩa ở lần dùng đầu).
- TUYỆT ĐỐI KHÔNG sửa: số liệu, giá trị thanh ghi, tên test, tên tín hiệu, khối `lstlisting` (log), nội dung bảng (`longtable`, `tabular`), `\wavefig`, `\label`, `\caption`, hình TikZ. Chỉ sửa câu văn xuôi và tiêu đề.
- Không bịa nghĩa của từ viết tắt: chỉ dùng nghĩa đúng của tài liệu (Harris & Harris, ARM) hoặc của chính project. Nếu không chắc nghĩa một từ viết tắt, KHÔNG định nghĩa, và liệt kê từ đó ở phần báo cáo cuối.

## Việc 1: từ viết tắt định nghĩa ở lần dùng đầu
Đọc báo cáo theo thứ tự (Chương 1 đến 4, kể cả mục lục thì bỏ qua). Với mỗi từ viết tắt dưới đây, tìm lần xuất hiện ĐẦU TIÊN trong văn xuôi (không tính tên file, tên tín hiệu trong \texttt, bảng) và đảm bảo ở đó có dạng "Tên đầy đủ (VIẾT TẮT)". Nếu lần đầu tiên nằm trong bảng hoặc tên tín hiệu thì định nghĩa ở câu văn xuôi gần nhất trước nó.
Danh sách cần xét: DUT (Design Under Test), RTL (Register-Transfer Level), ISA (Instruction Set Architecture), REQ (yêu cầu, mã truy vết `REQ-...` do nhóm đặt), NZCV (bốn cờ trạng thái Negative, Zero, Carry, oVerflow), RAW (Read After Write, phụ thuộc dữ liệu: lệnh sau đọc kết quả lệnh trước), DMEM / IMEM (Data Memory / Instruction Memory), RF (Register File), PC (Program Counter), ALU (Arithmetic Logic Unit), LDR/STR/BEQ (chỉ cần nêu một lần ở Chương 1 rằng đề gọi LD/ST/BEQ và ARM gọi LDR/STR/BEQ; nếu đã có thì thôi), UVM (Universal Verification Methodology), SVA nếu có xuất hiện. Từ rất quen (CPU, ALU, ARM, PC) chỉ cần định nghĩa nếu chưa có ở đâu cả; một dòng ngắn ở Chương 1 là đủ.
Không lặp lại định nghĩa lần thứ hai.

## Việc 2: thống nhất thuật ngữ
- Mỗi khối dùng một tên cố định: `Driver`, `Monitor`, `Reference Model`, `Scoreboard`, `Coverage`, `DUT`, `Test case`/`test` (chọn một cách gọi: "test" hoặc "test case", dùng thống nhất cho cả báo cáo; ưu tiên "test").
- Các ví dụ đời thường (người ra đề, camera, đáp án mẫu, giám khảo, sổ theo dõi...) chỉ được xuất hiện trong tiêu đề subsection và MỘT câu đầu mô tả khối ở Chương 2. Xóa hoặc thay bằng tên kỹ thuật ở mọi chỗ khác trong văn xuôi.
- Tìm các cặp gọi khác nhau cho cùng một thứ và thống nhất: ví dụ "mô hình chuẩn/đáp án mẫu/mô hình tham chiếu" -> `Reference Model`; "bộ so sánh/giám khảo" -> `Scoreboard`; "kiểm chứng/kiểm thử/kiểm tra" dùng nhất quán theo nghĩa (kiểm chứng = verification cả quá trình, kiểm thử = chạy test); "lỗi chèn/mutant/lỗi cài sẵn" chọn "mutant" (giải thích một lần ở Chương 2 là "lỗi được chèn có chủ đích vào DUT").
- Giữ tiếng Việt tự nhiên, không dịch cưỡng ép thuật ngữ quen (Scoreboard, Driver, Monitor, waveform, log, test, PASS/FAIL).

## Báo cáo cuối
Liệt kê ngắn: (a) từ viết tắt đã định nghĩa ở đâu (chương, mục), (b) từ viết tắt bạn không chắc nghĩa nên bỏ qua, (c) các cặp thuật ngữ đã thống nhất. Bỏ qua góp ý ngữ pháp trong GEMINI.md.
