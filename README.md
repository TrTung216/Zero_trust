# Truy cập ứng dụng nội bộ từ xa theo mô hình Zero Trust

Đồ án môn học: nhân viên làm việc từ xa truy cập ứng dụng nội bộ qua một cổng đăng nhập duy nhất có MFA, và chỉ vào được đúng tài nguyên được cấp quyền, thay thế mô hình VPN truyền thống mở cả dải mạng.

> **Trạng thái:** Đang hoàn thiện cuối Tuần 1 / chuẩn bị tích hợp Tuần 2 trên nhánh `release/v0.1`. Các module `identity/`, `apps/`, `remote-access/` và `tests/` (kịch bản + VPN đối chứng) đã có cấu hình Compose và script kiểm tra tĩnh; `infra/`, `proxy/` và `logging/` triển khai tiếp ở Tuần 2.

## Chức năng chính

- Đăng nhập một lần (SSO) cho Nextcloud, Gitea, Grafana
- Xác thực đa yếu tố bắt buộc bằng TOTP và WebAuthn (`it-admin` bắt buộc WebAuthn)
- Phân quyền truy cập theo nhóm LDAP / vai trò Keycloak
- Truy cập SSH/RDP tới đúng máy đích và đúng cổng được cấp qua NetBird
- Quản lý phiên, khóa tài khoản chống brute-force, thu hồi quyền, ghi log tập trung

## Công nghệ (đã chốt)

| Phần | Công nghệ |
|---|---|
| Định danh | Keycloak 26, PostgreSQL 16.6, OpenLDAP |
| Cổng web | Nginx (`:443`), `oauth2-proxy` |
| Ứng dụng mẫu | Nextcloud 30, Gitea 1.22, Grafana 11 (DB chung image `postgres:16.6-alpine`) |
| Truy cập từ xa | NetBird tự cài (WireGuard), OpenSSH, `xrdp` |
| Chứng chỉ & DNS | `step-ca`, DNS nội bộ (`*.corp.internal`) |
| Log & giám sát | Grafana Alloy, Loki, Grafana |
| VPN đối chứng | WireGuard (`tests/vpn-baseline/`, tách biệt hoàn toàn) |
| Triển khai | Ubuntu Server 22.04/24.04 LTS, Docker Compose v2 |

## Tài liệu

### Tài liệu nền tảng & quy ước
- [Đề tài và mục tiêu sản phẩm](docs/de-tai-truy-cap-ung-dung-noi-bo-zero-trust.md)
- [Kế hoạch thực hiện 5 tuần](docs/ke-hoach-5-tuan-zero-trust.md)
- [Yêu cầu môi trường & phần mềm](REQUIREMENTS.md)
- [Khảo sát và yêu cầu](docs/khao-sat.md) *(kịch bản doanh nghiệp giả định)*
- [Bảng phân quyền và quy trình SOP](docs/phan-quyen.md)
- [Kiến trúc và luồng xác thực](docs/kien-truc.md)
- [Quy ước đóng góp, Git, commit và đặt tên](CONTRIBUTING.md)
- [Hướng dẫn cho AI agent và thành viên](AGENTS.md)

### Hợp đồng tích hợp & tài liệu từng module
- [Hợp đồng hạ tầng chung (TV1)](infra/infra-contract.md)
- [Hợp đồng OIDC giữa Keycloak và các dịch vụ (TV2)](identity/keycloak/clients-contract.md)
- [Quản trị định danh — Keycloak & OpenLDAP (TV2)](docs/quan-tri-dinh-danh.md)
- [Triển khai ứng dụng web nội bộ (TV3)](docs/trien-khai-web.md)
- [Quản trị truy cập từ xa — NetBird & máy đích (TV4)](docs/quan-tri-truy-cap-tu-xa.md)
- [Kiểm thử và so sánh VPN truyền thống (TV5)](docs/kiem-thu-va-so-sanh-vpn.md) · [Kịch bản kiểm thử 38 ca](tests/test-plan.md)

## Phân công

| Thành viên | Phụ trách | Thư mục chính |
|---|---|---|
| TV1 (trưởng nhóm) | Khảo sát, kiến trúc, phân quyền, DNS, `step-ca`, Compose gốc | `infra/`, `docs/` |
| TV2 | Keycloak, đồng bộ OpenLDAP, MFA (TOTP/WebAuthn), chính sách phiên | `identity/` |
| TV3 | Reverse proxy Nginx, `oauth2-proxy`, 3 ứng dụng mẫu & SSO | `proxy/`, `apps/` |
| TV4 | NetBird tự cài, ACL theo nhóm/máy/cổng, máy đích SSH/RDP | `remote-access/` |
| TV5 | Grafana Alloy/Loki, kiểm thử bảo mật, VPN đối chứng, tài liệu người dùng | `logging/`, `tests/` |

## Tiến độ

- [ ] Tuần 1: thiết kế, dựng nền tảng các module (`identity/`, `apps/`, `remote-access/`, `tests/` đã xong; chờ `infra/` DNS + `step-ca`)
- [ ] Tuần 2: cấp TLS nội bộ, Nginx + `oauth2-proxy`, đăng nhập Grafana qua Keycloak có MFA, bắt đầu thu log
- [ ] Tuần 3: đủ 3 ứng dụng SSO, SSH/RDP đúng quyền, dashboard log và quy trình thu hồi quyền
- [ ] Tuần 4: tích hợp toàn hệ thống trên VM sạch, chạy 38 ca kiểm thử, so sánh VPN
- [ ] Tuần 5: hoàn thiện tài liệu quản trị & người dùng, video demo, bàn giao

## Cài đặt & kiểm tra nhanh

Hiện tại mỗi module có thể khởi chạy độc lập bằng file `compose.<module>.yml` kết hợp `compose.dev.yml` (xem hướng dẫn chi tiết trong từng tài liệu module ở mục trên). File `compose.yml` tổng ở thư mục gốc sẽ được TV1 bổ sung khi hoàn thiện `infra/` ở Tuần 2.

Chạy kiểm tra tĩnh các module hiện có:

```bash
bash identity/tests/verify-compose.sh
bash identity/tests/verify-realm-template.sh
bash apps/tests/verify-apps.sh
bash remote-access/tests/verify-remote-access.sh
bash tests/verify-tests.sh
```

## Lưu ý bảo mật

Không commit mật khẩu, token, client secret, khóa riêng, chứng chỉ cục bộ, `wg*.conf` hay file `.env`. Chỉ dùng tài khoản và dữ liệu giả lập.
