---
name: implement-zero-trust-module
description: Hướng dẫn triển khai chuẩn cho các module của dự án Zero Trust (infra, proxy, apps SSO, logging, và file Compose gốc) theo đúng hợp đồng, nguyên tắc bảo mật và khuôn mẫu kiểm tra tĩnh của repo. Dùng khi được giao xây dựng, hoàn thiện hoặc tích hợp một module mới/đang trống.
---

# Triển khai module trong dự án Zero Trust

## 1. Bắt buộc đọc trước khi viết mã

1. Đọc `AGENTS.md` và `CONTRIBUTING.md`.
2. Đọc các tài liệu hợp đồng tương ứng:
   - `infra/infra-contract.md` (IP lab, DNS `*.corp.internal`, đường dẫn Root CA/TLS, mạng Docker, chính sách cổng).
   - `identity/keycloak/clients-contract.md` (OIDC issuer, client ID, redirect URI, claims `groups`/`roles`, lưu ý Back-Channel Logout).
   - `docs/phan-quyen.md` (ma trận vai trò–ứng dụng–máy đích, chính sách MFA/phiên, SOP vòng đời quyền).
   - `docs/kien-truc.md` (sơ đồ và luồng xác thực).
3. Nếu còn lựa chọn mở chưa được TV1 chốt (ví dụ `CoreDNS` vs `dnsmasq`, mở hay tắt cổng `80` redirect), hỏi xác nhận ngắn gọn trước khi tạo cấu hình hoặc ghi rõ giả định trong báo cáo/tài liệu.

## 2. Khuôn mẫu chuẩn của một module (`<module>/`)

Mọi module (`infra/`, `proxy/`, `logging/`, v.v.) cần giữ cấu trúc đồng nhất với `identity/`, `apps/` và `remote-access/`:

- `compose.<module>.yml`:
  - Ghi phiên bản Docker image cụ thể, **tuyệt đối không dùng `:latest`**.
  - Đặt `restart: unless-stopped` và `healthcheck` cho từng service.
  - Dùng `expose:` thay vì `ports:` (trừ đúng các cổng được phép trong `infra/infra-contract.md`).
  - Khai báo mạng Docker dùng chung (`edge`, `identity`, `apps`, `data`) là `external: true` (riêng `infra/compose.infra.yml` là nơi khởi tạo 4 mạng này).
  - Không dùng `privileged: true`; không tắt kiểm tra TLS (`curl -k`, `insecure_skip_verify`, `ssl_insecure_skip_verify`, `proxy_ssl_verify off`).
  - Mọi container gọi HTTPS tới Keycloak phải mount `root_ca.crt` (read-only) vào trust store (`SSL_CERT_FILE` hoặc `/usr/local/share/ca-certificates/`).
- `compose.dev.yml`:
  - Override các mạng của module về `external: false` để chạy/kiểm thử độc lập khi chưa có `infra/`.
- `.env.example`:
  - Khai báo đủ mọi biến `${VAR}` dùng trong Compose/template với giá trị giả (`changeme-...`), **không chứa secret thật**.
- `scripts/` *(nếu có render template hoặc vận hành)*:
  - Dùng `#!/usr/bin/env bash` và `set -euo pipefail`.
  - Hỗ trợ cả Linux và Windows Git Bash (`export MSYS_NO_PATHCONV=1`, loại bỏ `\r` khi nạp `.env` bằng `tr -d '\r'`).
- `tests/verify-<module>.sh`:
  - Kiểm tra đủ file bắt buộc, không có `:latest`, không publish cổng cấm, không `privileged: true`, không tắt TLS, mọi `${VAR}` trong Compose đều có trong `.env.example`.
  - Kiểm tra `docker compose ... config --quiet` bên trong nhánh `if command -v docker >/dev/null 2>&1; then ... else echo "SKIP: ..."; fi` để script vẫn chạy được phần kiểm tra tĩnh trên máy chưa cài Docker.
- Tài liệu quản trị đồng bộ trong `docs/` theo bảng bàn giao ở `docs/ke-hoach-5-tuan-zero-trust.md`.

## 3. Yêu cầu kỹ thuật riêng theo từng module còn lại

### 3.1. Module `infra/` (TV1)
- Khởi tạo 4 mạng Docker (`edge`, `identity`, `apps`, `data`).
- Triển khai `step-ca` nội bộ (tách bí mật vào `infra/step-ca/secrets/` và `infra/step-ca/db/` — đã nằm trong `.gitignore`), cung cấp script cấp phát/gia hạn chứng chỉ SAN cho đủ 5 tên miền (`auth`, `grafana`, `gitea`, `nextcloud`, `netbird` `.corp.internal`) và xuất `infra/step-ca/certs/root_ca.crt`.
- Triển khai DNS nội bộ phân giải `*.corp.internal` về IP `zt-server` (`192.168.56.10`), mở đúng cổng `53/udp` và `53/tcp`.
- Cập nhật `docs/quan-tri-ha-tang.md` và chốt các điểm mở trong `infra/infra-contract.md`.

### 3.2. Module `proxy/` (TV3)
- Triển khai Nginx (`:443`, tùy chọn `:80` chỉ redirect 301/308 sang `https://`) và `oauth2-proxy` trên mạng `edge` + `apps`.
- Định tuyến đủ 5 vhost:
  - `auth.corp.internal` → `keycloak:8080` (truyền đủ `Host`, `X-Real-IP`, `X-Forwarded-For`, `X-Forwarded-Proto: https`) + `/oauth2/*` → `oauth2-proxy`.
  - `grafana.corp.internal` → qua `auth_request` giới hạn nhóm `it-admins`, `developers`, `operations` → `grafana:3000`.
  - `gitea.corp.internal` → qua `auth_request` giới hạn nhóm `it-admins`, `developers`, `interns` → `gitea:3000`.
  - `nextcloud.corp.internal` → proxy trực tiếp tới `nextcloud:80` (**không** qua `auth_request`, ngoại lệ có chủ đích).
  - `netbird.corp.internal` → ghép cấu hình từ `remote-access/netbird/nginx-netbird.conf.example` (gRPC + WebSocket + REST + Dashboard).
- Bắt buộc xóa/ghi đè mọi header danh tính từ client (`X-Auth-Request-*`, `X-Forwarded-User`, `X-Forwarded-Groups`) để đạt `TC-B08`.
- `oauth2-proxy` phải tin cậy `root_ca.crt` và cấu hình `--cookie-refresh` ngắn (1–2 phút) nhằm hỗ trợ thu hồi phiên nhanh ở `TC-D04`.
- Cập nhật `docs/trien-khai-web.md`.

### 3.3. Tích hợp SSO cho `apps/` (TV3)
- Bật OIDC cho Grafana, Gitea, Nextcloud khớp chính xác `identity/keycloak/clients-contract.md` và `docs/phan-quyen.md` (ánh xạ đúng quyền Admin/Editor/Viewer, chặn tự đăng ký ngoài OIDC).
- Mount `root_ca.crt` vào container để gọi `https://auth.corp.internal` có xác thực TLS đầy đủ.
- Đảm bảo Nextcloud/Keycloak chặn hoặc giới hạn đúng vai trò theo bảng phân quyền.

### 3.4. Module `logging/` (TV5)
- Triển khai `loki` và `grafana-alloy` thu log từ Keycloak (JSON), Nginx, `oauth2-proxy` và NetBird; kết nối datasource Loki vào Grafana (không publish cổng `3100` của Loki ra host).
- Thu log an toàn: ưu tiên mount read-only (`/var/lib/docker/containers:ro` hoặc `/var/run/docker.sock:ro` chỉ riêng cho `alloy`, tuyệt đối không `:rw` và không `privileged`).
- Cấu hình lọc/che dữ liệu nhạy cảm (`Authorization`, `Cookie`, `Set-Cookie`, `password`, `client_secret`) để đạt `TC-F03`.
- Phân quyền xem dashboard/datasource Loki trên Grafana chỉ cho `it-admin` và `operator` (`TC-B10`).
- Cập nhật `docs/quan-tri-nhat-ky.md`.

### 3.5. File `compose.yml` gốc (Tuần 2–3, TV1)
- Ghép các module bằng cú pháp `include:` của Docker Compose v2 để tránh nhân bản cấu hình; cung cấp `.env.example` tổng (hoặc hướng dẫn `.env` theo module).
- Tuyệt đối **không** đưa `tests/vpn-baseline/compose.vpn.yml` vào `compose.yml` gốc.

## 4. Kiểm tra và bàn giao sau khi viết mã

1. Chạy skill `verify-zero-trust` cho module vừa triển khai và mọi module liên quan.
2. Kiểm tra `git status` không có file `.env`, khóa riêng hay chứng chỉ cục bộ.
3. Báo cáo rõ: các file đã tạo/sửa, kết quả chạy script `verify-*.sh`, và **những hạng mục cần thành viên chạy kiểm chứng trên máy ảo/trình duyệt thật** (TLS, WebAuthn, TOTP, gRPC/WebSocket, `ufw`).
