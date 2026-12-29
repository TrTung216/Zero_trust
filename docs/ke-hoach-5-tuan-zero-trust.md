# Kế hoạch 5 tuần: Hệ thống truy cập ứng dụng nội bộ từ xa theo mô hình Zero Trust

## 1. Pipeline tổng thể

```mermaid
flowchart LR
    A[Khảo sát, thiết kế] --> B[Hạ tầng, CA, định danh]
    B --> C[SSO web và SSH/RDP]
    C --> D[Chính sách, log, tích hợp]
    D --> E[Kiểm thử, bàn giao]
```

## 2. Phân công

| Thành viên | Phụ trách |
|---|---|
| TV1 | Trưởng nhóm; khảo sát, kiến trúc, bảng phân quyền, CA nội bộ |
| TV2 | Keycloak, đồng bộ LDAP/Samba AD, xác thực đa yếu tố |
| TV3 | Reverse proxy, SSO cho 3 ứng dụng |
| TV4 | SSH/RDP qua WireGuard/NetBird, chính sách theo nhóm |
| TV5 | Nhật ký truy cập, kiểm thử bảo mật, so sánh VPN, tài liệu người dùng |

## 3. Lịch thực hiện

| Tuần | TV1 | TV2 | TV3 | TV4 | TV5 |
|---|---|---|---|---|---|
| **1. Thiết kế, nền tảng** | Khảo sát, bảng phân quyền, kiến trúc, DNS, step-ca | Dựng Keycloak, LDAP, tạo user/nhóm mẫu | Dựng Nextcloud, Gitea, Grafana | Tạo máy đích SSH/RDP, thử NetBird | Viết kịch bản kiểm thử, dựng VPN truyền thống để so sánh |
| **2. Định danh, tích hợp đầu tiên** | Cấp TLS, chia mạng Docker, quản lý repo | Đồng bộ LDAP, bật TOTP và WebAuthn | Nginx + oauth2-proxy, SSO cho Grafana | Cài NetBird, nối OIDC với Keycloak | Thu log Keycloak, Nginx |
| **3. Hoàn thiện chức năng** | Ghép hệ thống, quy trình cấp/đổi/thu hồi quyền | Chính sách phiên, khóa tài khoản | SSO cho Gitea, Nextcloud; phân quyền theo nhóm | Chính sách theo nhóm, máy đích, cổng | Dashboard log, thu log NetBird |
| **4. Tích hợp, kiểm thử** | Triển khai lại từ máy ảo sạch | Sửa lỗi thu hồi phiên, MFA | Sửa lỗi SSO, đăng xuất | Sửa lỗi ACL, thu hồi thiết bị | Chạy toàn bộ kiểm thử, đo hiệu năng, so sánh VPN |
| **5. Bàn giao** | Ghép báo cáo, sơ đồ, quay demo | Tài liệu quản trị định danh | Tài liệu triển khai web | Tài liệu quản trị truy cập từ xa | Báo cáo kiểm thử, hướng dẫn người dùng |

## 4. Mốc nghiệm thu cuối tuần

- [ ] **Tuần 1:** Chốt kiến trúc và bảng phân quyền; HTTPS chạy bằng CA nội bộ.
- [ ] **Tuần 2:** Đăng nhập Grafana qua Keycloak có MFA.
- [ ] **Tuần 3:** Đủ 3 ứng dụng SSO; SSH/RDP đúng quyền. Ngừng thêm tính năng.
- [ ] **Tuần 4:** Các bài kiểm thử đạt, hoặc lỗi còn lại được ghi rõ.
- [ ] **Tuần 5:** Người khác cài lại được theo tài liệu; có video demo.

## 5. Công nghệ cần dùng

| Nhóm | Công nghệ đề xuất |
|---|---|
| Hệ điều hành, triển khai | Ubuntu Server, Docker Compose, VirtualBox hoặc Proxmox, Git |
| Định danh | Keycloak, PostgreSQL, OpenLDAP (hoặc Samba AD) |
| Xác thực | OIDC, TOTP, WebAuthn |
| Cổng web | Nginx, oauth2-proxy |
| Chứng chỉ, tên miền | step-ca, DNS nội bộ (dnsmasq hoặc CoreDNS) |
| Truy cập từ xa | NetBird tự cài (chạy trên WireGuard), OpenSSH, xrdp |
| Ứng dụng mẫu | Nextcloud, Gitea, Grafana |
| Log, giám sát | Grafana Alloy, Loki, Grafana |
| Kiểm thử | Nmap, Hydra, curl, k6, Wireshark |
| So sánh VPN | OpenVPN hoặc WireGuard cấu hình mở cả dải mạng |
| Tài liệu, demo | draw.io, Markdown, OBS Studio |

## 6. Rủi ro cần xử lý sớm

- **HTTPS và tên miền:** WebAuthn cần HTTPS, máy người dùng phải tin cậy CA gốc. Làm ngay tuần 1.
- **Thu hồi quyền:** khóa user trên Keycloak chưa chắc ngắt ngay phiên ở ứng dụng hay NetBird. Đặt thời hạn token ngắn và thử từ tuần 3.
- **Đi vòng qua proxy:** không publish cổng của ứng dụng ra ngoài Docker.
- **Nextcloud:** ứng dụng đồng bộ trên máy tính và điện thoại có thể lỗi khi đặt sau oauth2-proxy. Nên dùng OIDC của chính Nextcloud và giới hạn demo ở bản web nếu cần.
- **Phụ thuộc giữa các thành viên:** khi Keycloak chưa xong, TV3 và TV4 dùng tài khoản thử tạm để không phải chờ.

## 7. Sản phẩm bàn giao

| Sản phẩm | Tài liệu / thư mục đích | Phụ trách chính |
|---|---|---|
| Hệ thống chạy bằng Docker Compose trên máy ảo | `compose.yml`, `infra/`, `identity/`, `proxy/`, `apps/`, `remote-access/`, `logging/` | TV1 (cả nhóm đóng góp) |
| Sơ đồ kiến trúc và luồng xác thực | `docs/kien-truc.md`, `infra/infra-contract.md` | TV1 |
| Bảng phân quyền người dùng, vai trò, ứng dụng và SOP | `docs/phan-quyen.md` | TV1 |
| Tập tin cấu hình triển khai | `identity/`, `proxy/`, `apps/`, `remote-access/` | TV2, TV3, TV4 |
| Ít nhất 3 ứng dụng tích hợp SSO | `proxy/`, `apps/` | TV3 |
| Báo cáo kiểm thử và so sánh VPN | `docs/kiem-thu-va-so-sanh-vpn.md`, `tests/test-plan.md`, `tests/results/` | TV5 |
| Hướng dẫn người dùng cuối | `docs/huong-dan-nguoi-dung.md` *(Tuần 5)* | TV5 |
| Tài liệu quản trị và vận hành | `docs/quan-tri-ha-tang.md` *(TV1)*, `docs/quan-tri-dinh-danh.md` *(TV2)*, `docs/trien-khai-web.md` *(TV3)*, `docs/quan-tri-truy-cap-tu-xa.md` *(TV4)*, `docs/quan-tri-nhat-ky.md` *(TV5)* | TV1–TV5 |
| Video demo | Liên kết / kịch bản demo trong báo cáo cuối kỳ | TV1 |

*Kế hoạch giả định nhóm đã biết cơ bản về Linux và Docker.*
