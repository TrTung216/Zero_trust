# Truy cập ứng dụng nội bộ từ xa theo mô hình Zero Trust

Đồ án môn học: nhân viên làm việc từ xa truy cập ứng dụng nội bộ qua một cổng đăng nhập có MFA, và chỉ vào được những tài nguyên được cấp quyền, thay cho VPN mở cả dải mạng.

> **Trạng thái:** đang ở giai đoạn thiết kế. Mã triển khai chưa có.

## Chức năng dự kiến

- Đăng nhập một lần (SSO) cho Nextcloud, Gitea, Grafana
- Xác thực đa yếu tố bằng TOTP và WebAuthn
- Phân quyền theo vai trò
- Truy cập SSH/RDP tới đúng máy được cấp
- Quản lý phiên, khóa tài khoản, thu hồi quyền, ghi log

## Công nghệ

| Phần | Công nghệ |
|---|---|
| Định danh | Keycloak, PostgreSQL, OpenLDAP hoặc Samba AD |
| Cổng web | Nginx, oauth2-proxy |
| Truy cập từ xa | NetBird (WireGuard) |
| Chứng chỉ | step-ca |
| Log | Grafana Alloy, Loki |
| Triển khai | Ubuntu Server, Docker Compose |

## Tài liệu

- [Khảo sát và yêu cầu](docs/khao-sat.md) (kịch bản doanh nghiệp giả định)
- [Bảng phân quyền](docs/phan-quyen.md)
- [Kiến trúc và luồng xác thực](docs/kien-truc.md)
- [Quy ước cho thành viên và AI agent](AGENTS.md)

## Phân công

| Thành viên | Phụ trách |
|---|---|
| TV1 (trưởng nhóm) | Khảo sát, kiến trúc, phân quyền, CA nội bộ |
| TV2 | Keycloak, LDAP, MFA |
| TV3 | Reverse proxy, SSO |
| TV4 | SSH/RDP, chính sách truy cập |
| TV5 | Log, kiểm thử, so sánh VPN, tài liệu người dùng |

## Tiến độ

- [ ] Tuần 1: thiết kế, nền tảng, HTTPS bằng CA nội bộ
- [ ] Tuần 2: đăng nhập Grafana qua Keycloak có MFA
- [ ] Tuần 3: đủ 3 ứng dụng SSO, SSH/RDP đúng quyền
- [ ] Tuần 4: tích hợp và kiểm thử
- [ ] Tuần 5: tài liệu, demo, bàn giao

## Cài đặt

Hướng dẫn sẽ được bổ sung khi có file Docker Compose.

## Lưu ý bảo mật

Không commit mật khẩu, token, khóa riêng hay file `.env`. Chỉ dùng tài khoản giả lập.
