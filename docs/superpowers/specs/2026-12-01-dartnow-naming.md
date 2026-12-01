# DartNow: tên app, slogan và thuật ngữ vai trò

Ngày: 2026-12-01 · Trạng thái: chủ dự án quyết định · Thay cho tên cũ "Cộng đồng nhiếp ảnh gia"

## 1. Tên và slogan

| | Nội dung | Dùng ở |
|---|---|---|
| Tên app | **DartNow** | Tên dưới icon (Android `app_name`, iOS `CFBundleDisplayName`), chuỗi `appName`, cửa hàng ứng dụng |
| Câu đi kèm tên | **DartNow: bắt, chụp ngay** | Màn đăng nhập (tiêu đề "DartNow" + dòng nhấn "bắt, chụp ngay"), chuỗi `appTagline` |
| Slogan | **DartNow — Đặt nhanh, chụp ngay, trả ảnh cấp tốc.** | Dòng giới thiệu ở màn đăng nhập, mô tả cửa hàng, chuỗi `appSlogan` |

Tên dưới icon chỉ là "DartNow" vì iOS và Android cắt tên dài.

## 2. Thuật ngữ vai trò

| Thuật ngữ | Nghĩa | Thay cho chữ cũ trong giao diện | Mã |
|---|---|---|---|
| **Dartor** | Khách đi chụp ảnh (người đặt lịch, được chụp) | "khách", "khách hàng" khi nói về người đặt chụp | role `customer` |
| **Darter** | Thợ chụp ảnh (nhà cung cấp cá nhân) | "thợ ảnh", "thợ chụp", "nhiếp ảnh gia" khi nói chung về người nhận chụp | `providerType = photographer` |
| **DartKing** | Nhiếp ảnh gia chuyên nghiệp (hạng đã duyệt giải thưởng, trước gọi là NAG) | "Nhiếp ảnh gia" khi là tên hạng, nhãn "Nhiếp ảnh gia · n giải" | `providerType = artist` |
| **DartHub** | Studio chụp ảnh | "Studio", "studio" khi nói về doanh nghiệp studio | `providerType = studio` |

## 3. Luật thay chữ

- Thuật ngữ là danh từ riêng: viết hoa đúng như bảng, không thêm dấu, không chia số nhiều ("các Darter").
- Khi câu nói chung về mọi nhà cung cấp (cả Darter, DartKing, DartHub), dùng "Darter" nếu chỉ người, hoặc giữ cách nói trung tính có sẵn ("nhà cung cấp") nếu câu cần bao cả DartHub.
- "khách" chỉ đổi thành "Dartor" khi chỉ người đặt chụp. Giữ nguyên khi là từ ghép khác nghĩa: "khách sạn", "khách quan", "khách mời" của sự kiện nếu không phải người đặt chụp.
- "Studio" giữ nguyên khi là chữ trong tên riêng do người dùng đặt ("Studio Mây") hoặc khi nói về không gian chụp trong nhà ("chụp trong studio").
- Không đổi mã trong code, khoá chuỗi, tên route hay dữ liệu: chỉ đổi chữ người dùng đọc.
- Chữ trong ảnh, logo đối tác và văn bản pháp lý đã ký (điều khoản đã công bố) giữ nguyên cho tới khi có bản mới.
