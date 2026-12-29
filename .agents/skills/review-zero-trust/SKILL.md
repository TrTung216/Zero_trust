---
name: review-zero-trust
description: Review thay đổi code, cấu hình và tài liệu của dự án Zero Trust (Compose, Keycloak, LDAP, Nginx, oauth2-proxy, NetBird, logging, tests). Dùng khi được yêu cầu review, kiểm tra pull request, diff hoặc nhánh trước khi merge, kể cả khi người dùng chỉ nói "xem giúp thay đổi này".
---

# Review dự án Zero Trust

## Cách làm

1. Đọc `AGENTS.md`, `CONTRIBUTING.md`, và các tài liệu liên quan đến phạm vi diff (`docs/phan-quyen.md`, `docs/kien-truc.md`, `infra/infra-contract.md`, `identity/keycloak/clients-contract.md`).
2. Lấy phạm vi thay đổi: `git diff <nhánh-đích>...HEAD` (nhánh đích thường là `release/*`; hoặc diff/PR được chỉ định). Đọc thêm file liên quan khi diff chưa đủ ngữ cảnh.
3. Kiểm tra theo danh sách dưới, chỉ áp dụng cho phần thay đổi có liên quan.
4. Chỉ báo cáo phát hiện, không tự sửa trừ khi người dùng yêu cầu.

## Danh sách kiểm tra

**Bí mật**
- Không có mật khẩu, token, client secret, khóa riêng, `.env`, `wg*.conf` hay secret cứng trong diff hoặc file export/template realm/management.
- Nếu lộ secret: yêu cầu xoay/thay secret mới ngay, vì xóa file không xóa khỏi lịch sử Git. Không chép giá trị secret vào báo cáo.

**Compose và mạng**
- Ứng dụng, database, LDAP, Keycloak, NetBird, Loki không publish cổng ra host; toàn bộ web/NetBird đi qua Nginx `:443` trên mạng `edge` (đối chiếu `infra/infra-contract.md`).
- Image có phiên bản cụ thể, không dùng `:latest`; không dùng `privileged: true`. Không mount `docker.sock` ngoại trừ riêng `grafana-alloy` ở chế độ chỉ đọc (`/var/run/docker.sock:ro` hoặc `/var/lib/docker/containers:ro`) nếu cần thu log Docker.
- Ngoại lệ có chủ đích: stack đối chứng trong `tests/vpn-baseline/` được phép mở cả dải mạng `10.99.0.0/24`, publish cổng WireGuard UDP và dùng `cap_add: [NET_ADMIN, SYS_MODULE]` + `/lib/modules:ro`, nhưng tuyệt đối không nối vào mạng `edge`, `identity`, `apps`, `data`.

**Định danh**
- Redirect URI cố định, không dùng wildcard `*`.
- MFA bắt buộc (`it-admin` dùng WebAuthn, nhóm khác dùng TOTP); có khóa tài khoản tạm thời và thời hạn phiên đúng `docs/phan-quyen.md`.
- Khớp hợp đồng trong `identity/keycloak/clients-contract.md` (client ID, redirect URI, claim `groups` và `roles`, public vs confidential client).

**Proxy**
- Mọi đường dẫn web được bảo vệ đều qua `auth_request`. Ngoại lệ có chủ đích: Nextcloud dùng OIDC trực tiếp (xem `docs/kien-truc.md`).
- Header danh tính từ client (`X-Auth-Request-*`, `X-Forwarded-User`, v.v.) bị xóa hoặc ghi đè bởi Nginx.
- Giới hạn truy cập theo nhóm (`groups`), không chỉ kiểm tra đã đăng nhập.
- Không tắt kiểm tra TLS (`curl -k`, `insecure_skip_verify`, `ssl_insecure_skip_verify`, `proxy_ssl_verify off`).

**Truy cập từ xa**
- Chính sách NetBird cấp theo nhóm, máy đích, giao thức và cổng cụ thể; mặc định từ chối (`DisableDefaultPolicy: true`), không có luật `All -> All`, không mở dải CIDR, nhóm `interns` không có rule nào.
- Máy đích bật `ufw` chỉ cho phép SSH/RDP qua giao diện NetBird (`wt0`).

**Log và kiểm thử**
- Log không chứa token, cookie, mật khẩu, client secret dạng rõ.
- Đổi phân quyền thì có cập nhật đồng bộ cấu hình, `docs/phan-quyen.md` và bài kiểm thử trái quyền trong `tests/test-plan.md`.
- Các script kiểm tra tĩnh (`verify-*.sh`) của module bị thay đổi phải chạy đạt; ghi rõ phần chưa kiểm thử được (ví dụ chưa chạy trên Docker/VM thật).

**Quy ước**
- Tên nhánh, commit, đặt tên file/biến/hàm và mẫu PR tuân thủ `CONTRIBUTING.md`.

## Định dạng báo cáo

Mỗi phát hiện ghi rõ: **mức độ**, `file:dòng`, **vấn đề**, **hậu quả**, **cách sửa**.

- **Chặn merge:** lộ secret, vượt quyền, đi vòng xác thực, tắt kiểm tra TLS, phá hỏng hợp đồng tích hợp.
- **Nên sửa:** cấu hình yếu, lệch tài liệu/hợp đồng, thiếu kiểm thử hoặc script verify lỗi.
- **Góp ý:** dễ đọc, đặt tên, cấu trúc tài liệu.

Kết thúc bằng kết luận (**được merge** hay **chưa được merge**) và liệt kê rõ những phần chưa kiểm tra được. Không có vấn đề thì nói rõ, không bịa thêm.
