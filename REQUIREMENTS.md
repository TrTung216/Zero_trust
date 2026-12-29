# Yêu cầu môi trường & phần mềm (Requirements)

Tài liệu này liệt kê các yêu cầu về phần cứng, máy ảo, phần mềm và mạng để triển khai và kiểm thử hệ thống truy cập ứng dụng nội bộ từ xa theo mô hình Zero Trust (tên miền thử nghiệm: `*.corp.internal`). Xem quy hoạch IP, tên miền, đường dẫn chứng chỉ và mạng Docker chi tiết tại [infra/infra-contract.md](infra/infra-contract.md).

## 1. Yêu cầu phần cứng & máy ảo (VM)

Nền tảng ảo hóa: **VirtualBox** hoặc **Proxmox**.

| Máy ảo | Vai trò | CPU | RAM | Ổ đĩa | Hệ điều hành |
|---|---|---:|---:|---:|---|
| **zt-server** (Docker host) | Chạy Nginx, `oauth2-proxy`, Keycloak, OpenLDAP, PostgreSQL, Nextcloud, Gitea, Grafana, NetBird, `step-ca`, DNS, Alloy, Loki | Tối thiểu 4 vCPU | Tối thiểu 8 GB (khuyến nghị 16 GB) | 40–60 GB | Ubuntu Server 22.04 / 24.04 LTS |
| **dev-server** | Máy đích SSH (nhóm `it-admins`, `developers`) | 1–2 vCPU | 1–2 GB | 15–20 GB | Ubuntu Server 22.04 / 24.04 LTS |
| **prod-server** | Máy đích SSH (nhóm `it-admins`, `operations`) | 1–2 vCPU | 1–2 GB | 15–20 GB | Ubuntu Server 22.04 / 24.04 LTS |
| **office-desktop** | Máy đích RDP (nhóm `it-admins`, `office`) | 2 vCPU | 2–4 GB | 20 GB | Ubuntu Desktop 22.04 / 24.04 LTS (cài `xrdp`) |
| **client-01** | Máy nhân viên làm việc từ xa | 2 vCPU | 4 GB | 20 GB | Windows / Linux / macOS |

## 2. Phần mềm bắt buộc trên máy chủ triển khai

- **Hệ điều hành:** Ubuntu Server 22.04 LTS hoặc 24.04 LTS
- **Docker Engine:** >= 24.0
- **Docker Compose Plugin:** v2 (`docker compose`)
- **Git:** >= 2.34
- **Tiện ích cơ bản:** `curl`, `openssl`, `jq`, `ufw` (tường lửa), `envsubst` (`gettext-base`), `python3` (chạy script kiểm tra tĩnh)
- **`step-cli`** *(khuyến nghị)*: thao tác với `step-ca` và kiểm tra chứng chỉ TLS

Kiểm tra nhanh trên máy chủ:

```bash
docker --version
docker compose version
git --version
```

## 3. Thành phần dịch vụ triển khai

> Lưu ý: Mọi Docker image trong file Compose phải ghi **phiên bản cụ thể**, không dùng tag `latest`.

| Nhóm | Thành phần (đã chốt) |
|---|---|
| **Hạ tầng, DNS, CA** | `step-ca`, DNS nội bộ (`CoreDNS` hoặc `dnsmasq` — chốt trong `infra/`) |
| **Định danh & Xác thực** | Keycloak 26, PostgreSQL 16.6, OpenLDAP; giao thức OIDC, TOTP, WebAuthn |
| **Cổng truy cập Web** | Nginx (cổng `443`), `oauth2-proxy` |
| **Ứng dụng mẫu** | Nextcloud 30, Gitea 1.22, Grafana 11 (dùng chung image `postgres:16.6-alpine` cho DB) |
| **Truy cập từ xa** | NetBird tự cài (`dashboard`, `management`, `signal`, `relay` trên WireGuard), OpenSSH, `xrdp` |
| **Nhật ký & Giám sát** | Grafana Alloy, Loki, Grafana |

## 4. Phần mềm trên máy đích & máy khách

- **Máy đích (`dev-server`, `prod-server`, `office-desktop`):**
  - `netbird` agent (giao diện WireGuard `wt0`)
  - `openssh-server` (trên `dev-server`, `prod-server`) và `xrdp` (trên `office-desktop`)
  - Đã cài chứng chỉ Root CA (`root_ca.crt`) vào trust store hệ thống
  - Tường lửa (`ufw`) mặc định chặn chiều vào, chỉ mở SSH/RDP qua giao diện `wt0`
- **Máy khách thử nghiệm (`client-01`):**
  - Trình duyệt hiện đại hỗ trợ WebAuthn (Chrome, Firefox, Edge)
  - Ứng dụng tạo mã TOTP (Google Authenticator, Aegis, Bitwarden, v.v.)
  - `netbird` client
  - Đã cài đặt chứng chỉ **Root CA** của `step-ca` vào trust store của hệ điều hành và trình duyệt
  - Cấu hình DNS trỏ về máy chủ DNS nội bộ để phân giải `*.corp.internal`

## 5. Công cụ kiểm thử & so sánh VPN (TV5)

- **Kiểm thử bảo mật & hiệu năng:** `nmap`, `hydra`, `curl`, `k6`, Wireshark / `tcpdump`
- **Môi trường đối chứng VPN truyền thống:** WireGuard (`tests/vpn-baseline/`, chạy hoàn toàn tách biệt trên dải `10.99.0.0/24`)
- **Tài liệu & demo:** draw.io, Markdown, OBS Studio

## 6. Yêu cầu mạng & nguyên tắc bảo mật

- Chia mạng Docker thành các vùng: `edge`, `identity`, `apps`, `data`.
- Trên `zt-server`, toàn bộ ứng dụng web và toàn bộ dịch vụ NetBird đi qua **Nginx `:443`** (cùng cổng DNS nội bộ `53` cho lab, và `80` chỉ redirect sang HTTPS nếu bật); **không** publish cổng của Keycloak, PostgreSQL, OpenLDAP, Nextcloud, Gitea, Grafana, NetBird hay Loki ra host (chi tiết tại [infra/infra-contract.md](infra/infra-contract.md)).
- Không tắt kiểm tra chứng chỉ TLS (`curl -k`, `insecure_skip_verify`, `ssl_insecure_skip_verify`).
- Sao chép `.env.example` thành `.env` trên máy cục bộ và điền giá trị thực tế; **không** commit `.env`, mật khẩu, token, `wg*.conf` hoặc khóa riêng lên Git.
