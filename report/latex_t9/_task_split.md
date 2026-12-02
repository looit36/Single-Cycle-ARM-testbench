# Nhiệm vụ: tách bảng test plan thành test bắt buộc và test bổ sung

Quy tắc chung:
- KHÔNG chạy lệnh shell. Chỉ sửa `Chapter3.tex`.
- Tuân thủ `_unslop_rules.md`.
- KHÔNG đổi bất kỳ số liệu, giá trị kỳ vọng, chuỗi lệnh nào đang có trong bảng `tab:test_plan` (đã được kiểm chứng). Chỉ sắp xếp lại và rút gọn chữ ở bảng bổ sung.
- Giữ nguyên mục 3.1, 3.2 (bảng truy vết đủ 24 test), 3.4.
- Giữ kiểu cột `>{\raggedright\arraybackslash}p{...}` như hiện tại.

## Thay mục 3.3 bằng:

### 3.3 Test plan
Một đoạn ngắn: bộ test gồm 24 test. 12 test bắt buộc phủ đúng các trường hợp tối thiểu đề yêu cầu cho từng nhóm (ADD/SUB, AND/OR, LD, ST, BEQ, Integration, Reset). 12 test bổ sung tăng độ tin cậy (chuỗi phụ thuộc, quét địa chỉ, nhánh lùi, giữ cờ, ngẫu nhiên). Riêng 12 test bắt buộc đã đủ phát hiện cả 7 lỗi chèn ở Chương 4. Giữ câu về tín hiệu quan sát và tiêu chí PASS/FAIL (tham chiếu mục 3.1 và Bảng `\ref{tab:sb_fields}`).

#### Bảng test bắt buộc (giữ label `tab:test_plan`)
Thêm cột đầu "Yêu cầu tối thiểu của đề" ngắn (ví dụ "Toán hạng bằng 0"). Các cột còn lại như bảng hiện tại. Đúng 12 hàng, theo thứ tự:
| Test | Yêu cầu tối thiểu của đề |
|---|---|
| ADD_SUB_ZERO | ADD/SUB: toán hạng bằng 0 |
| ADD_SUB_EQUAL | ADD/SUB: hai toán hạng bằng nhau |
| ADD_SUB_SIGNED_BOUNDARY | ADD/SUB: số âm/dương, giá trị biên |
| ADD_SUB_ALL_DEST | ADD/SUB: ghi đúng thanh ghi đích |
| LOGIC_PATTERNS | AND/OR: mẫu toàn 0, toàn 1, bit xen kẽ |
| LOGIC_IMM_ONE_OPERAND | AND/OR: chỉ một toán hạng có bit 1 |
| MEM_LD_BASIC | LD: nhiều địa chỉ, dữ liệu 0 và nhiều mẫu bit |
| MEM_ST_OVERWRITE_READBACK | ST: ghi nhiều giá trị, ghi đè, đọc lại |
| BRANCH_BEQ_TAKEN | BEQ: bằng nhau, taken |
| BRANCH_BEQ_NOT_TAKEN | BEQ: khác nhau, not-taken |
| INTEG_BOOK_TAKEN | Integration: đủ 7 lệnh, LD/ST và BEQ cùng chương trình |
| RESET_MID_REINIT | Reset: khởi tạo lại và chạy lại |
Để vừa trang, có thể gộp cột "Test" và "Yêu cầu tối thiểu" vào một ô (tên test dòng trên, yêu cầu dòng dưới, chữ nghiêng).

#### Bảng test bổ sung (label `tab:test_extra`)
Bảng ngắn, cột: Test, Mục đích (1 câu), Kết quả (PASS, chu kỳ, checks). Thứ tự: ADD_SUB_RAW_CHAIN, MEM_ADDR_SWEEP, BRANCH_FLAG_PERSIST, BRANCH_LOOP_BACKWARD, BRANCH_BEQ_BACKWARD_TAKEN, INTEG_BOOK_NOT_TAKEN, INTEG_DATA_FLOW, RANDOM_1/2/3 (GỘP thành MỘT hàng: ba seed, cùng cách sinh; cột kết quả ghi đủ ba bộ số chu kỳ/checks), RESET_MID_RETAIN, RESET_FLAGS_CLEAR. Mục đích lấy từ nội dung bảng hiện tại, viết gọn. Số chu kỳ và checks giữ đúng như bảng hiện tại.

Nếu chỗ nào khác trong `Chapter3.tex` nói "24 test" trong bảng 3.3 thì sửa cho khớp cấu trúc mới. Cuối cùng liệt kê ngắn thay đổi. Bỏ qua góp ý ngữ pháp trong GEMINI.md.
