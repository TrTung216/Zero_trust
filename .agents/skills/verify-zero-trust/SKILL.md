---
name: verify-zero-trust
description: Chạy bộ kiểm tra tĩnh, kiểm tra cấu hình Docker Compose, quét lộ bí mật và kiểm tra đồng bộ tài liệu trước khi commit hoặc mở PR trong dự án Zero Trust. Dùng khi người dùng yêu cầu kiểm tra/verify dự án hoặc trước khi tạo PR.
---

# Kiểm tra trước khi mở PR (Verify Zero Trust)

## Cách làm

1. Xác định các module có thay đổi bằng `git status` và `git diff --name-only <nhánh-đích>...HEAD` (mặc định `<nhánh-đích>` là `release/v0.1` hoặc nhánh `release/*` hiện tại).
2. Chạy nhanh toàn bộ kiểm tra tĩnh bằng `bash tests/verify-all.sh`, hoặc chạy riêng theo module bị tác động:
   - **Infra (`infra/`):** `bash infra/tests/verify-infra.sh` *(khi TV1 bổ sung)* và `docker compose -f infra/compose.infra.yml --env-file infra/.env.example config --quiet`
   - **Identity (`identity/`):**
     - Kiểm tra tĩnh (không cần container đang chạy): `bash identity/tests/verify-compose.sh` và `bash identity/tests/verify-realm-template.sh`
     - Kiểm tra đầy đủ (khi stack đã chạy): `bash identity/tests/verify-identity.sh`
   - **Proxy (`proxy/`):** `bash proxy/tests/verify-proxy.sh` *(khi TV3 bổ sung)*
   - **Apps (`apps/`):** `bash apps/tests/verify-apps.sh`
   - **Remote Access (`remote-access/`):** `bash remote-access/tests/verify-remote-access.sh`
   - **Logging (`logging/`):** `bash logging/tests/verify-logging.sh` *(khi TV5 bổ sung)*
   - **Tests & VPN Baseline (`tests/`):** `bash tests/verify-tests.sh`
   - **Root Compose (`compose.yml`, Tuần 2–3):** `docker compose --env-file .env.example config --quiet` (nếu máy có cài Docker).
3. Kiểm tra an toàn Git và bí mật:
   - Đảm bảo `git status` không có file `.env`, `*.key`, `*.crt`, `*.pem`, `wg*.conf`, `*.pcap` chuẩn bị được commit.
   - Kiểm tra diff không chứa tag `:latest`, `curl -k`, `insecure_skip_verify`, `ssl_insecure_skip_verify`, hoặc secret cứng.
4. Kiểm tra đồng bộ tài liệu & hợp đồng:
   - Đổi phân quyền → đã cập nhật `docs/phan-quyen.md` và `tests/test-plan.md`?
   - Đổi OIDC client/claim → đã cập nhật `identity/keycloak/clients-contract.md`?
   - Đổi tên miền/IP/mạng/chứng chỉ → đã cập nhật `infra/infra-contract.md` và `docs/kien-truc.md`?
   - Đổi tên file trong `docs/` → kiểm tra không còn link Markdown bị gãy.

## Định dạng báo cáo

Trình bày ngắn gọn bảng kết quả:
- **Đã chạy & Đạt:** liệt kê chính xác từng lệnh đã chạy.
- **Lỗi (nếu có):** ghi rõ file/dòng và nguyên nhân.
- **Chưa kiểm tra được / Bỏ qua:** ghi rõ lý do (ví dụ máy hiện tại không cài Docker nên bỏ qua `docker compose config --quiet` hoặc kiểm thử runtime).
