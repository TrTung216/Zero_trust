# Hợp đồng hạ tầng chung (TV1 → TV2, TV3, TV4, TV5)

Tài liệu này cố định các thông số hạ tầng dùng chung giữa các module `infra/`, `identity/`, `proxy/`, `apps/`, `remote-access/`, `logging/` và `tests/` để các thành viên tích hợp đồng bộ mà không phải giả định độc lập.

> **Trạng thái:** Đề xuất chuẩn hóa từ cuối Tuần 1 để TV1 chốt cùng mã triển khai `infra/` ở Tuần 2. Nếu TV1 thay đổi IP, tên miền hoặc đường dẫn chứng chỉ khi dựng `infra/`, cần cập nhật đồng bộ tài liệu này trước khi merge.

## 1. Quy hoạch máy ảo (Lab Inventory)

Nền tảng ảo hóa: VirtualBox / Proxmox (mạng nội bộ lab tham khảo `192.168.56.0/24`).

| Hostname | Vai trò | IP lab tham khảo | Hệ điều hành | Ghi chú |
|---|---|---|---|---|
| `zt-server` | Docker host trung tâm (Nginx, `oauth2-proxy`, Keycloak, OpenLDAP, PostgreSQL, Nextcloud, Gitea, Grafana, NetBird, `step-ca`, DNS, Alloy, Loki) | `192.168.56.10` | Ubuntu Server 22.04 / 24.04 LTS | Chỉ mở cổng cần thiết trên tường lửa |
| `dev-server` | Máy đích SSH (nhóm `it-admins`, `developers`) | `192.168.56.21` | Ubuntu Server 22.04 / 24.04 LTS | `ufw` chỉ mở TCP `22` trên `wt0` |
| `prod-server` | Máy đích SSH (nhóm `it-admins`, `operations`) | `192.168.56.22` | Ubuntu Server 22.04 / 24.04 LTS | `ufw` chỉ mở TCP `22` trên `wt0` |
| `office-desktop` | Máy đích RDP (nhóm `it-admins`, `office`) | `192.168.56.23` | Ubuntu Desktop 22.04 / 24.04 LTS | `ufw` chỉ mở TCP `3389` trên `wt0` |
| `client-01` | Máy nhân viên làm việc từ xa | `192.168.56.50` | Windows / Linux / macOS | Cài Root CA + NetBird client + DNS trỏ `zt-server` |

## 2. Tên miền nội bộ và DNS (`*.corp.internal`)

- **Máy chủ DNS nội bộ:** Triển khai trong `infra/` (khuyến nghị chốt 1 trong 2: `CoreDNS` hoặc `dnsmasq` — TV1 chốt khi mở PR `infra/`).
- Toàn bộ tên miền dưới đây phân giải về IP của `zt-server` (`192.168.56.10`):

| Tên miền | Dịch vụ đích (sau Nginx `:443`) | Phụ trách |
|---|---|---|
| `auth.corp.internal` | `keycloak:8080` (và callback `/oauth2/*` của `oauth2-proxy`) | TV2 / TV3 |
| `grafana.corp.internal` | `oauth2-proxy` + `grafana:3000` | TV3 |
| `gitea.corp.internal` | `oauth2-proxy` + `gitea:3000` | TV3 |
| `nextcloud.corp.internal` | `nextcloud:80` (OIDC trực tiếp) | TV3 |
| `netbird.corp.internal` | `netbird-dashboard:80`, `netbird-management:33073`, `netbird-signal:10000`, `netbird-relay:33080` | TV4 / TV3 |

- **Lưu ý phân giải trong container:** Các container cần gọi `https://auth.corp.internal` (như `oauth2-proxy`, `grafana`, `gitea`, `nextcloud`, `netbird-management`) phải phân giải được `*.corp.internal` về `nginx` (qua DNS nội bộ hoặc Docker `network aliases` trên mạng `edge`).

## 3. Chứng chỉ TLS và Root CA (`step-ca`)

- **Root CA public certificate (phân phối cho máy khách, máy đích và container):**
  - Đường dẫn chuẩn trên repo/host (không commit nếu sinh cục bộ, hoặc chỉ giữ trong thư mục runtime của `infra/`): `infra/step-ca/certs/root_ca.crt`
  - Khớp biến `CORP_ROOT_CA_PATH=../infra/step-ca/certs/root_ca.crt` trong `remote-access/.env.example`.
  - Mọi container gọi HTTPS tới Keycloak phải mount `root_ca.crt` (read-only) vào trust store (`SSL_CERT_FILE` / `/usr/local/share/ca-certificates/`) — **tuyệt đối không tắt kiểm tra TLS**.
- **Chứng chỉ server TLS cho Nginx (SAN bao gồm đủ 5 tên miền trên):**
  - Đường dẫn chuẩn trong container Nginx:
    - Certificate chain: `/etc/nginx/certs/corp-internal.crt`
    - Private key: `/etc/nginx/certs/corp-internal.key`
  - Đường dẫn bí mật trên host `infra/step-ca/secrets/` và `infra/step-ca/db/` đã bị chặn trong `.gitignore`.

## 4. Mạng Docker và chính sách cổng

### 4.1. Các mạng Docker dùng chung (external networks do `infra/` khởi tạo)

| Tên mạng | Vai trò | Dịch vụ tham gia |
|---|---|---|
| `edge` | Cổng vào HTTPS và giao tiếp proxy/OIDC ngoài biên | `nginx`, `oauth2-proxy`, `keycloak`, `netbird-*` |
| `identity` | Giao tiếp nội bộ định danh | `keycloak`, `openldap` |
| `apps` | Giao tiếp từ Nginx/proxy tới ứng dụng web | `nginx`, `oauth2-proxy`, `grafana`, `gitea`, `nextcloud`, `loki`, `alloy` *(tùy thiết kế logging)* |
| `data` | Giao tiếp tới cơ sở dữ liệu (cách ly khỏi biên) | `keycloak`, `keycloak-db`, `gitea`, `gitea-db`, `nextcloud`, `nextcloud-db` |

> Stack đối chứng VPN truyền thống trong `tests/vpn-baseline/` dùng mạng tách biệt `vpn-baseline-internal` (`10.99.0.0/24`), **không bao giờ** nối vào 4 mạng trên.

### 4.2. Cổng được phép mở trên `zt-server` (khớp `TC-B07`)

| Cổng / Giao thức | Dịch vụ | Mục đích |
|---|---|---|
| `443/tcp` | Nginx | Toàn bộ web SSO (`auth`, `grafana`, `gitea`, `nextcloud`) và toàn bộ NetBird (`dashboard`, `management` gRPC/REST, `signal` gRPC/WS, `relay` WS) |
| `80/tcp` *(tùy chọn)* | Nginx | Chỉ chuyển hướng `301`/`308` sang `https://` (`TC-A05`), không phục vụ nội dung |
| `53/udp`, `53/tcp` | DNS nội bộ | Phân giải `*.corp.internal` trong mạng lab |
| `3478/udp` *(tùy chọn)* | STUN/TURN (nếu bật) | Chỉ mở nếu triển khai P2P qua NAT ngoài lab nội bộ; mặc định lab dùng `netbird-relay` qua `443/tcp` |

- **Cấm publish ra host:** `8080` (Keycloak), `389` (OpenLDAP), `5432` (PostgreSQL), `3000` (Grafana/Gitea), `80` nội bộ của Nextcloud/NetBird Dashboard, `33073`/`10000`/`33080` của NetBird, `3100` (Loki).

## 5. Phương án ghép Docker Compose tổng (Tuần 2–3)

Khuyến nghị dùng cú pháp `include:` của Docker Compose v2 trong file `compose.yml` ở thư mục gốc của repo để giữ nguyên các file từng module mà không nhân bản cấu hình:

- `infra/compose.infra.yml` (tạo mạng `edge`, `identity`, `apps`, `data`, `step-ca`, DNS)
- `identity/compose.identity.yml`
- `proxy/compose.proxy.yml`
- `apps/compose.apps.yml`
- `remote-access/compose.remote-access.yml`
- `logging/compose.logging.yml`

Mỗi module vẫn giữ `compose.dev.yml` để thành viên có thể kiểm thử độc lập khi cần.
