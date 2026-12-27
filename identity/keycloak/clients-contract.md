# Hợp đồng OIDC (TV2 NguyenMinhDuc → TV3 & TV4)

Tài liệu này cố định các thông số tích hợp giữa Keycloak (TV2) với `oauth2-proxy`/ứng dụng web (TV3) và NetBird (TV4).

## 1. Endpoints chung

- **Realm:** `corp-internal`
- **Issuer URL:** `https://auth.corp.internal/realms/corp-internal`
- **Discovery URL:** `https://auth.corp.internal/realms/corp-internal/.well-known/openid-configuration`
- **Internal Docker URL (container-to-container):** `http://keycloak:8080/realms/corp-internal` (chỉ dùng cho backend exchange nếu cần; vẫn giữ issuer `https://auth.corp.internal/realms/corp-internal`)

## 2. Danh sách OIDC Clients

| Client ID | Bên dùng | Redirect URI (cố định, không dùng `*`) | Back-Channel Logout URL | Biến secret trong `.env` |
|---|---|---|---|---|
| `oauth2-proxy` | TV3 | `https://auth.corp.internal/oauth2/callback`, `https://grafana.corp.internal/oauth2/callback`, `https://gitea.corp.internal/oauth2/callback` | `https://auth.corp.internal/oauth2/sign_out` | `OAUTH2_PROXY_CLIENT_SECRET` |
| `grafana` | TV3 | `https://grafana.corp.internal/login/generic_oauth` | `https://grafana.corp.internal/logout` | `GRAFANA_CLIENT_SECRET` |
| `gitea` | TV3 | `https://gitea.corp.internal/user/oauth2/keycloak/callback` | `https://gitea.corp.internal/user/logout` | `GITEA_CLIENT_SECRET` |
| `nextcloud` | TV3 | `https://nextcloud.corp.internal/apps/oidc_login/oidc`, `https://nextcloud.corp.internal/apps/user_oidc/code` | `https://nextcloud.corp.internal/apps/user_oidc/backchannel-logout/keycloak` | `NEXTCLOUD_CLIENT_SECRET` |
| `netbird` | TV4 | `https://netbird.corp.internal/auth`, `https://netbird.corp.internal/silent-auth`, `http://localhost:53000` | — | `NETBIRD_CLIENT_SECRET` |

## 3. Claims trong ID Token & Access Token

- **Scopes chuẩn:** `openid profile email groups roles`
- **`groups`** (array string, `full.path: false`): `["it-admins"]`, `["developers"]`, `["operations"]`, `["office"]`, `["interns"]`
- **`roles`** (array string): `["it-admin"]`, `["developer"]`, `["operator"]`, `["office-staff"]`, `["intern"]`
- **`preferred_username`:** `admin01`, `dev01`, `ops01`, `office01`, `intern01`
