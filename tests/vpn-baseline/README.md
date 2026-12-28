# Môi trường đối chứng VPN truyền thống (WireGuard)

Phụ trách: **PhanVuThanhThu** (TV5).

> **Lưu ý bảo mật:** Đây là môi trường **đối chứng** để so sánh phạm vi mạng và độ trễ giữa VPN truyền thống (mở cả dải mạng `10.99.0.0/24`) và mô hình Zero Trust (NetBird + RBAC + MFA). Đây là ngoại lệ duy nhất của nguyên tắc 5 trong [AGENTS.md](../../AGENTS.md). **Không** nối stack này vào các mạng `edge`, `identity`, `apps`, `data` của hệ thống Zero Trust.

## 1. Vì sao chọn WireGuard làm VPN đối chứng

- Cùng giao thức nền WireGuard với NetBird, giúp so sánh độ trễ công bằng hơn.
- Làm rõ điểm khác biệt cốt lõi nằm ở **chính sách truy cập** (mở cả dải mạng không MFA vs cấp theo nhóm/máy/cổng có MFA + SSO).
- Cấu hình gọn nhẹ, dễ chạy lại bằng Docker Compose.

## 2. Thành phần

| Service | Image | Địa chỉ trong `vpn-internal` | Ghi chú |
|---|---|---|---|
| `wireguard-vpn` | `linuxserver/wireguard:1.0.20210914` | `10.99.0.2` | Mở cổng UDP `${VPN_SERVER_PORT}` (`51820`) để client kết nối |
| `vpn-target-web` | `nginx:1.27.3-alpine` | `10.99.0.10` | Mục tiêu giả lập cổng `80`, không publish ra host |

## 3. Cách triển khai

```bash
cp tests/vpn-baseline/.env.example tests/vpn-baseline/.env
# Chỉnh VPN_SERVER_URL thành IP máy ảo host mà client truy cập được (không commit .env)

docker compose -f tests/vpn-baseline/compose.vpn.yml --env-file tests/vpn-baseline/.env config --quiet
docker compose -f tests/vpn-baseline/compose.vpn.yml --env-file tests/vpn-baseline/.env up -d
docker compose -f tests/vpn-baseline/compose.vpn.yml --env-file tests/vpn-baseline/.env ps
```

> **Lưu ý về file cấu hình client:** Không lưu file `wg*.conf` hay `*.wg.conf` chứa khóa riêng vào Git (đã được chặn bởi `.gitignore`). Lấy cấu hình peer trực tiếp từ volume `vpn-wg-config` trên máy lab:
>
> ```bash
> docker exec vpn-baseline-wg cat /config/peer_vpn-user01/peer_vpn-user01.conf
> ```

## 4. Kịch bản so sánh phạm vi mạng (TC-G01)

Sau khi máy client kết nối WireGuard thành công:

```bash
# 1. Quét toàn bộ host đang sống trong dải nội bộ mô phỏng
nmap -sn 10.99.0.0/24

# 2. Quét cổng dịch vụ nội bộ
nmap -p 22,80,443,3389 10.99.0.0/24

# 3. Truy cập thẳng dịch vụ nội bộ không qua MFA hay phân quyền
curl -I http://10.99.0.10
```

Kết quả mong đợi: client nhìn thấy toàn bộ dải `10.99.0.0/24` và nhận phản hồi HTTP `200 OK` từ `10.99.0.10` mà không cần đăng nhập hay xác thực MFA. Lưu kết quả đã làm sạch vào `tests/results/`.

## 5. Dừng và dọn dẹp

```bash
docker compose -f tests/vpn-baseline/compose.vpn.yml --env-file tests/vpn-baseline/.env down
```

(Chỉ thêm `-v` khi bạn chắc chắn muốn xóa volume `vpn-wg-config` và toàn bộ khóa peer đã sinh.)
