# AGENTS.md

Hướng dẫn cho AI agent (và thành viên mới) làm việc trong repo này.

## Dự án

Hệ thống truy cập ứng dụng nội bộ từ xa theo mô hình Zero Trust: một cổng đăng nhập, MFA, SSO, phân quyền theo vai trò, truy cập SSH/RDP tới đúng máy được cấp. Nhóm 5 người, thời gian 5 tuần.

## Công nghệ (đã chốt)

- Ubuntu Server 22.04/24.04 LTS, Docker Compose v2
- Keycloak + PostgreSQL 16.6, OpenLDAP
- OIDC, TOTP, WebAuthn
- Nginx + oauth2-proxy
- `step-ca`, DNS nội bộ (`CoreDNS` hoặc `dnsmasq` — chốt tại `infra/infra-contract.md`)
- NetBird tự cài (WireGuard), OpenSSH, `xrdp`
- Ứng dụng mẫu: Nextcloud, Gitea, Grafana (DB dùng chung image `postgres:16.6-alpine`)
- Log: Grafana Alloy, Loki, Grafana
- VPN đối chứng: WireGuard (`tests/vpn-baseline/`, chạy tách biệt)

## Cấu trúc thư mục

| Thư mục | Nội dung | Phụ trách |
|---|---|---|
| `infra/` | Compose gốc, mạng, DNS, `step-ca`, hợp đồng hạ tầng | TV1 |
| `identity/` | Keycloak, OpenLDAP, hợp đồng OIDC | TV2 |
| `proxy/` | Nginx, `oauth2-proxy` | TV3 |
| `apps/` | Nextcloud, Gitea, Grafana | TV3 |
| `remote-access/` | NetBird, ACL, máy đích SSH/RDP | TV4 |
| `logging/` | Grafana Alloy, Loki, dashboard | TV5 |
| `tests/` | Kịch bản kiểm thử, VPN đối chứng, kết quả | TV5 |
| `docs/` | Kiến trúc, phân quyền, quản trị, hướng dẫn | Cả nhóm |

## Tài liệu hợp đồng bắt buộc đọc trước khi sửa

- [CONTRIBUTING.md](CONTRIBUTING.md): quy ước nhánh, commit, đặt tên và mở PR.
- [docs/phan-quyen.md](docs/phan-quyen.md): bảng phân quyền, chính sách MFA/phiên và SOP vòng đời quyền.
- [docs/kien-truc.md](docs/kien-truc.md): kiến trúc tổng thể và luồng xác thực.
- [infra/infra-contract.md](infra/infra-contract.md): hợp đồng hạ tầng (IP lab, DNS, chứng chỉ Root CA, mạng Docker, cổng).
- [identity/keycloak/clients-contract.md](identity/keycloak/clients-contract.md): hợp đồng OIDC giữa Keycloak với `proxy/`, `apps/`, `remote-access/`.

## Nguyên tắc bảo mật bắt buộc

1. Mặc định từ chối. Chỉ mở quyền được ghi trong `docs/phan-quyen.md`.
2. Không commit mật khẩu, token, client secret, khóa riêng, file `.env`, `wg*.conf`. Chỉ commit `.env.example` với giá trị giả.
3. Không publish cổng ứng dụng, DB, LDAP, Keycloak hay NetBird ra host; người dùng đi qua Nginx `:443`.
4. Không tắt kiểm tra TLS (`curl -k`, `insecure_skip_verify`, `ssl_insecure_skip_verify`).
5. Không mở quyền NetBird tới cả dải mạng; cấp theo nhóm, máy đích, giao thức và cổng.
6. Không dùng tài khoản hay dữ liệu thật của doanh nghiệp.

Ngoại lệ duy nhất cho mục 3 và 5 là cấu hình VPN truyền thống dùng để so sánh, đặt trong `tests/vpn-baseline/` và chạy tách biệt (không gắn vào mạng `edge`, `identity`, `apps`, `data`).

## Quy ước làm việc

- Quy ước nhánh, commit, PR và đặt tên: xem [CONTRIBUTING.md](CONTRIBUTING.md) trước khi tạo nhánh hoặc viết code.
- Ghi phiên bản cụ thể cho image Docker, không dùng tag `latest`.
- Sửa phân quyền thì cập nhật đồng bộ cả cấu hình, `docs/phan-quyen.md` và bài kiểm thử (`tests/test-plan.md`).

## Lệnh thường dùng

### Khi chạy kiểm tra theo từng module (hiện tại)

```bash
# Ví dụ với module identity (tương tự cho apps, remote-access, tests/vpn-baseline)
cp identity/.env.example identity/.env
docker compose -f identity/compose.identity.yml -f identity/compose.dev.yml --env-file identity/.env config --quiet
docker compose -f identity/compose.identity.yml -f identity/compose.dev.yml --env-file identity/.env up -d

# Chạy kiểm tra tĩnh trước khi mở PR
bash identity/tests/verify-compose.sh
bash identity/tests/verify-realm-template.sh
bash apps/tests/verify-apps.sh
bash remote-access/tests/verify-remote-access.sh
bash tests/verify-tests.sh
```

### Khi file Compose gốc được tạo ở thư mục repo (Tuần 2–3)

```bash
cp .env.example .env              # điền giá trị cục bộ
docker compose config --quiet     # kiểm tra cấu hình
docker compose up -d              # khởi động
docker compose ps                 # trạng thái
docker compose logs -f <service>  # xem log
```

## Khi agent sửa code

- Đọc cấu hình và hợp đồng liên quan trước khi sửa; chỉ sửa trong phạm vi được yêu cầu.
- Hỏi trước khi xóa volume, dữ liệu, chứng chỉ CA hoặc thay đổi cấu trúc phân quyền.
- Chạy `docker compose config --quiet` và các script `verify-*.sh` của module liên quan sau khi sửa (xem `.agents/skills/verify-zero-trust/SKILL.md`).
- Báo rõ phần nào đã kiểm thử, phần nào chưa.

## Tiêu chí hoàn thành

- Người đúng quyền truy cập được; người trái quyền bị từ chối.
- Thu hồi quyền có hiệu lực, kể cả với phiên đang đăng nhập (ghi rõ độ trễ tối đa nếu có).
- Đăng nhập và truy cập được ghi log, không lộ thông tin nhạy cảm.
- Tài liệu được cập nhật đồng bộ; không có secret trong commit.

## Bộ Agent Skills của dự án

Toàn bộ quy trình thao tác cho AI đặt tại `.agents/skills/<tên-skill>/SKILL.md` (nạp theo nhu cầu), tách biệt với tài liệu đặc tả/hợp đồng trong `docs/`, `infra/`, `identity/` và `CONTRIBUTING.md`:

| Skill | Đường dẫn | Khi nào dùng |
|---|---|---|
| `implement-zero-trust-module` | `.agents/skills/implement-zero-trust-module/SKILL.md` | Dựng hoặc tích hợp module (`infra/`, `proxy/`, `apps/` SSO, `logging/`, `compose.yml` gốc) đúng khuôn mẫu và hợp đồng |
| `verify-zero-trust` | `.agents/skills/verify-zero-trust/SKILL.md` | Chạy bộ kiểm tra tĩnh (`verify-*.sh`), `docker compose config --quiet`, quét bí mật và kiểm tra đồng bộ tài liệu trước khi commit/mở PR |
| `review-zero-trust` | `.agents/skills/review-zero-trust/SKILL.md` | Review PR, diff hoặc nhánh trước khi merge vào `release/*` hay `main` |
| `run-security-tests` | `.agents/skills/run-security-tests/SKILL.md` | Chạy các ca kiểm thử CLI (`curl`, `openssl`, `nmap`, `k6`, quét log Loki), che dữ liệu nhạy cảm và xuất báo cáo vào `tests/results/` |

## Ranh giới giao việc (AI vs Thành viên)

- **Giao cho AI thực hiện:** soạn/cập nhật Compose, cấu hình Nginx/`oauth2-proxy`/Alloy/Loki, script render & `verify-*.sh`, chạy kiểm tra tĩnh, review bảo mật diff/PR, chạy ca kiểm thử CLI (khi có quyền truy cập lab) và đồng bộ tài liệu.
- **Thành viên trực tiếp phụ trách:** tạo và giữ bí mật trong `.env`/chứng chỉ CA cục bộ, chốt lựa chọn thiết kế mở (`CoreDNS` vs `dnsmasq`, mở/tắt redirect `:80`, STUN/TURN), chạy nghiệm thu trên VM thật, thao tác trình duyệt cho WebAuthn/TOTP/SSO, và duyệt/merge PR.
