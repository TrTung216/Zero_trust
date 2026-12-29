# Kịch bản kiểm thử bảo mật và hiệu năng (Test Plan)

Phụ trách: **PhanVuThanhThu** (TV5).

> **Trạng thái hiện tại:** Tuần 1 — hoàn thiện kịch bản kiểm thử và môi trường đối chứng VPN truyền thống. Các bài kiểm thử sẽ được thực thi ở Tuần 2–4 khi các thành phần từ TV1–TV4 sẵn sàng.

## 1. Mục tiêu và phạm vi

Tài liệu này mô tả toàn bộ kịch bản kiểm thử cho hệ thống truy cập ứng dụng nội bộ từ xa theo mô hình Zero Trust (`*.corp.internal`), bám sát:

- [Bảng phân quyền](../docs/phan-quyen.md)
- [Kiến trúc hệ thống](../docs/kien-truc.md)
- [Đề tài & yêu cầu kiểm thử](../docs/de-tai-truy-cap-ung-dung-noi-bo-zero-trust.md) (mục 2.7)
- [Hợp đồng hạ tầng chung](../infra/infra-contract.md)
- [Hợp đồng OIDC](../identity/keycloak/clients-contract.md)

**Nguyên tắc an toàn khi kiểm thử:**

- Chỉ chạy kiểm thử trong môi trường lab giả lập, tuyệt đối không dùng tài khoản hoặc dữ liệu thật.
- Không tắt kiểm tra chứng chỉ TLS (`curl -k`, `insecure_skip_verify`, `ssl_insecure_skip_verify`) khi kiểm thử hệ thống Zero Trust.
- Che mật khẩu, token, cookie, session ID trước khi lưu log hoặc chụp ảnh màn hình vào `tests/results/`.

## 2. Môi trường và tài khoản mẫu

### 2.1. Tài khoản giả lập

| Tài khoản | Nhóm LDAP | Vai trò Keycloak | MFA yêu cầu |
|---|---|---|---|
| `admin01` | `it-admins` | `it-admin` | Bắt buộc WebAuthn |
| `dev01` | `developers` | `developer` | Bắt buộc TOTP |
| `ops01` | `operations` | `operator` | Bắt buộc TOTP |
| `office01` | `office` | `office-staff` | Bắt buộc TOTP |
| `intern01` | `interns` | `intern` | Bắt buộc TOTP |

### 2.2. Tài nguyên mục tiêu

| Tài nguyên | Địa chỉ / Cổng | Cách truy cập |
|---|---|---|
| Keycloak (SSO) | `https://auth.corp.internal` | Nginx → `keycloak:8080` |
| Nextcloud | `https://nextcloud.corp.internal` | Nginx → `nextcloud:80` (OIDC trực tiếp) |
| Gitea | `https://gitea.corp.internal` | Nginx → `oauth2-proxy` + `gitea:3000` |
| Grafana | `https://grafana.corp.internal` | Nginx → `oauth2-proxy` + `grafana:3000` |
| `dev-server` | SSH `22` | NetBird (WireGuard `wt0`, IP lab tham khảo TV4: `192.168.56.21`) |
| `prod-server` | SSH `22` | NetBird (WireGuard `wt0`, IP lab tham khảo TV4: `192.168.56.22`) |
| `office-desktop` | RDP `3389` | NetBird (WireGuard `wt0`, IP lab tham khảo TV4: `192.168.56.23`) |

### 2.3. Công cụ sử dụng

`curl`, `openssl`, `nmap`, `hydra`, `k6`, `tcpdump` / Wireshark, trình duyệt hỗ trợ WebAuthn, ứng dụng TOTP, `netbird` client.

---

## 3. Danh mục kịch bản kiểm thử

### Nhóm A — Xác thực và MFA

| Mã | Mục tiêu | Tiền điều kiện | Tài khoản | Bước thực hiện | Kết quả mong đợi | Công cụ | Trạng thái |
|---|---|---|---|---|---|---|---|
| `TC-A01` | Chặn truy cập chưa đăng nhập | Chưa có phiên SSO | Ẩn danh | Mở lần lượt `grafana`, `gitea`, `nextcloud` qua HTTPS | Tự chuyển hướng về `https://auth.corp.internal` để đăng nhập; không trả nội dung ứng dụng | Trình duyệt / `curl` | Chưa chạy |
| `TC-A02` | Bắt buộc MFA TOTP cho người dùng thường | Realm đã bật MFA | `dev01` | Đăng nhập với mật khẩu đúng, chưa nhập hoặc nhập sai mã TOTP | Bị yêu cầu thiết lập/nhập TOTP; mã sai bị từ chối | Trình duyệt | Chưa chạy |
| `TC-A03` | Bắt buộc WebAuthn cho `it-admin` | Đã cấu hình WebAuthn | `admin01` | Đăng nhập `admin01` bằng mật khẩu đúng | Bắt buộc xác thực WebAuthn; không thể bỏ qua để vào Keycloak Admin hoặc ứng dụng | Trình duyệt | Chưa chạy |
| `TC-A04` | Đồng bộ người dùng/nhóm từ OpenLDAP | `sync-ldap.sh` chạy được | `dev01` | Kiểm tra nhóm/vai trò trong token sau khi đăng nhập | Token chứa `groups: ["developers"]`, `roles: ["developer"]` | Trình duyệt / `jq` | Chưa chạy |
| `TC-A05` | Chuyển hướng HTTP sang HTTPS | Nginx lắng nghe 80/443 | Ẩn danh | Gọi `http://auth.corp.internal` và các ứng dụng | Chuyển hướng 301/308 sang `https://` hoặc từ chối kết nối HTTP thuần | `curl -I` | Chưa chạy |

### Nhóm B — Ma trận phân quyền Web & chống đi vòng proxy

Khớp với bảng phân quyền mục 2 trong [docs/phan-quyen.md](../docs/phan-quyen.md).

| Mã | Mục tiêu | Tài khoản | Bước thực hiện | Kết quả mong đợi | Trạng thái |
|---|---|---|---|---|---|
| `TC-B01` | `it-admin` đủ quyền quản trị | `admin01` | Truy cập Nextcloud, Gitea, Grafana, Keycloak Admin | Cho phép cả 4; quyền Quản trị/Admin/Toàn quyền | Chưa chạy |
| `TC-B02` | `developer` đúng quyền | `dev01` | Truy cập Nextcloud, Gitea, Grafana | Cho phép cả 3; Grafana ở mức Viewer | Chưa chạy |
| `TC-B03` | `developer` bị chặn Keycloak Admin | `dev01` | Truy cập `https://auth.corp.internal/admin/` | Bị từ chối (`403` / không có quyền) | Chưa chạy |
| `TC-B04` | `operator` đúng & trái quyền | `ops01` | Truy cập Nextcloud, Grafana, Gitea, Keycloak Admin | Cho phép Nextcloud (User), Grafana (Editor); từ chối Gitea (`403`) và Keycloak Admin | Chưa chạy |
| `TC-B05` | `office-staff` đúng & trái quyền | `office01` | Truy cập Nextcloud, Gitea, Grafana, Keycloak Admin | Chỉ cho phép Nextcloud; từ chối Gitea, Grafana, Keycloak Admin | Chưa chạy |
| `TC-B06` | `intern` đúng & trái quyền | `intern01` | Truy cập Nextcloud, Gitea, Grafana, Keycloak Admin | Chỉ cho phép Nextcloud & Gitea (phạm vi được chia sẻ); từ chối Grafana, Keycloak Admin | Chưa chạy |
| `TC-B07` | Không đi vòng qua cổng host | Không cần | Quét cổng trên `zt-server` bằng `nmap -sT` | Không lộ cổng `8080`, `3000`, `5432`, `389`, `33073`, `10000`, `33080`, `3100` ra host; chỉ mở `443/tcp` (Nginx cho cả web & NetBird), `53` (DNS lab) và `80/tcp` chỉ redirect nếu bật (khớp `infra/infra-contract.md`) | Chưa chạy |
| `TC-B08` | Chống giả mạo header danh tính | `office01` / Ẩn danh | Gửi request kèm header giả `X-Auth-Request-User: admin01`, `X-Auth-Request-Groups: it-admins` | Nginx xóa/ghi đè header từ client; vẫn bị `401`/`403` | Chưa chạy |
| `TC-B09` | Giới hạn quản trị NetBird Dashboard | `admin01`, `dev01`, `office01` | Đăng nhập `https://netbird.corp.internal` bằng từng tài khoản | Chỉ `admin01` (`it-admins`) có quyền quản trị Dashboard; các vai trò khác không có quyền quản trị / bị từ chối | Chưa chạy |
| `TC-B10` | Phân quyền xem nhật ký tập trung (Loki) | `admin01`, `ops01`, `dev01` | Truy cập dashboard / datasource Loki trên Grafana | `admin01` (Quản trị/Xem) và `ops01` (Chỉ xem) xem được log; `dev01` bị chặn truy cập audit log | Chưa chạy |

### Nhóm C — Ma trận phân quyền SSH/RDP qua NetBird

Khớp với bảng phân quyền mục 3 trong [docs/phan-quyen.md](../docs/phan-quyen.md).

| Mã | Mục tiêu | Tài khoản | Máy đích | Kết quả mong đợi | Công cụ | Trạng thái |
|---|---|---|---|---|---|---|
| `TC-C01` | `it-admin` vào được cả 3 máy đích | `admin01` | `dev-server:22`, `prod-server:22`, `office-desktop:3389` | Cho phép cả 3 kết nối | `ssh`, RDP client | Chưa chạy |
| `TC-C02` | `developer` chỉ SSH vào `dev-server` | `dev01` | `dev-server:22`, `prod-server:22`, `office-desktop:3389` | Cho phép `dev-server:22`; từ chối `prod-server:22` và `office-desktop:3389` | `ssh`, `nc`/`nmap` | Chưa chạy |
| `TC-C03` | `operator` chỉ SSH vào `prod-server` | `ops01` | `dev-server:22`, `prod-server:22`, `office-desktop:3389` | Cho phép `prod-server:22`; từ chối `dev-server:22` và `office-desktop:3389` | `ssh`, `nc`/`nmap` | Chưa chạy |
| `TC-C04` | `office-staff` chỉ RDP vào `office-desktop` | `office01` | `dev-server:22`, `prod-server:22`, `office-desktop:3389` | Cho phép `office-desktop:3389`; từ chối `dev-server:22` và `prod-server:22` | RDP client, `nc`/`nmap` | Chưa chạy |
| `TC-C05` | `intern` không vào được máy đích nào | `intern01` | Cả 3 máy đích | Từ chối toàn bộ | `ssh`, `nc`/`nmap` | Chưa chạy |
| `TC-C06` | Không truy cập trực tiếp bỏ qua NetBird | Máy ngoài NetBird | Cả 3 máy đích | Tường lửa (`ufw`) chặn kết nối SSH/RDP không đi qua giao diện NetBird | `nmap` | Chưa chạy |

### Nhóm D — Quản lý phiên, replay và thu hồi quyền

| Mã | Mục tiêu | Tài khoản | Bước thực hiện | Kết quả mong đợi | Trạng thái |
|---|---|---|---|---|---|
| `TC-D01` | Hết hạn access token | `dev01` | Lưu access token, chờ quá 5 phút rồi gọi API/ứng dụng | Token hết hạn bị từ chối (`401`) | Chưa chạy |
| `TC-D02` | Hết hạn phiên SSO không hoạt động | `dev01` | Đăng nhập, không thao tác quá 30 phút rồi tải lại trang | Bị yêu cầu đăng nhập + MFA lại | Chưa chạy |
| `TC-D03` | Sử dụng lại cookie/phiên cũ sau đăng xuất | `dev01` | Sao chép cookie phiên, bấm Đăng xuất, gửi lại request với cookie cũ | Bị từ chối (`401` hoặc chuyển hướng về Keycloak) | Chưa chạy |
| `TC-D04` | Thu hồi quyền khi đang đăng nhập (Web) | `dev01` | Đăng nhập Gitea & Grafana → chạy `bash identity/scripts/revoke-user.sh dev01` → tải lại trang | Tài khoản bị vô hiệu hóa; phiên SSO/ứng dụng bị đăng xuất ngay hoặc hết hiệu lực tối đa sau chu kỳ `--cookie-refresh` của `oauth2-proxy` / Access Token 5 phút *(ghi nhận rõ độ trễ thực tế vì Grafana/Gitea/`oauth2-proxy` không nhận chuẩn OIDC Back-Channel Logout POST)* | Chưa chạy |
| `TC-D05` | Thu hồi quyền khi đang đăng nhập (NetBird) | `dev01` | Đang mở kết nối SSH tới `dev-server` → thu hồi quyền/thiết bị trên Keycloak & NetBird → mở kết nối mới | Không thể mở kết nối mới; thiết bị bị ngắt quyền truy cập theo chính sách *(lưu ý: nếu NetBird dùng `IdpManagerConfig = "none"` / JWT Group Sync thì ghi nhận độ trễ hoặc nhu cầu thu hồi thủ công trên NetBird)* | Chưa chạy |

### Nhóm E — Chống dò mật khẩu (Brute-force)

| Mã | Mục tiêu | Tài khoản | Bước thực hiện | Kết quả mong đợi | Công cụ | Trạng thái |
|---|---|---|---|---|---|---|
| `TC-E01` | Khóa tạm thời sau 5 lần nhập sai | `intern01` | Nhập sai mật khẩu 5 lần liên tiếp | Tài khoản bị khóa trong 15 phút; lần thứ 6 nhập mật khẩu ĐÚNG vẫn bị từ chối | `hydra` / script / trình duyệt | Chưa chạy |
| `TC-E02` | Ghi log các lần đăng nhập thất bại | `intern01` | Sau `TC-E01`, kiểm tra log Keycloak / Loki | Log ghi nhận đủ các sự kiện `LOGIN_ERROR`, tên tài khoản, IP nguồn; không ghi mật khẩu | Grafana Loki | Chưa chạy |
| `TC-E03` | Tự mở khóa sau 15 phút | `intern01` | Chờ hết 15 phút sau `TC-E01`, đăng nhập lại với mật khẩu đúng | Đăng nhập thành công (kèm MFA) | Trình duyệt | Chưa chạy |

### Nhóm F — Chứng chỉ TLS và an toàn nhật ký

| Mã | Mục tiêu | Bước thực hiện | Kết quả mong đợi | Công cụ | Trạng thái |
|---|---|---|---|---|---|
| `TC-F01` | Kiểm tra chuỗi tin cậy chứng chỉ từ `step-ca` | Chạy `openssl s_client -connect auth.corp.internal:443 -servername auth.corp.internal` trên client đã cài Root CA | `Verify return code: 0 (ok)` | `openssl` | Chưa chạy |
| `TC-F02` | Client không tin cậy CA bị cảnh báo | Gọi `curl https://auth.corp.internal` từ máy chưa cài Root CA (không dùng `-k`) | `curl` từ chối vì chứng chỉ không được tin cậy | `curl` | Chưa chạy |
| `TC-F03` | Log không làm lộ thông tin nhạy cảm | Quét log của Keycloak, Nginx, `oauth2-proxy`, Loki tìm từ khóa `password`, `Authorization: Bearer`, `Set-Cookie`, `client_secret` | Không chứa giá trị mật khẩu, token, cookie phiên hoặc client secret dạng rõ | `grep` / Loki | Chưa chạy |

### Nhóm G — So sánh phạm vi mạng: Zero Trust vs VPN truyền thống

Sử dụng môi trường đối chứng trong [tests/vpn-baseline/](vpn-baseline/README.md).

| Mã | Mục tiêu | Bước thực hiện | Kết quả mong đợi | Công cụ | Trạng thái |
|---|---|---|---|---|---|
| `TC-G01` | Phạm vi mạng nhìn thấy qua VPN truyền thống | Kết nối client vào `tests/vpn-baseline/`, chạy `nmap -sn 10.99.0.0/24` và `nmap -p 22,80,443,3389 10.99.0.0/24` | Client VPN quét thấy toàn bộ dải `10.99.0.0/24` và truy cập thẳng `vpn-target-web:80` không cần MFA hay phân quyền | `nmap`, `curl` | Chưa chạy |
| `TC-G02` | Phạm vi mạng nhìn thấy qua Zero Trust (NetBird) | Đăng nhập `office01` trên NetBird, chạy `nmap` tới các IP máy đích khác (`dev-server`, `prod-server`) và `office-desktop` | Chỉ kết nối được `office-desktop:3389`; không thấy/không kết nối được `dev-server:22`, `prod-server:22` | `nmap`, `nc` | Chưa chạy |
| `TC-G03` | Chụp gói tin đối chứng | Dùng `tcpdump` / Wireshark kiểm tra lưu lượng HTTP/ứng dụng bên trong đường hầm và từ ngoài mạng | Lưu lượng web bên ngoài được mã hóa TLS; lưu lượng VPN/NetBird được mã hóa WireGuard | `tcpdump`, Wireshark | Chưa chạy |

### Nhóm H — Đo thời gian đăng nhập và độ trễ ứng dụng

| Mã | Mục tiêu | Chỉ số cần đo | Bước thực hiện | Công cụ | Trạng thái |
|---|---|---|---|---|---|
| `TC-H01` | Thời gian đăng nhập lần đầu (mật khẩu + MFA) | Thời gian từ khi nhập URL tới khi vào trang ứng dụng (giây, lặp 5 lần lấy trung bình) | Đo với `dev01` (TOTP) và `admin01` (WebAuthn) | DevTools / bấm giờ | Chưa chạy |
| `TC-H02` | Thời gian mở ứng dụng thứ hai (SSO sẵn có) | Thời gian chuyển tiếp qua Keycloak không cần nhập lại mật khẩu | Sau `TC-H01`, mở Gitea và Grafana | DevTools | Chưa chạy |
| `TC-H03` | Độ trễ HTTP qua Zero Trust vs VPN truyền thống | `p50`, `p95`, `p99` (ms) cho 100 request / tải nhẹ | Chạy `curl -w` và `k6` với cả hai mô hình, xuất kết quả vào `tests/results/` | `curl`, `k6` | Chưa chạy |

---

## 4. Mẫu bảng tổng hợp kết quả (dành cho Tuần 4)

| Nhóm | Tổng số ca | Đạt | Không đạt | Bị chặn / Chưa chạy | Ghi chú |
|---|---:|---:|---:|---:|---|
| A — Xác thực & MFA | 5 | 0 | 0 | 5 | Chờ Tuần 2 |
| B — Phân quyền Web & proxy | 10 | 0 | 0 | 10 | Chờ Tuần 2–3 |
| C — Phân quyền SSH/RDP | 6 | 0 | 0 | 6 | Chờ Tuần 3 |
| D — Phiên, replay & thu hồi | 5 | 0 | 0 | 5 | Chờ Tuần 3–4 |
| E — Chống dò mật khẩu | 3 | 0 | 0 | 3 | Chờ Tuần 3–4 |
| F — TLS & nhật ký | 3 | 0 | 0 | 3 | Chờ Tuần 2–4 |
| G — So sánh VPN | 3 | 0 | 0 | 3 | Môi trường đối chứng đã dựng ở Tuần 1 |
| H — Hiệu năng | 3 | 0 | 0 | 3 | Chờ Tuần 4 |
| **Tổng cộng** | **38** | **0** | **0** | **38** | |
