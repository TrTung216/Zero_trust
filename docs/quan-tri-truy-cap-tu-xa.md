# Tài liệu quản trị truy cập từ xa (Remote Access — NetBird)

Phụ trách: **TV4**.

Tài liệu này mô tả cách triển khai NetBird tự host (`management`, `signal`, `relay`, `dashboard`), kết nối OIDC với Keycloak (`identity/keycloak/clients-contract.md`), cấu hình 3 máy đích SSH/RDP (`dev-server`, `prod-server`, `office-desktop`) và áp dụng chính sách truy cập theo nhóm khớp với `docs/phan-quyen.md`.

## 1. Thành phần & sơ đồ máy ảo

### 1.1. Dịch vụ Docker trên `zt-server` (`192.168.56.10`)

| Service | Image (cố định phiên bản) | Cổng nội bộ | Vai trò |
|---|---|---:|---|
| `netbird-dashboard` | `netbirdio/dashboard:v2.26.1` | `80` | Giao diện quản trị NetBird (`https://netbird.corp.internal`) |
| `netbird-signal` | `netbirdio/signal:0.61.2` | `10000` | Điều phối thiết lập kết nối P2P (gRPC / WebSocket) |
| `netbird-relay` | `netbirdio/relay:0.61.2` | `33080` | Chuyển tiếp mã hóa qua WebSocket (`rels://netbird.corp.internal:443`) |
| `netbird-management` | `netbirdio/management:0.61.2` | `33073` | Control plane, xác thực OIDC, phân phối ACL & WireGuard peers |

Không container nào publish cổng ra host; toàn bộ truy cập từ ngoài đi qua Nginx `:443` của TV1/TV3 trên mạng Docker `edge`. Tham khảo cấu hình mẫu tại `remote-access/netbird/nginx-netbird.conf.example`.

### 1.2. Máy đích & máy khách

| Máy ảo | Hệ điều hành | IP lab (tham khảo) | Dịch vụ mở qua `wt0` | Nhóm được phép |
|---|---|---|---:|---|
| `dev-server` | Ubuntu Server 24.04 LTS | `192.168.56.21` | SSH TCP `22` | `it-admins`, `developers` |
| `prod-server` | Ubuntu Server 24.04 LTS | `192.168.56.22` | SSH TCP `22` | `it-admins`, `operations` |
| `office-desktop` | Ubuntu Desktop 24.04 LTS | `192.168.56.23` | RDP TCP `3389` (`xrdp`) | `it-admins`, `office` |
| `client-01` | Windows / Ubuntu Desktop | `192.168.56.50` | — | Máy khách cài NetBird + Root CA |

## 2. Hợp đồng OIDC với TV2 (Keycloak)

Các thông số trong `remote-access/.env.example` và `remote-access/netbird/management-template.json` bám sát `identity/keycloak/clients-contract.md`:

- **Issuer URL:** `https://auth.corp.internal/realms/corp-internal`
- **Client ID / Audience:** `netbird` (`publicClient: true`, PKCE `S256`)
- **Redirect URI:** `https://netbird.corp.internal/auth`, `https://netbird.corp.internal/silent-auth`, `http://localhost:53000`
- **Scopes:** `openid profile email groups roles`
- **Token source:** `idToken` (`UseIDToken: true`) để đọc claim `groups`

> **Lưu ý quan trọng về đồng bộ nhóm (`groups` vs `roles`):**
> Trong `identity/keycloak/realm-template.json`, mapper `groups` xuất **tên nhóm LDAP** (`full.path: false`), nên giá trị trong JWT claim `groups` là:
> `it-admins`, `developers`, `operations`, `office`, `interns` (không phải tên vai trò `it-admin`, `developer`, `operator`, `office-staff`, `intern`).
> Toàn bộ policy trong `remote-access/policies/acl-policies.json` sử dụng đúng 5 tên nhóm này.

> **Lưu ý phối hợp với TV2 về `IdpManagerConfig`:**
> Hiện client `netbird` đang để `publicClient: true` (phù hợp đăng nhập PKCE từ Dashboard và CLI). Vì chưa có client confidential bật Service Account cho Keycloak Admin API, `management-template.json` đặt `IdpManagerConfig.ManagerType = "none"` và dùng **JWT Group Sync** để đồng bộ nhóm khi người dùng đăng nhập. Nếu tuần 3–4 cần đồng bộ xóa/vô hiệu hóa user chủ động từ Keycloak sang NetBird Management, nhóm thống nhất tạo thêm client confidential riêng (không commit secret).

## 3. Triển khai từ đầu trên `zt-server`

### Bước 1: Chuẩn bị `.env` và sinh `management.json`

```bash
cp remote-access/.env.example remote-access/.env

# Sinh khóa ngẫu nhiên thực tế (điền vào remote-access/.env, KHÔNG commit file .env)
openssl rand -base64 32   # -> NETBIRD_DATASTORE_ENC_KEY
openssl rand -base64 32   # -> NETBIRD_RELAY_AUTH_SECRET

# Render remote-access/data/management.json (thư mục data/ đã được .gitignore)
bash remote-access/scripts/render-management.sh remote-access/.env
```

### Bước 2: Đảm bảo DNS, Root CA và Nginx (phối hợp TV1 & TV3)

1. DNS nội bộ (`infra/`) phân giải `auth.corp.internal` và `netbird.corp.internal` về IP của `zt-server`.
2. Chứng chỉ TLS do `step-ca` cấp có SAN bao gồm `netbird.corp.internal`.
3. Đường dẫn `CORP_ROOT_CA_PATH` trong `.env` trỏ đúng tới `root_ca.crt` để `netbird-management` tin cậy Keycloak qua biến `SSL_CERT_FILE` (không tắt kiểm tra TLS).
4. Ghép `remote-access/netbird/nginx-netbird.conf.example` vào cấu hình Nginx (`proxy/`) và reload Nginx.

### Bước 3: Khởi động stack NetBird

```bash
# Khi chạy cùng hạ tầng chung của TV1 (đã có mạng edge):
docker compose -f remote-access/compose.remote-access.yml --env-file remote-access/.env up -d

# Khi kiểm tra độc lập chưa có infra/ của TV1:
docker compose -f remote-access/compose.remote-access.yml -f remote-access/compose.dev.yml --env-file remote-access/.env up -d

docker compose -f remote-access/compose.remote-access.yml ps
```

### Bước 4: Bật JWT Group Sync và áp dụng ACL tối thiểu

1. Mở `https://netbird.corp.internal`, đăng nhập bằng `admin01` (qua Keycloak + WebAuthn).
2. Vào **Settings → Groups**:
   - Bật **JWT group sync**.
   - Đặt **JWT claim** = `groups`.
   - Khuyến nghị bật **JWT allow groups** với danh sách `it-admins, developers, operations, office`.
3. Tạo **Personal Access Token** trong Dashboard (không commit token), điền vào `NETBIRD_ADMIN_API_TOKEN` trong `remote-access/.env`.
4. Kiểm tra trước kế hoạch ACL rồi áp dụng:

```bash
bash remote-access/scripts/apply-acl.sh --dry-run
bash remote-access/scripts/apply-acl.sh remote-access/.env
```

Script sẽ đảm bảo:
- Vô hiệu hóa rule mặc định `Default` (`All -> All`) nếu tồn tại (bên cạnh `"DisableDefaultPolicy": true` trong `management.json`).
- Chỉ tạo đúng 6 rule một chiều (`bidirectional: false`), đúng giao thức TCP và đúng cổng (`22`, `3389`).
- Nhóm `interns` không có bất kỳ rule nào.

## 4. Cài đặt và đăng ký 3 máy đích

1. Trong NetBird Dashboard → **Setup Keys**, tạo 3 Setup Key **reusable = false** (hoặc giới hạn số máy = 1, có thời hạn ngắn) gắn đúng nhóm đích:
   - `target-dev-server` cho `dev-server`
   - `target-prod-server` cho `prod-server`
   - `target-office-desktop` cho `office-desktop`
2. Chạy script tương ứng trên từng máy ảo (truyền `CORP_ROOT_CA_FILE` để tin cậy `step-ca`):

```bash
# Trên dev-server
sudo CORP_ROOT_CA_FILE=/path/to/root_ca.crt bash remote-access/targets/setup-dev-server.sh

# Trên prod-server
sudo CORP_ROOT_CA_FILE=/path/to/root_ca.crt bash remote-access/targets/setup-prod-server.sh

# Trên office-desktop
sudo CORP_ROOT_CA_FILE=/path/to/root_ca.crt bash remote-access/targets/setup-office-desktop.sh
```

3. Đăng ký từng máy vào NetBird rồi bật tường lửa `ufw` (chỉ mở SSH/RDP trên interface `wt0`):

```bash
sudo netbird up --management-url https://netbird.corp.internal --setup-key <SETUP_KEY> --hostname <ten-may>
sudo netbird status
sudo ufw enable
sudo ufw status verbose
```

## 5. Ma trận kiểm thử quyền (cho TV4 & TV5)

Thực hiện trên `client-01` (đã tin cậy Root CA và cài NetBird client):

```bash
netbird up --management-url https://netbird.corp.internal
```

| Tài khoản | Nhóm JWT `groups` | `dev-server:22` | `prod-server:22` | `office-desktop:3389` |
|---|---|---|---|---|
| `admin01` | `it-admins` | Đạt (cho phép) | Đạt (cho phép) | Đạt (cho phép) |
| `dev01` | `developers` | Đạt (cho phép) | Chặn | Chặn |
| `ops01` | `operations` | Chặn | Đạt (cho phép) | Chặn |
| `office01` | `office` | Chặn | Chặn | Đạt (cho phép) |
| `intern01` | `interns` | Chặn | Chặn | Chặn |

Kiểm tra nhanh từ `client-01` không qua NetBird (`netbird down`): kết nối trực tiếp tới IP LAN `192.168.56.21:22`, `.22:22`, `.23:3389` phải bị `ufw` chặn toàn bộ.

## 6. Thu hồi quyền và thiết bị

Khi nhân viên đổi vị trí hoặc nghỉ việc:
1. Chạy `bash identity/scripts/revoke-user.sh <username>` (TV2) để khóa tài khoản và đăng xuất phiên trên Keycloak.
2. Trong NetBird Dashboard → **Peers**, xóa hoặc **Disable** thiết bị của người dùng đó (hoặc dùng API `/api/peers/<id>`).
3. Nếu chỉ đổi nhóm (ví dụ từ `developers` sang `office`), sửa nhóm trong OpenLDAP, chạy `sync-ldap.sh`, rồi buộc người dùng đăng nhập lại NetBird để nhận claim `groups` mới.

## 7. Kiểm thử tự động (tĩnh & hợp đồng)

```bash
bash remote-access/tests/verify-remote-access.sh
```

Bộ script kiểm tra:
- `verify-compose.sh`: không `:latest`, không publish `ports:`, không `privileged`, không tắt TLS, có `SSL_CERT_FILE`, chạy `docker compose config --quiet` (nếu máy có Docker).
- `verify-management-template.sh`: không chứa secret cứng, `DisableDefaultPolicy: true`, khớp `clients-contract.md`, render sạch từ `.env.example`.
- `verify-acl.sh`: khớp tuyệt đối ma trận `docs/phan-quyen.md`, không có `All`, không có CIDR, không có rule cho `interns`, không trộn `ports` và `port_ranges`.
- `verify-target-scripts.sh`: kiểm tra cú pháp Bash, không `curl -k`, SSH tắt root login và `ufw` khóa chặt theo interface `wt0`.

## 8. Trạng thái kiểm chứng & đầu việc tiếp theo (Tuần 2)

- **Đã hoàn thiện trong mã nguồn (`remote-access/`):** Compose NetBird, template `management-template.json`, script render an toàn, cấu hình Nginx mẫu, định nghĩa ACL tối thiểu + script `apply-acl.sh`, 3 script cài đặt máy đích và bộ kiểm thử tự động.
- **Chưa chạy thực tế (cần VM Ubuntu & hạ tầng `infra/` của TV1):**
  - Pull image và `docker compose up -d` trên `zt-server`.
  - Xác nhận Nginx proxy gRPC/WebSocket cho `netbird.corp.internal`.
  - Xác nhận luồng đăng nhập OIDC PKCE và claim `groups` trên trình duyệt HTTPS thật.
  - Chạy `setup-*.sh` trên 3 máy ảo `dev-server`, `prod-server`, `office-desktop` và kiểm thử allow/deny thực tế cùng TV5.
