# Bảng phân quyền và quy trình quản lý quyền

## 1. Người dùng, nhóm, vai trò

Tài khoản đều là giả lập. Nhóm nằm trong OpenLDAP (`ou=groups,dc=corp,dc=internal`), đồng bộ sang Keycloak và gán vai trò tương ứng.

| Người dùng mẫu | Nhóm LDAP (`groups`) | Vai trò Keycloak (`roles`) |
|---|---|---|
| `admin01` | `it-admins` | `it-admin` |
| `dev01` | `developers` | `developer` |
| `ops01` | `operations` | `operator` |
| `office01` | `office` | `office-staff` |
| `intern01` | `interns` | `intern` |

## 2. Vai trò và ứng dụng web / cổng quản trị

"-" nghĩa là bị từ chối (mặc định từ chối).

| Vai trò | Nextcloud | Gitea | Grafana (Dashboard) | Grafana Logs (Loki) | Keycloak Admin | NetBird Dashboard |
|---|---|---|---|---|---|---|
| `it-admin` | Quản trị | Quản trị | Admin | Quản trị / Xem | Toàn quyền | Quản trị |
| `developer` | Người dùng | Người dùng | Viewer | - | - | - |
| `operator` | Người dùng | - | Editor | Chỉ xem | - | - |
| `office-staff` | Người dùng | - | - | - | - | - |
| `intern` | Người dùng (được chia sẻ) | Người dùng (được chia sẻ) | - | - | - | - |

> Lưu ý: Cột **NetBird Dashboard** quy định quyền quản trị trên `https://netbird.corp.internal`. Quyền kết nối thiết bị NetBird client tới máy đích SSH/RDP được quy định riêng tại mục 3.

## 3. Vai trò và máy đích (SSH/RDP qua NetBird)

| Vai trò | `dev-server` (SSH TCP 22) | `prod-server` (SSH TCP 22) | `office-desktop` (RDP TCP 3389) |
|---|---|---|---|
| `it-admin` | Cho phép | Cho phép | Cho phép |
| `developer` | Cho phép | - | - |
| `operator` | - | Cho phép | - |
| `office-staff` | - | - | Cho phép |
| `intern` | - | - | - |

## 4. Chính sách bảo mật đề xuất

| Chính sách | Giá trị |
|---|---|
| MFA | Bắt buộc mọi người; `it-admin` dùng WebAuthn, các nhóm khác dùng TOTP |
| Phiên SSO không hoạt động / tối đa | 30 phút / 8 giờ |
| Access token | 5 phút |
| Khóa tài khoản | Sai 5 lần liên tiếp, khóa tạm thời 15 phút |

## 5. Cơ chế thực thi phân quyền theo từng tầng

| Tầng kiểm soát | Tài nguyên áp dụng | Cách thực thi |
|---|---|---|
| Nginx + `oauth2-proxy` (`auth_request`) | Gitea, Grafana | Chặn sớm theo claim `groups` trước khi chuyển tiếp vào ứng dụng; xóa/ghi đè mọi header danh tính từ client |
| OIDC trực tiếp + Keycloak | Nextcloud, Keycloak Admin, NetBird Dashboard | Nextcloud không qua `auth_request` (ngoại lệ để tương thích ứng dụng đồng bộ); phân quyền theo vai trò trong ứng dụng và/hoặc kiểm tra client role trên Keycloak |
| Ứng dụng nội bộ | Nextcloud, Gitea, Grafana (gồm Loki datasource) | Ánh xạ claim `roles`/`groups` sang quyền Admin/Editor/Viewer; hạn chế quyền xem nguồn dữ liệu Loki chỉ cho `it-admin` và `operator` |
| NetBird ACL + tường lửa `ufw` | `dev-server`, `prod-server`, `office-desktop` | Mặc định từ chối (`DisableDefaultPolicy: true`), chỉ tạo 6 luật một chiều đúng nhóm–máy–cổng TCP; `ufw` trên máy đích chỉ mở SSH/RDP qua giao diện `wt0` |

## 6. Quy trình quản lý vòng đời quyền (SOP)

### 6.1. Cấp mới quyền (Onboarding)
1. **OpenLDAP (TV2):** Tạo tài khoản trong `ou=users,dc=corp,dc=internal` và thêm DN người dùng vào đúng nhóm trong `ou=groups,dc=corp,dc=internal`.
2. **Keycloak (TV2):** Chạy `bash identity/scripts/sync-ldap.sh` (hoặc đợi chu kỳ đồng bộ 5 phút) để đồng bộ người dùng, nhóm và vai trò.
3. **Kích hoạt MFA:** Người dùng đăng nhập lần đầu qua `https://auth.corp.internal` và bắt buộc đăng ký TOTP (hoặc WebAuthn nếu thuộc `it-admins`).
4. **Truy cập từ xa (TV4, nếu vai trò có quyền SSH/RDP):** Người dùng cài Root CA, chạy `netbird up --management-url https://netbird.corp.internal`, xác thực qua Keycloak để tự nhận nhóm qua JWT Group Sync.

### 6.2. Thay đổi vị trí / nhóm quyền
1. **OpenLDAP (TV2):** Xóa người dùng khỏi nhóm cũ và thêm vào nhóm mới trong `ou=groups,dc=corp,dc=internal`.
2. **Keycloak (TV2):** Chạy `bash identity/scripts/sync-ldap.sh`; đăng xuất phiên hiện có của người dùng nếu giảm quyền để token mới phản ánh đúng nhóm.
3. **NetBird (TV4):** Buộc người dùng đăng nhập lại NetBird client (hoặc vô hiệu hóa/xóa peer cũ) để nhận claim `groups` mới và cập nhật tập máy đích được phép.

### 6.3. Thu hồi quyền khẩn cấp (Offboarding / Sự cố)
1. **Khóa định danh & ngắt phiên SSO (TV2):** Chạy `bash identity/scripts/revoke-user.sh <username>` để vô hiệu hóa tài khoản trên Keycloak và đăng xuất toàn bộ phiên SSO hiện tại.
2. **Gỡ khỏi OpenLDAP (TV2):** Xóa người dùng khỏi các nhóm trong `ou=groups` (hoặc xóa/khóa tài khoản LDAP) và chạy `sync-ldap.sh` để không bị đồng bộ lại.
3. **Ngắt truy cập SSH/RDP (TV4):** Vào NetBird Dashboard → **Peers**, chọn **Disable** hoặc **Delete** toàn bộ thiết bị của người dùng (hoặc gọi API `/api/peers/<id>`).
4. **Kiểm chứng & ghi nhận log (TV5):** Xác nhận người dùng bị từ chối ở ứng dụng web (tối đa sau thời hạn cookie refresh / Access Token 5 phút) và không mở được kết nối SSH/RDP mới; lưu sự kiện thu hồi trong Loki/Grafana.
