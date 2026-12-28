# Tài liệu triển khai ứng dụng web nội bộ (Apps)

Phụ trách: **BuiHongVan** (TV3).

> **Trạng thái hiện tại:** Tuần 1 — dựng nền tảng 3 ứng dụng mẫu (Grafana, Gitea, Nextcloud). Cấu hình Nginx + `oauth2-proxy` và SSO với Keycloak sẽ triển khai ở Tuần 2–3.

## 1. Thành phần & mạng

| Service | Image | Cổng nội bộ | Mạng Docker | Lưu trữ |
|---|---|---|---|---|
| `grafana` | `grafana/grafana:11.4.0` | `3000` | `apps` | `grafana-data` |
| `gitea-db` | `postgres:16.6-alpine` | `5432` | `data` | `gitea-db-data` |
| `gitea` | `gitea/gitea:1.22.6` | `3000` | `apps`, `data` | `gitea-data` |
| `nextcloud-db` | `postgres:16.6-alpine` | `5432` | `data` | `nextcloud-db-data` |
| `nextcloud` | `nextcloud:30.0.4-apache` | `80` | `apps`, `data` | `nextcloud-data` |

- Không container nào publish cổng ra máy host; mọi truy cập web đi qua reverse proxy Nginx ở Tuần 2.
- **Lựa chọn DB:** Repo chưa quy định bắt buộc DB riêng cho Gitea và Nextcloud, nên dùng `postgres:16.6-alpine` để đồng bộ với `keycloak-db` của TV2 (`identity/compose.identity.yml`), giúp tái sử dụng image Docker và dễ vận hành.
- Tên miền dự kiến khớp với [hợp đồng OIDC của TV2](../identity/keycloak/clients-contract.md):
  - Grafana: `https://grafana.corp.internal`
  - Gitea: `https://gitea.corp.internal`
  - Nextcloud: `https://nextcloud.corp.internal`
- Mặc định tắt tự đăng ký tài khoản ở Grafana (`GF_USERS_ALLOW_SIGN_UP=false`) và Gitea (`GITEA__service__DISABLE_REGISTRATION=true`).

## 2. Triển khai từ đầu

```bash
cp apps/.env.example apps/.env
# Điền mật khẩu và secret thực tế vào apps/.env (không commit file này)

# Khi chạy cùng hạ tầng chung của TV1 (đã có mạng apps, data):
docker compose -f apps/compose.apps.yml --env-file apps/.env up -d

# Khi chạy thử độc lập chưa có infra/ của TV1:
docker compose -f apps/compose.apps.yml -f apps/compose.dev.yml --env-file apps/.env up -d
```

## 3. Kiểm thử

```bash
bash apps/tests/verify-apps.sh
```

Kiểm tra nhanh trạng thái sau khi chạy:

```bash
docker compose -f apps/compose.apps.yml -f apps/compose.dev.yml --env-file apps/.env ps
```

Tất cả service phải ở trạng thái `healthy` và cột `PORTS` không có ánh xạ ra host (`0.0.0.0:...`).

## 4. Chuẩn bị cho Tuần 2 & Tuần 3

- **Tuần 2:** Dựng `proxy/` (Nginx + `oauth2-proxy`), nối SSO cho Grafana bằng client `oauth2-proxy` và `grafana` trong `identity/keycloak/clients-contract.md`.
- **Tuần 3:** Nối SSO cho Gitea (qua `auth_request` + OIDC) và Nextcloud (OIDC trực tiếp để không làm lỗi ứng dụng đồng bộ), phân quyền theo nhóm khớp `docs/phan-quyen.md`.
- Lưu ý: khi chuyển sang tích hợp OIDC, sao chép `GRAFANA_CLIENT_SECRET`, `GITEA_CLIENT_SECRET`, `NEXTCLOUD_CLIENT_SECRET` từ `identity/.env` sang `apps/.env` cục bộ (không commit).
