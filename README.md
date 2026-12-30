# XSnip `v3.1.1`

[![Release](https://img.shields.io/github/v/release/HugoNguyenAn/XSnip?label=Release&color=0ea5e9&style=flat-square)](https://github.com/HugoNguyenAn/XSnip/releases/latest)
[![Platform](https://img.shields.io/badge/Platform-Windows%2010%20%2F%2011%20x64-0078D6?style=flat-square&logo=windows&logoColor=white)](https://github.com/HugoNguyenAn/XSnip/releases/latest)
[![Stack](https://img.shields.io/badge/.NET%2010-C%23%20%7C%20WPF%20%7C%20Win32-512BD4?style=flat-square&logo=dotnet&logoColor=white)](https://github.com/HugoNguyenAn/XSnip)
[![DPI](https://img.shields.io/badge/DPI-Per--Monitor%20v2-6366f1?style=flat-square)](https://github.com/HugoNguyenAn/XSnip)
[![Privacy](https://img.shields.io/badge/Privacy-100%25%20Offline-10b981?style=flat-square)](SECURITY.md)
[![License](https://img.shields.io/badge/License-All%20Rights%20Reserved-64748b?style=flat-square)](LICENSE.txt)

Công cụ chụp màn hình, chụp cuộn dài (`ScrollCap`) và chú thích nhanh cho Windows 10 / 11 x64.
Hoạt động cục bộ (offline), không thu thập dữ liệu, đóng gói sẵn `.NET 10` self-contained.

**[Tải bản mới nhất (Releases)](https://github.com/HugoNguyenAn/XSnip/releases/latest)** · **[English README](README.en.md)** · **[Security](SECURITY.md)** · **[License](LICENSE.txt)**

---

## Tính năng chính

- **Chụp màn hình tức thi (`Win + Shift + S`):**
  - Chạy luồng hook Win32 riêng (`XSnipHookThread`) độc lập với giao diện WPF nên không bị Windows ngắt do `LowLevelHooksTimeout`.
  - Tự khôi phục hook khi mở khóa màn hình, thức dậy từ Sleep hoặc Explorer khởi động lại.
  - Vô hiệu hóa phím Print Screen mặc định của Snipping Tool (`PrintScreenKeyForSnippingEnabled = 0`) nhưng vẫn giữ nguyên `Win + Shift + R` (Quay màn hình) và `Win + Shift + T` (OCR).
- **Overlay & Compass chuột phải 4 hướng:**
  - Kéo trái để chọn vùng · Click trái vào cửa sổ để chụp nhanh cửa sổ · Click vùng trống để chụp toàn màn hình.
  - Giữ chuột phải (~100ms) hoặc Middle-Click để bật/tắt `ScrollCap`.
  - Kéo chuột phải 4 hướng: `▲` Record (`Win+Shift+R`) · `▼` OCR (`Win+Shift+T`) · `◄` ScrollCap · `►` Full Screen.
  - Kính lúp soi pixel (`Alt` / `M`), hỗ trợ đa màn hình và Per-Monitor DPI v2.
- **Chụp cuộn dài (`ScrollCap`):**
  - Tự ghép ảnh mượt, tự dừng khi chạm đáy trang, hủy nhanh bằng double right-click hoặc `Esc`.
- **Cử chỉ Raw Input Precision Touchpad:**
  - Toàn hệ thống: chạm 3 ngón để chụp màn hình.
  - Trong Overlay: giữ 2 ngón (`150ms`) để bật ScrollCap.
  - Trong Editor: trượt 2 ngón để kéo ảnh · chạm 2 ngón để Copy · chạm 3 ngón để Undo · chạm 4 ngón để Clear.
- **Trình chỉnh sửa chú thích (`Editor`):**
  - 33 nhãn phím tắt Vim (`F`), bảng chọn màu nhanh (`Space`), giữ chuột phải + lăn chuột để chỉnh cỡ nét (`1 → 40`).
  - Đầy đủ công cụ: Bút (`W`), Highlight (`H`), Mũi tên (`A`), Hình khối/Ngoặc (`R`), Chữ (`T`), Đánh số (`N`), Làm mờ (`B`), Thước kẻ (`L`), Cắt ảnh (`K`), Tẩy (`X`), Beautify (`M`), Ghim ảnh nổi (`P`), OCR (`O`), Lưới (`Q`), Đánh dấu nháp (`D`).
  - Dual Toast hiển thị tức thi ở 2 góc màn hình, đổi ngôn ngữ trực tiếp **ENG / VIE** trong Settings (`5`).
- **Tùy biến nóng qua `config.ini`:** chỉnh màu sắc, độ mờ, phím tắt, tốc độ cuộn và ngưỡng cử chỉ không cần cài lại.

---

## Cài đặt (Windows 10 / 11 x64)

1. Tải **`XSnip-v3.1.1-Setup.zip`** tại [Releases](https://github.com/HugoNguyenAn/XSnip/releases/latest).
2. *(Tùy chọn)* Đối chiếu mã băm SHA-256 với [`SHA256SUMS.txt`](SHA256SUMS.txt):
   ```powershell
   Get-FileHash .\XSnip-v3.1.1-Setup.zip -Algorithm SHA256
   ```
3. Giải nén toàn bộ file zip ra một thư mục (không chạy trực tiếp bên trong cửa sổ xem zip).
4. Chạy **`Setup_XSnip.cmd`** và chọn **Yes** khi UAC hiện lên 1 lần duy nhất.
   - Thư mục cài đặt: `%LocalAppData%\Programs\XSnip`
   - Thư mục lưu ảnh mặc định: `%UserProfile%\Pictures\XSnip`
5. Nhấn **`Win + Shift + S`** để bắt đầu.

> Hướng dẫn trực quan đi kèm tại [`HUONG_DAN_XSNIP.html`](HUONG_DAN_XSNIP.html).

---

## Khắc phục sự cố trên Windows 11

Nếu cài đặt dừng ở bước `6/6` hoặc app bị chặn khi mở:
- Chạy [`XSnip_Diagnose_And_Fix.cmd`](XSnip_Diagnose_And_Fix.cmd) để gỡ cờ tải về (`Mark-of-the-Web`), kiểm tra trạng thái Smart App Control, sửa Task Scheduler `XSnip` và xuất log tại `Desktop\XSnip_Diag_Log.txt` (không can thiệp Windows Defender).
- Vì bản phát hành hiện chưa ký chứng chỉ EV Code Signing, SmartScreen có thể hiển thị cảnh báo lần đầu, và Smart App Control (`State=1/2`) có thể chặn tệp `.exe` chưa ký số.

---

## Phím tắt chính

| Phím / Thao tác | Chức năng |
| :--- | :--- |
| `Win + Shift + S` | Mở khung chụp màn hình (Overlay) |
| `Win + Shift + E` | Sửa nhanh ảnh trong Clipboard |
| `Win + Shift + R` | Quay màn hình Windows |
| `Win + Shift + T` | Quét chữ OCR Windows |
| Giữ chuột phải / Middle-Click | Bật/tắt `ScrollCap` |
| Kéo chuột phải 4 hướng | `▲` Record · `▼` OCR · `◄` ScrollCap · `►` Full Screen |
| `F` / `Space` / `5` (trong Editor) | Nhãn phím tắt / Chọn màu / Settings (ENG/VIE) |

---

## Gỡ cài đặt

Chạy `Uninstall_XSnip.cmd` để xóa Task Scheduler, shortcut và khôi phục `PrintScreenKeyForSnippingEnabled = 1`. Ảnh trong `Pictures\XSnip` được giữ nguyên.

---

<sub>© 2026 HugoNguyenAn · [License](LICENSE.txt) · [Security](SECURITY.md) · [Notices](NOTICE.txt)</sub>
