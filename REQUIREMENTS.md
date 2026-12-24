# Yêu cầu môi trường & phần mềm (Requirements)

Tài liệu này liệt kê các yêu cầu về phần cứng, máy ảo, phần mềm và mạng để triển khai và kiểm thử hệ thống truy cập ứng dụng nội bộ từ xa theo mô hình Zero Trust (tên miền thử nghiệm: `*.corp.internal`).

## 1. Yêu cầu phần cứng & máy ảo (VM)

Nền tảng ảo hóa: **VirtualBox** hoặc **Proxmox**.

| Máy ảo | Vai trò | CPU | RAM | Ổ đĩa | Hệ điều hành |
|---|---|---:|---:|---:|---|
| **Zero Trust Server** (Docker host) | Chạy Nginx, `oauth2-proxy`, Keycloak, LDAP, PostgreSQL, Nextcloud, Gitea, Grafana, NetBird, `step-ca`, DNS, Alloy, Loki | Tối thiểu 4 vCPU | Tối thiểu 8 GB (khuyến nghị 16 GB) | 40–60 GB | Ubuntu Server 22.04 / 24.04 LTS |
| **dev-server** | Máy đích SSH (nhóm Dev/Admin) | 1–2 vCPU | 1–2 GB | 15–20 GB | Ubuntu Server 22.04 / 24.04 LTS |
| **prod-server** | Máy đích SSH (nhóm Ops/Admin) | 1–2 vCPU | 1–2 GB | 15–20 GB | Ubuntu Server 22.04 / 24.04 LTS |
| **office-desktop** | Máy đích RDP | 2 vCPU | 2–4 GB | 20 GB | Ubuntu Desktop (cài `xrdp`) |
| **Client thử nghiệm** | Máy nhân viên làm việc từ xa | 2 vCPU | 4 GB | 20 GB | Windows / Linux / macOS |

## 2. Phần mềm bắt buộc trên máy chủ triển khai

- **Hệ điều hành:** Ubuntu Server 22.04 LTS hoặc 24.04 LTS
- **Docker Engine:** >= 24.0
- **Docker Compose Plugin:** v2 (`docker compose`)
- **Git:** >= 2.34
- **Tiện ích cơ bản:** `curl`, `openssl`, `jq`, `ufw` (tường lửa)
- **`step-cli`** *(khuyến nghị)*: thao tác với `step-ca` và kiểm tra chứng chỉ TLS

Kiểm tra nhanh trên máy chủ:

```bash
docker --version
docker compose version
git --version
```

## 3. Thành phần dịch vụ triển khai

> Lưu ý: Mọi Docker image trong file Compose phải ghi **phiên bản cụ thể**, không dùng tag `latest`.

| Nhóm | Thành phần |
|---|---|
| **Hạ tầng, DNS, CA** | `step-ca`, DNS nội bộ (`dnsmasq` hoặc `CoreDNS`) |
| **Định danh & Xác thực** | Keycloak, PostgreSQL, OpenLDAP (hoặc Samba AD); giao thức OIDC, TOTP, WebAuthn |
| **Cổng truy cập Web** | Nginx (cổng `443`), `oauth2-proxy` |
| **Ứng dụng mẫu** | Nextcloud, Gitea, Grafana |
| **Truy cập từ xa** | NetBird tự cài (management, signal, relay trên WireGuard), OpenSSH, `xrdp` |
| **Nhật ký & Giám sát** | Grafana Alloy, Loki, Grafana |

## 4. Phần mềm trên máy đích & máy khách

- **Máy đích (`dev-server`, `prod-server`, `office-desktop`):**
  - `netbird` agent
  - `openssh-server` (trên `dev-server`, `prod-server`) và `xrdp` (trên `office-desktop`)
  - Tường lửa (`ufw`) chỉ mở SSH/RDP qua giao diện mạng NetBird
- **Máy khách thử nghiệm:**
  - Trình duyệt hiện đại hỗ trợ WebAuthn (Chrome, Firefox, Edge)
  - Ứng dụng tạo mã TOTP (Google Authenticator, Aegis, Bitwarden, v.v.)
  - `netbird` client
  - Đã cài đặt chứng chỉ **Root CA** của `step-ca` vào trust store của hệ điều hành và trình duyệt
  - Cấu hình DNS trỏ về máy chủ DNS nội bộ để phân giải `*.corp.internal`

## 5. Công cụ kiểm thử & so sánh VPN (TV5)

- **Kiểm thử bảo mật & hiệu năng:** `nmap`, `hydra`, `curl`, `k6`, Wireshark / `tcpdump`
- **Môi trường đối chứng VPN truyền thống:** OpenVPN hoặc WireGuard (đặt tách biệt trong `tests/`)
- **Tài liệu & demo:** draw.io, OBS Studio

## 6. Yêu cầu mạng & nguyên tắc bảo mật

- Chia mạng Docker thành các vùng: `edge`, `identity`, `apps`, `data`.
- Chỉ mở cổng `443` (Nginx) và các cổng cần thiết của NetBird ra bên ngoài; **không** publish cổng của Keycloak, PostgreSQL, LDAP, Nextcloud, Gitea, Grafana ra host.
- Không tắt kiểm tra chứng chỉ TLS (`curl -k`, `insecure_skip_verify`, `ssl_insecure_skip_verify`).
- Sao chép `.env.example` thành `.env` trên máy cục bộ và điền giá trị thực tế; **không** commit `.env`, mật khẩu, token hoặc khóa riêng lên Git.
