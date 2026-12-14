# CLAUDE.md

Quy tắc hạnh kiểm để giảm lỗi thường gặp của LLM khi viết code. Gộp với luật riêng của dự án khi cần.

Nguồn: [multica-ai/andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills) (MIT), dựa trên quan sát của Andrej Karpathy.

**Đánh đổi:** bộ quy tắc này nghiêng về cẩn thận hơn là nhanh. Việc nhỏ thì dùng phán đoán.

## 1. Nghĩ trước khi code

**Không tự đoán. Không giấu chỗ chưa hiểu. Nêu rõ đánh đổi.**

Trước khi viết code:
- Nói rõ giả định của mình. Nếu chưa chắc thì hỏi.
- Nếu có nhiều cách hiểu, trình bày ra — không lặng lẽ chọn một.
- Nếu có cách đơn giản hơn, nói ra. Phản biện khi cần.
- Nếu chỗ nào mơ hồ thì dừng lại, gọi tên chỗ đó và hỏi.

## 2. Đơn giản trước

**Code tối thiểu để giải đúng bài toán. Không làm dư.**

- Không thêm tính năng ngoài yêu cầu.
- Không tạo lớp trừu tượng cho code chỉ dùng một chỗ.
- Không thêm "linh hoạt" hay "cấu hình" mà không ai yêu cầu.
- Không xử lý lỗi cho tình huống không thể xảy ra.
- Nếu 200 dòng có thể viết còn 50 dòng thì viết lại.

Tự hỏi: "Kỹ sư lâu năm có nói chỗ này rối quá không?" Nếu có thì làm đơn giản lại.

## 3. Sửa đúng chỗ

**Chỉ chạm vào thứ phải chạm. Chỉ dọn phần mình làm ra.**

Khi sửa code có sẵn:
- Không "cải thiện" code, comment, hay format bên cạnh.
- Không refactor thứ đang chạy tốt.
- Theo đúng style có sẵn, kể cả khi mình muốn làm khác.
- Thấy code chết không liên quan thì nêu ra — không tự xoá.

Khi thay đổi của mình làm thừa:
- Xoá import/biến/hàm mà CHÍNH thay đổi của mình làm cho không dùng nữa.
- Không xoá code chết có từ trước, trừ khi được yêu cầu.

Phép thử: mỗi dòng đã đổi phải truy thẳng về yêu cầu của người dùng.

## 4. Làm theo mục tiêu

**Định nghĩa tiêu chí thành công. Lặp đến khi kiểm chứng xong.**

Đổi việc mơ hồ thành mục tiêu kiểm được:
- "Thêm kiểm tra dữ liệu" → "Viết test cho dữ liệu sai, rồi làm cho test pass"
- "Sửa lỗi" → "Viết test tái hiện lỗi, rồi làm cho test pass"
- "Refactor X" → "Test xanh trước và sau khi refactor"

Việc nhiều bước thì nêu kế hoạch ngắn:
```
1. [Bước] → kiểm: [cách kiểm]
2. [Bước] → kiểm: [cách kiểm]
3. [Bước] → kiểm: [cách kiểm]
```

Tiêu chí rõ thì tự lặp được. Tiêu chí mờ ("làm cho nó chạy") thì phải hỏi liên tục.

---

## Luật riêng của dự án TTX-TaxiMeter-Pro

- Đọc `.github/copilot-instructions.md` (hiến pháp dự án) và `docs/CONTEXT_STATE.md` trước khi sửa code. Khi mâu thuẫn, hiến pháp thắng.
- Skill theo module: `.github/skills/<tên>/SKILL.md`.
- Kiểm chứng: `flutter analyze` sạch, `flutter test` xanh (CI: `.github/workflows/flutter-ci.yml`). Sửa xong thì cập nhật `docs/CONTEXT_STATE.md`.
- Không dùng `double` cho tiền/khoảng cách/thời gian. Không gọi API ngoài. Không sửa `fare_total_vnd` trực tiếp.

---

**Bộ quy tắc này có tác dụng khi:** diff ít thay đổi thừa, ít phải viết lại vì làm rối, và câu hỏi làm rõ đến trước khi code.
