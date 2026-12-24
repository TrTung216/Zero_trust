# AGENTS.md

Hướng dẫn cho AI agent (và thành viên mới) làm việc trong repo này.

## Dự án

Hệ thống truy cập ứng dụng nội bộ từ xa theo mô hình Zero Trust: một cổng đăng nhập, MFA, SSO, phân quyền theo vai trò, truy cập SSH/RDP tới đúng máy được cấp. Nhóm 5 người, thời gian 5 tuần.

## Công nghệ

- Ubuntu Server, Docker Compose
- Keycloak + PostgreSQL, OpenLDAP hoặc Samba AD
- OIDC, TOTP, WebAuthn
- Nginx + oauth2-proxy
- step-ca, DNS nội bộ
- NetBird tự cài (WireGuard), OpenSSH, xrdp
- Ứng dụng mẫu: Nextcloud, Gitea, Grafana
- Log: Grafana Alloy, Loki, Grafana

## Cấu trúc thư mục (đề xuất)

| Thư mục | Nội dung | Phụ trách |
|---|---|---|
| `infra/` | Compose, mạng, DNS, step-ca | TV1 |
| `identity/` | Keycloak, LDAP | TV2 |
| `proxy/` | Nginx, oauth2-proxy | TV3 |
| `apps/` | Nextcloud, Gitea, Grafana | TV3 |
| `remote-access/` | NetBird, máy đích SSH/RDP | TV4 |
| `logging/` | Alloy, Loki, dashboard | TV5 |
| `tests/` | Kịch bản kiểm thử, kết quả | TV5 |
| `docs/` | Kiến trúc, phân quyền, hướng dẫn | Cả nhóm |

## Nguyên tắc bảo mật bắt buộc

1. Mặc định từ chối. Chỉ mở quyền được ghi trong `docs/phan-quyen.md`.
2. Không commit mật khẩu, token, client secret, khóa riêng, file `.env`. Chỉ commit `.env.example` với giá trị giả.
3. Không publish cổng ứng dụng ra host; người dùng đi qua reverse proxy.
4. Không tắt kiểm tra TLS (`curl -k`, `insecure_skip_verify`, `ssl_insecure_skip_verify`).
5. Không mở quyền NetBird tới cả dải mạng; cấp theo nhóm, máy đích và cổng.
6. Không dùng tài khoản hay dữ liệu thật của doanh nghiệp.

Ngoại lệ duy nhất cho mục 5 là cấu hình VPN truyền thống dùng để so sánh, đặt trong `tests/` và chạy tách biệt.

## Quy ước làm việc

- Quy ước nhánh, commit, PR và đặt tên: xem `.agents\SKILL.md`, đọc trước khi tạo nhánh hoặc viết code.
- Ghi phiên bản cụ thể cho image Docker, không dùng `latest`.
- Sửa phân quyền thì cập nhật cả cấu hình, `docs/phan-quyen.md` và bài kiểm thử.

## Lệnh thường dùng

Áp dụng khi file Compose gốc đã được tạo ở thư mục repo.

```bash
cp .env.example .env              # điền giá trị cục bộ
docker compose config --quiet     # kiểm tra cấu hình
docker compose up -d              # khởi động
docker compose ps                 # trạng thái
docker compose logs -f <service>  # xem log
```

## Khi agent sửa code

- Đọc cấu hình liên quan trước khi sửa; chỉ sửa trong phạm vi được yêu cầu.
- Hỏi trước khi xóa volume, dữ liệu, chứng chỉ CA hoặc đổi cấu trúc phân quyền.
- Chạy `docker compose config --quiet` sau khi sửa Compose.
- Báo rõ phần nào đã kiểm thử, phần nào chưa.

## Tiêu chí hoàn thành

- Người đúng quyền truy cập được; người trái quyền bị từ chối.
- Thu hồi quyền có hiệu lực, kể cả với phiên đang đăng nhập.
- Đăng nhập và truy cập được ghi log.
- Tài liệu được cập nhật; không có secret trong commit.

## Viết code và review

Trước khi thêm tính năng, sửa lỗi hoặc review, đọc và làm theo `.agents\SKILL.md`.