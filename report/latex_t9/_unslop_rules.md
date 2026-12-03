---
name: unslop
description: Use this skill whenever writing or editing prose (reports, LaTeX chapters, README, explanations), especially Vietnamese or English technical reports, to remove typical AI writing tells such as em dashes, filler phrases and empty summaries.
---

# Unslop: viết như người, không như AI

Áp dụng cho mọi văn bản bạn viết hoặc sửa (kể cả trong file .tex, .md). Không đổi ý nghĩa kỹ thuật, số liệu, tên file, tên tín hiệu, trích log.

## Quy tắc cứng
1. KHÔNG dùng em dash (—) hay en dash (–) làm dấu câu. Thay bằng dấu chấm, dấu phẩy, dấu hai chấm hoặc tách thành hai câu. Dải số dùng chữ "đến" hoặc dấu gạch nối thường (ví dụ R0-R14). Trong LaTeX không dùng `---` làm dấu ngắt câu; `--` chỉ dùng cho dải số hoặc tên ghép như Driver-Monitor.
2. KHÔNG dùng dấu `;` để nối hai ý dài. Tách câu.
3. Tránh dấu ngoặc đơn để chèn ý phụ dài. Chỉ dùng cho giải thích ngắn (viết tắt, đơn vị).
4. Bỏ câu mở đầu và kết rỗng: "Điều quan trọng là", "Cần lưu ý rằng", "Nhìn chung", "Tóm lại", "Có thể thấy rằng", "đóng vai trò then chốt", "toàn diện", "mạnh mẽ", "linh hoạt", "tối ưu", "bức tranh tổng thể". English: delve, leverage, robust, seamless, crucial, "it is worth noting".
5. Không lặp lại ý ở đầu và cuối mục. Không viết câu tổng kết cho mục chỉ có hai ba câu.
6. Không dùng cấu trúc "Không chỉ... mà còn...", "Không phải X mà là Y" nhiều lần. Tối đa một lần mỗi chương.
7. Không dùng bộ ba liệt kê tự động (ba tính từ, ba ví dụ) khi nội dung chỉ có hai.
8. Câu dài ngắn đan xen. Ưu tiên câu chủ động, chủ ngữ rõ, động từ cụ thể ("Driver nạp lệnh vào bộ nhớ" thay cho "Driver chịu trách nhiệm cho việc nạp lệnh").
9. Dùng số liệu và tên cụ thể (tên test, tên file, số chu kỳ) thay vì nhận xét chung chung.
10. Tên khối, tên tín hiệu giữ nguyên bằng \texttt{}. Không thêm biểu tượng, không in đậm tràn lan.
11. Thuật ngữ thống nhất: một khái niệm dùng một tên cố định xuyên suốt báo cáo (ví dụ luôn là 	exttt{Scoreboard}, không lúc là "giám khảo", lúc là "bộ so sánh"). Các ví dụ đời thường (người ra đề, camera, đáp án mẫu, giám khảo) chỉ dùng MỘT lần ở chỗ giới thiệu khối, sau đó dùng tên kỹ thuật.
12. Từ viết tắt phải được định nghĩa ở lần dùng đầu tiên trong báo cáo (ví dụ "Design Under Test (DUT)", "Read After Write (RAW)"): chỉ viết đúng nghĩa có trong tài liệu, không bịa. Từ quen thuộc của ngành (CPU, ALU, PC, ARM) không cần định nghĩa.

(Quy tắc 11 và 12 tham khảo mục Writing Quality Check của academic-research-skills, Cheng-I Wu, CC BY-NC 4.0.)

## Khi sửa file có sẵn
- Tìm bằng grep: `—`, `–`, `---`, và các cụm ở mục 4. Sửa hết.
- Không động vào nội dung trong lstlisting, trích log, bảng số liệu.
- Sau khi sửa, đọc lại từng đoạn: nếu nghe như quảng cáo hoặc báo cáo máy, viết lại ngắn hơn.
