---
name: run-security-tests
description: Hướng dẫn thực thi các kịch bản kiểm thử bảo mật, đối chiếu phân quyền, so sánh phạm vi mạng Zero Trust vs VPN truyền thống, đo hiệu năng và xuất báo cáo sạch vào tests/results/ theo tests/test-plan.md. Dùng khi thực hiện kiểm thử Tuần 2–4 hoặc tổng hợp kết quả cho TV5.
---

# Thực thi kiểm thử bảo mật và tổng hợp báo cáo (Zero Trust)

## 1. Bắt buộc đọc trước khi chạy

1. Đọc `tests/test-plan.md` (38 ca kiểm thử nhóm A–H), `tests/results/README.md` và `docs/phan-quyen.md`.
2. Đọc `infra/infra-contract.md` (IP lab, tên miền, bảng cổng được phép mở trên `zt-server`).
3. Chỉ chạy trong môi trường lab giả lập (`*.corp.internal`, `192.168.56.0/24`, `10.99.0.0/24`). Tuyệt đối không dùng tài khoản hoặc dữ liệu thật.

## 2. Phân tách ca kiểm thử AI chạy được vs cần thành viên thao tác

- **AI có thể hỗ trợ/chạy qua CLI (khi máy có đủ công cụ và kết nối lab):**
  - `TC-A01`, `TC-A05`: `curl -I` kiểm tra chặn chưa đăng nhập và redirect HTTP → HTTPS (dùng `--cacert <root_ca.crt>`, **không** dùng `curl -k`).
  - `TC-B07`, `TC-B08`: `nmap -sT` quét cổng `zt-server` đối chiếu `infra/infra-contract.md`; `curl` gửi header giả mạo `X-Auth-Request-User` / `X-Auth-Request-Groups`.
  - `TC-C06`: kiểm tra kết nối trực tiếp tới IP LAN máy đích bị `ufw` chặn khi không qua `wt0`.
  - `TC-F01`, `TC-F02`, `TC-F03`: `openssl s_client` kiểm tra chuỗi tin cậy `step-ca`; `curl` không có Root CA phải lỗi TLS; quét log Keycloak/Nginx/`oauth2-proxy`/Loki tìm chuỗi nhạy cảm (`password`, `Authorization: Bearer`, `Set-Cookie`, `client_secret`).
  - `TC-G01`, `TC-G02`: chạy `nmap`/`curl`/`nc` so sánh phạm vi nhìn thấy giữa `tests/vpn-baseline/` (`10.99.0.0/24`) và NetBird Zero Trust.
  - `TC-H03`: chạy `curl -w` / `k6` đo độ trễ `p50`/`p95`/`p99`.
- **Cần thành viên thao tác trực tiếp trên trình duyệt / thiết bị thật:**
  - `TC-A02`, `TC-A03`: đăng ký và xác thực TOTP (quét QR) và WebAuthn (Windows Hello / TouchID / Security Key).
  - `TC-B01`–`TC-B06`, `TC-B09`, `TC-B10`: đăng nhập tương tác SSO và kiểm tra quyền hiển thị trên Nextcloud, Gitea, Grafana, Loki, Keycloak Admin, NetBird Dashboard.
  - `TC-C01`–`TC-C05`, `TC-D01`–`TC-D05`, `TC-E01`–`TC-E03`, `TC-G03`, `TC-H01`, `TC-H02`: các bước tương tác trình duyệt, SSH/RDP, chờ hết hạn phiên/khóa tài khoản, bắt gói tin Wireshark.

> Nếu không có kết nối tới môi trường lab hoặc thiếu công cụ (`nmap`, `k6`, `openssl`), báo rõ các ca bị chặn/chưa chạy — **không bao giờ bịa kết quả kiểm thử**.

## 3. Nguyên tắc an toàn và làm sạch dữ liệu báo cáo

1. **Không tắt kiểm tra TLS** (`curl -k`, `insecure_skip_verify`) khi kiểm thử hệ thống Zero Trust.
2. **Che toàn bộ thông tin nhạy cảm** trước khi ghi vào `tests/results/`: thay mật khẩu, access/ID/refresh token, cookie phiên, client secret, private key bằng `<REDACTED>`.
3. **Không commit** file `*.pcap`, `*.pcapng`, `wg*.conf`, `*.wg.conf` hay file tạm trong `tests/results/tmp/`.

## 4. Định dạng lưu kết quả

1. Lưu kết quả vào `tests/results/YYYY-MM-DD-<nhom-test>.md` (hoặc `.csv` cho dữ liệu đo hiệu năng), ví dụ:
   - `tests/results/2026-01-20-tls-and-ports.md`
   - `tests/results/2026-01-22-vpn-vs-zero-trust.md`
2. Mỗi file kết quả ghi rõ: ngày chạy, môi trường/IP lab, bảng `Mã TC | Kết quả (Đạt / Không đạt / Bị chặn) | Bằng chứng đã làm sạch | Ghi chú độ trễ hoặc lỗi`.
3. Cập nhật bảng tổng hợp ở mục 4 của `tests/test-plan.md` sau khi hoàn thành từng đợt kiểm thử.
4. Chạy `bash tests/verify-tests.sh` trước khi commit.
