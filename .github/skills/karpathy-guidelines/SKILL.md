---
name: karpathy-guidelines
description: Quy tắc hạnh kiểm để giảm lỗi thường gặp của LLM khi viết code — hỏi trước khi code, làm đơn giản, sửa đúng chỗ, và định nghĩa tiêu chí kiểm chứng. Dùng khi viết, rà soát, hoặc refactor code.
license: MIT
---

# Skill: karpathy-guidelines

Nguồn: [multica-ai/andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills), dựa trên quan sát của Andrej Karpathy về lỗi của LLM khi viết code.

**Đánh đổi:** bộ quy tắc này nghiêng về cẩn thận hơn là nhanh. Việc nhỏ (sửa lỗi chính tả, đổi một dòng rõ ràng) thì dùng phán đoán, không cần theo đủ mọi bước.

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
- "Thêm kiểm tra dữ liệu" → "Viết test cho dữ liệu sai, rồi làm cho test xanh"
- "Sửa lỗi" → "Viết test tái hiện lỗi, rồi làm cho test xanh"
- "Refactor X" → "Test xanh trước và sau khi refactor"

Việc nhiều bước thì nêu kế hoạch ngắn:
```
1. [Bước] → kiểm: [cách kiểm]
2. [Bước] → kiểm: [cách kiểm]
3. [Bước] → kiểm: [cách kiểm]
```

Tiêu chí rõ thì tự lặp được. Tiêu chí mờ ("làm cho nó chạy") thì phải hỏi liên tục.

## Áp dụng trong repo này

- Luật dự án nằm ở `.github/copilot-instructions.md`. File đó thắng khi mâu thuẫn.
- Kiểm chứng bắt buộc: `flutter analyze` sạch và `flutter test` xanh. CI: `.github/workflows/flutter-ci.yml`.
- Sửa xong thì cập nhật `docs/CONTEXT_STATE.md` (luật số 2 của dự án).
- Phần cước, GPS, VietQR: giữ nguyên `int` và engine PURE. Đây là luật bất biến, không phải chỗ để "cải thiện".

---

**Dấu hiệu bộ quy tắc này có tác dụng:** diff ít thay đổi thừa, ít phải viết lại vì làm rối, câu hỏi làm rõ đến trước khi code chứ không phải sau khi sai.
