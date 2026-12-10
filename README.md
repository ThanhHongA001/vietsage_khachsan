# vietsage_khachsan

Ứng dụng Flutter hỗ trợ **tự động build & phát hành trên GitHub Actions** và **tự động cập nhật APK (In-App Auto-Update)** trên Android mỗi khi có commit mới đẩy lên nhánh `main`.

## Cơ chế tự động cập nhật
1. Mỗi khi push code lên nhánh `main`, workflow [`.github/workflows/auto_release.yml`](.github/workflows/auto_release.yml) tự động:
   - Tăng `buildNumber` (`100 + GITHUB_RUN_NUMBER`).
   - Chạy `flutter analyze` và `flutter test`.
   - Build file `.apk` bản release ký cố định bằng khóa trong GitHub Secrets (`ANDROID_KEYSTORE_*`).
   - Tạo GitHub Release mới nhất kèm file `.apk` và tệp `update.json`.
2. Khi mở ứng dụng (hoặc quay lại ứng dụng sau mỗi 5 phút / bấm nút **Kiểm tra cập nhật ngay**):
   - App tải `update.json` từ GitHub Release mới nhất (`https://github.com/ThanhHongA001/vietsage_khachsan/releases/latest/download/update.json`).
   - Nếu `buildNumber` trên GitHub lớn hơn bản đang cài, app **tự động tải APK** và mở trình cài đặt Android để cập nhật trực tiếp đè lên phiên bản hiện tại (giữ nguyên dữ liệu ứng dụng).

## Phát triển & đẩy cập nhật
```bash
git add .
git commit -m "Mô tả thay đổi"
git push origin main
```
Sau khi GitHub Actions chạy xong (~3-5 phút), mở app trên điện thoại Android là ứng dụng sẽ tự động tải và cài phiên bản mới.
