# Tài liệu quản trị định danh (Identity)

Phụ trách: **NguyenMinhDuc** (TV2).

## 1. Thành phần & mạng

- `openldap` (`osixia/openldap:1.5.0`): Lưu người dùng và nhóm (`groupOfNames`), cổng nội bộ `389` trên mạng `identity`.
- `keycloak-db` (`postgres:16.6-alpine`): Cơ sở dữ liệu của Keycloak, cổng nội bộ `5432` trên mạng `data`.
- `keycloak` (`quay.io/keycloak/keycloak:26.0.7`): Cổng đăng nhập SSO/MFA (`https://auth.corp.internal`), cổng nội bộ `8080` trên mạng `edge`, `identity`, `data`.

Không container nào publish cổng ra host; mọi truy cập web đi qua Nginx của TV1/TV3.

## 2. Triển khai từ đầu

```bash
cp identity/.env.example identity/.env
# Điền mật khẩu và client secret thực tế vào identity/.env (không commit file này)

bash identity/scripts/render-realm.sh identity/.env

# Khi chạy cùng hạ tầng chung của TV1 (đã có mạng edge, identity, data):
docker compose -f identity/compose.identity.yml --env-file identity/.env up -d

# Khi chạy thử độc lập chưa có infra/ của TV1:
docker compose -f identity/compose.identity.yml -f identity/compose.dev.yml --env-file identity/.env up -d

# Đồng bộ người dùng & nhóm từ OpenLDAP sang Keycloak:
bash identity/scripts/sync-ldap.sh
```

## 3. Cấp mới, thay đổi và thu hồi quyền

- **Cấp mới / đổi nhóm:** Thêm hoặc sửa `member` trong OpenLDAP (`ou=groups,dc=corp,dc=internal`), sau đó chạy `bash identity/scripts/sync-ldap.sh` (hoặc đợi chu kỳ sync 5 phút).
- **Thu hồi quyền tức thời (khi nhân viên nghỉ việc/vi phạm):**
  ```bash
  bash identity/scripts/revoke-user.sh <username>
  ```
  Script sẽ vô hiệu hóa tài khoản trên Keycloak và gọi logout toàn bộ phiên đang hoạt động (kích hoạt Back-Channel Logout tới các ứng dụng).

## 4. Kiểm thử

- **Kiểm thử tự động:**
  ```bash
  bash identity/tests/verify-identity.sh
  ```
- **Kiểm thử thủ công MFA trên trình duyệt HTTPS** (sau khi TV1 cấu hình Nginx + DNS `auth.corp.internal` và máy khách đã tin cậy Root CA):
  1. Đăng nhập `dev01` → quét QR đăng ký TOTP.
  2. Đăng nhập `admin01` → bắt buộc đăng ký khóa bảo mật WebAuthn (Windows Hello / TouchID / Security Key).

## 5. Xử lý sự cố thường gặp

- **Lỗi WebAuthn / sai redirect `http://`:** Kiểm tra `KC_HOSTNAME=https://auth.corp.internal`, `KC_PROXY_HEADERS=xforwarded` và header `X-Forwarded-Proto: https` từ Nginx.
- **Đăng nhập thành công nhưng bị 403 ở TV3/TV4:** Kiểm tra nhóm trong OpenLDAP phải dùng `objectClass: groupOfNames` với thuộc tính `member`, và chạy lại `sync-ldap.sh`.
- **Realm không tự import khi khởi động:** Keycloak chỉ chạy `--import-realm` nếu realm `corp-internal` chưa tồn tại trong `keycloak-db`.
