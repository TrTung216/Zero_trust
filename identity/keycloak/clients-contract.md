# Hợp đồng OIDC (TV2 NguyenMinhDuc → TV3 & TV4)

Tài liệu này cố định các thông số tích hợp giữa Keycloak (TV2) với `oauth2-proxy`/ứng dụng web (TV3) và NetBird (TV4).

## 1. Endpoints chung

- **Realm:** `corp-internal`
- **Issuer URL:** `https://auth.corp.internal/realms/corp-internal`
- **Discovery URL:** `https://auth.corp.internal/realms/corp-internal/.well-known/openid-configuration`
- **Internal Docker URL (container-to-container):** `http://keycloak:8080/realms/corp-internal` (chỉ dùng cho backend exchange nếu cần; vẫn giữ issuer `https://auth.corp.internal/realms/corp-internal`)

## 2. Danh sách OIDC Clients

| Client ID | Loại client | Bên dùng | Redirect URI (cố định, không dùng `*`) | Logout URL hiện khai báo *(xem lưu ý mục 4)* | Biến secret trong `.env` |
|---|---|---|---|---|---|
| `oauth2-proxy` | Confidential | TV3 | `https://auth.corp.internal/oauth2/callback`, `https://grafana.corp.internal/oauth2/callback`, `https://gitea.corp.internal/oauth2/callback` | `https://auth.corp.internal/oauth2/sign_out` | `OAUTH2_PROXY_CLIENT_SECRET` |
| `grafana` | Confidential | TV3 | `https://grafana.corp.internal/login/generic_oauth` | `https://grafana.corp.internal/logout` | `GRAFANA_CLIENT_SECRET` |
| `gitea` | Confidential | TV3 | `https://gitea.corp.internal/user/oauth2/keycloak/callback` | `https://gitea.corp.internal/user/logout` | `GITEA_CLIENT_SECRET` |
| `nextcloud` | Confidential | TV3 | `https://nextcloud.corp.internal/apps/oidc_login/oidc`, `https://nextcloud.corp.internal/apps/user_oidc/code` | `https://nextcloud.corp.internal/apps/user_oidc/backchannel-logout/keycloak` | `NEXTCLOUD_CLIENT_SECRET` |
| `netbird` | **Public (PKCE `S256`)** | TV4 | `https://netbird.corp.internal/auth`, `https://netbird.corp.internal/silent-auth`, `http://localhost:53000` | — | Không dùng ở runtime *(xem mục 4)* |

## 3. Claims trong ID Token & Access Token

- **Scopes chuẩn:** `openid profile email groups roles`
- **`groups`** (array string, `full.path: false`): `["it-admins"]`, `["developers"]`, `["operations"]`, `["office"]`, `["interns"]`
- **`roles`** (array string): `["it-admin"]`, `["developer"]`, `["operator"]`, `["office-staff"]`, `["intern"]`
- **`preferred_username`:** `admin01`, `dev01`, `ops01`, `office01`, `intern01`

## 4. Lưu ý tích hợp cần đồng bộ giữa TV2, TV3 và TV4

1. **Client `netbird` là Public Client (PKCE `S256`):**
   - Bên `remote-access/.env.example` đặt `NETBIRD_AUTH_CLIENT_SECRET=` (rỗng) và dùng JWT Group Sync (`IdpManagerConfig.ManagerType = "none"`).
   - Biến `NETBIRD_CLIENT_SECRET` trong `identity/.env.example` và `realm-template.json` hiện chỉ là placeholder giữ tương thích với `render-realm.sh`. Nếu Tuần 3–4 nhóm bật đồng bộ xóa/vô hiệu hóa user chủ động từ Keycloak Admin API sang NetBird Management, cần tạo riêng một **confidential client** mới (ví dụ `netbird-idp-sync`, bật Service Account) và cập nhật lại bảng mục 2.
2. **Back-Channel Logout vs Front-Channel Logout (`TC-D04`):**
   - Chỉ `nextcloud` (`user_oidc` endpoint `/apps/user_oidc/backchannel-logout/keycloak`) hỗ trợ chuẩn OIDC Back-Channel Logout (nhận HTTP POST `logout_token` từ Keycloak).
   - Các đường dẫn `/oauth2/sign_out`, `/logout`, `/user/logout` của `oauth2-proxy`, Grafana và Gitea là **Front-Channel browser logout** (yêu cầu trình duyệt mở trực tiếp), không nhận POST `logout_token` từ server Keycloak.
   - Do đó, để `TC-D04` (thu hồi phiên web khi đang đăng nhập) đạt hiệu lực nhanh và ổn định, TV2 và TV3 cần phối hợp: giữ Access Token ngắn (`5 phút`), cấu hình `oauth2-proxy` làm mới phiên định kỳ (`--cookie-refresh=1m` hoặc `2m` / kiểm tra lại token với Keycloak), và ghi rõ độ trễ tối đa trong kết quả kiểm thử.
