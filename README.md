# TTX-TaxiMeter-Pro

Đồng hồ tính tiền taxi offline cho Android, dành cho một tài xế. Không backend, không dịch vụ trả phí, không gửi dữ liệu ra ngoài.

## Tính năng chính

- **Tính cước tất định:** cước luôn tính lại từ mẫu GPS thô, kết quả lặp lại khớp từng byte.
- **Chuyến đi & sổ cái bất biến:** sửa tiền qua `trip_adjustment`, xóa mềm vào thùng rác 30 ngày, xóa vĩnh viễn qua `trip_tombstone`.
- **Thanh toán VietQR offline:** tự sinh EMVCo TLV + CRC16, không gọi API ngoài.
- **Bản đồ offline:** PMTiles qua máy chủ tile cục bộ (loopback), biển giới hạn tốc độ, camera, POI.
- **Sao lưu & khôi phục:** tệp ZIP có checksum, khôi phục một transaction.

## Cấu trúc thư mục

| Thư mục | Nội dung |
|---|---|
| `lib/core/` | Engine tính cước, chính sách GPS, hình học (thuần, không I/O) |
| `lib/domain/` | Model, biểu giá, biển báo, giờ Việt Nam |
| `lib/data/` | Drift/SQLite, repository, backup, bản đồ, ngân hàng |
| `lib/ui/` | Màn hình; `common/theme.dart` và `common/widgets.dart` là bộ giao diện dùng chung |
| `lib/platform/` | GPS, độ sáng, tệp, giữ sáng màn hình |
| `assets/` | Dữ liệu biển báo, POI, style bản đồ, font glyph |

## Chạy và kiểm tra

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # sinh mã Drift (*.g.dart không commit)
flutter analyze
flutter test
flutter build apk --split-per-abi
```

CI trên GitHub Actions chạy đúng các bước trên; APK nằm trong artifact `ttx-taximeter-apks`.

## Giao diện

- Material 3, hai chế độ Tối (mặc định) và Sáng, chọn ở **Cài đặt → Giao diện**.
- Màu chủ đạo xanh ngọc; thẻ bo góc 20, viền mảnh; số tiền luôn là thành phần lớn nhất trên màn hình.
- Mọi màu, cỡ chữ, bo góc nằm trong `lib/ui/common/theme.dart`; ô số liệu, tiêu đề nhóm, ô cài đặt nằm trong `lib/ui/common/widgets.dart`.

## Quy tắc phát triển

Đọc `.github/copilot-instructions.md` (hiến pháp dự án) và `docs/CONTEXT_STATE.md` (nhật ký trạng thái) trước khi sửa code. Tóm tắt: chỉ dùng số nguyên cho tiền/khoảng cách/thời gian, engine phải thuần, không sửa trực tiếp `fare_total_vnd`, không xóa cứng chuyến, offline 100%.
