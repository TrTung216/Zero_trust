# Tài liệu kiểm thử và so sánh VPN truyền thống

Phụ trách: **PhanVuThanhThu** (TV5).

> **Trạng thái hiện tại:** Tuần 1 — hoàn thiện kịch bản kiểm thử, môi trường đối chứng VPN truyền thống (`tests/vpn-baseline/`) và script kiểm tra tĩnh (`tests/verify-tests.sh`). Việc thu log (Alloy/Loki) bắt đầu ở Tuần 2; chạy toàn bộ kịch bản kiểm thử và đo hiệu năng thực hiện ở Tuần 4.

## 1. Cấu trúc thư mục `tests/`

| Đường dẫn | Nội dung |
|---|---|
| `tests/test-plan.md` | 36 ca kiểm thử (8 nhóm A–H) bám sát `docs/phan-quyen.md` và mục 2.7 đề tài |
| `tests/vpn-baseline/compose.vpn.yml` | Stack WireGuard đối chứng + mục tiêu giả lập `vpn-target-web` trên mạng `10.99.0.0/24` |
| `tests/vpn-baseline/.env.example` | Biến môi trường mẫu (không chứa khóa riêng hay mật khẩu thật) |
| `tests/vpn-baseline/README.md` | Hướng dẫn triển khai, lấy cấu hình peer và chạy kịch bản `TC-G01` |
| `tests/results/README.md` | Quy tắc lưu kết quả kiểm thử (không commit secret, `*.pcap`, `wg*.conf`) |
| `tests/verify-tests.sh` | Script kiểm tra tĩnh toàn bộ file và nguyên tắc bảo mật của `tests/` |

## 2. Triển khai môi trường đối chứng VPN truyền thống

> Đây là **ngoại lệ duy nhất** của nguyên tắc bảo mật mục 5 trong [AGENTS.md](../AGENTS.md) (cho phép mở cả dải mạng `10.99.0.0/24` để so sánh). Stack chạy hoàn toàn tách biệt, **không** nối vào mạng `edge`, `identity`, `apps`, `data`.

```bash
cp tests/vpn-baseline/.env.example tests/vpn-baseline/.env
# Điền VPN_SERVER_URL là IP máy ảo host mà client kết nối tới (không commit file .env)

docker compose -f tests/vpn-baseline/compose.vpn.yml --env-file tests/vpn-baseline/.env up -d
docker compose -f tests/vpn-baseline/compose.vpn.yml --env-file tests/vpn-baseline/.env ps
```

Chi tiết lấy cấu hình peer và chạy `nmap`/`curl` xem tại [tests/vpn-baseline/README.md](../tests/vpn-baseline/README.md).

## 3. Kiểm tra tĩnh trước khi mở PR

```bash
bash tests/verify-tests.sh
```

Script kiểm tra:
- Đủ các file bắt buộc trong `tests/` và `docs/kiem-thu-va-so-sanh-vpn.md`.
- `docker compose config --quiet` (nếu máy có cài Docker).
- Không dùng tag `:latest`, `privileged: true`, mount `docker.sock`, hay cờ tắt kiểm tra TLS.
- `vpn-baseline` không gắn vào các mạng Zero Trust (`edge`, `identity`, `apps`, `data`).
- Toàn bộ biến `${VAR}` trong `compose.vpn.yml` đều có trong `.env.example`.

## 4. Điểm cần phối hợp ở Tuần 2–4

- **TV1 (`infra/`):** Cấp chứng chỉ TLS từ `step-ca` và DNS `*.corp.internal` để chạy nhóm A và F.
- **TV2 (`identity/`):** Kết hợp `identity/scripts/revoke-user.sh` để kiểm thử thu hồi phiên (`TC-D04`, `TC-D05`) và log sự kiện đăng nhập sai (`TC-E02`).
- **TV3 (`proxy/`, `apps/`):** Triển khai Nginx + `oauth2-proxy` và SSO cho 3 ứng dụng để chạy nhóm B (`TC-B01`–`TC-B08`).
- **TV4 (`remote-access/`):** Theo nhánh `feat/trinhtrunghoang-remote-access`, NetBird hiện dùng giao diện `wt0` với JWT Group Sync (`IdpManagerConfig.ManagerType = "none"`). Khi kiểm thử `TC-D05`, cần kiểm tra rõ giới hạn thời gian vô hiệu hóa thiết bị đang kết nối nếu chưa có đồng bộ chủ động từ Keycloak Admin API.
- **TV5 (`logging/`):** Tuần 2 dựng Grafana Alloy + Loki để thu log Keycloak/Nginx, phục vụ `TC-E02` và `TC-F03`.
