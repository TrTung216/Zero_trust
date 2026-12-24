---
name: review-zero-trust
description: Review thay đổi code và cấu hình của dự án Zero Trust (Compose, Keycloak, LDAP, Nginx, oauth2-proxy, NetBird, logging). Dùng khi được yêu cầu review, kiểm tra pull request, diff hoặc nhánh trước khi merge, kể cả khi người dùng chỉ nói "xem giúp thay đổi này". Cũng dùng khi tạo nhánh, viết commit, mở PR hoặc đặt tên biến, hàm, file trong dự án này.
---

# Review dự án Zero Trust

## Cách làm

1. Đọc `AGENTS.md`, và `docs/phan-quyen.md` nếu có.
2. Lấy phạm vi thay đổi: `git diff <nhánh-đích>...HEAD` (nhánh đích thường là `release/*`; hoặc diff/PR được chỉ định). Đọc thêm file liên quan khi diff chưa đủ ngữ cảnh.
3. Kiểm tra theo danh sách dưới, chỉ với phần thay đổi có liên quan.
4. Chỉ báo cáo, không tự sửa trừ khi được yêu cầu.

## Danh sách kiểm tra

**Bí mật**
- Không có mật khẩu, token, client secret, khóa riêng, `.env` trong diff hay file export realm.
- Nếu lộ secret: yêu cầu thay secret mới, vì xóa file không xóa khỏi lịch sử Git. Không chép giá trị secret vào báo cáo.

**Compose và mạng**
- Ứng dụng, database, LDAP không publish cổng ra host.
- Image có phiên bản cụ thể; không dùng `privileged` hoặc mount Docker socket khi không cần.

**Định danh**
- Redirect URI cụ thể, không dùng `*`.
- MFA bắt buộc; có khóa tài khoản và thời hạn phiên.

**Proxy**
- Mọi đường dẫn được bảo vệ đều qua `auth_request`. Ngoại lệ: Nextcloud dùng OIDC riêng (xem `docs/kien-truc.md`).
- Header danh tính từ client bị ghi đè hoặc xóa.
- Giới hạn theo nhóm, không chỉ cần đăng nhập.
- Không tắt kiểm tra TLS.

**Truy cập từ xa**
- Chính sách NetBird theo nhóm, máy đích, cổng; không có luật All tới All hay cả dải mạng.

**Log và kiểm thử**
- Log không chứa token, cookie, mật khẩu.
- Đổi phân quyền thì có cập nhật tài liệu và bài kiểm thử trái quyền.

Cấu hình VPN truyền thống trong `tests/` được phép mở dải mạng để so sánh.

**Quy ước**
- Tên nhánh, commit, PR và cách đặt tên đúng các mục bên dưới.

## Quy ước Git

| Nhánh | Tạo từ | Merge vào | Dùng cho |
|---|---|---|---|
| `main` | - | - | Bản ổn định để nộp, demo |
| `release/vX.Y` | `main` | `main` | Gom tính năng của một đợt |
| `feat/<tv>-<noi-dung>` | `release/*` | `release/*` | Tính năng mới |
| `bug-fix/<tv>-<noi-dung>` | `release/*` | `release/*` | Sửa lỗi trong đợt |
| `docs/<tv>-<noi-dung>` | `release/*` | `release/*` | Tài liệu |
| `hotfix/<noi-dung>` | `main` | `main`, rồi đưa về `release/*` | Lỗi gấp trên `main` |

- Mỗi tính năng một nhánh; tên viết thường, không dấu, nối bằng `-`. Ví dụ: `feat/tv2-mfa-totp`.
- Mọi thay đổi vào `main` và `release/*` đều qua PR, cần ít nhất 1 người khác duyệt. Không push thẳng, không force push.
- Chỉ mở PR `release/*` vào `main` khi đợt đó đã kiểm thử xong.

## Quy ước commit

Dạng `<loại>(<phạm vi>): <mô tả>`.

- Loại: `feat`, `fix`, `docs`, `test`, `refactor`, `chore`.
- Phạm vi: `infra`, `identity`, `proxy`, `apps`, `remote-access`, `logging`, `tests`, `docs`.
- Mô tả ngắn (khoảng 72 ký tự), không dấu chấm cuối. Mỗi commit một việc.

Ví dụ: `feat(identity): bật MFA bằng TOTP`

## Đặt tên

| Đối tượng | Kiểu | Ví dụ |
|---|---|---|
| Biến môi trường | `UPPER_SNAKE_CASE` | `KEYCLOAK_CLIENT_SECRET` |
| Biến, hàm Bash/Python | `snake_case` | `user_name`, `check_access()` |
| Biến, hàm JavaScript | `camelCase` | `userName`, `checkAccess()` |
| Class | `PascalCase` | `AccessPolicy` |
| Hằng số | `UPPER_SNAKE_CASE` | `MAX_LOGIN_ATTEMPTS` |
| File, thư mục, service Compose | `kebab-case` | `oauth2-proxy`, `check-acl.sh` |
| Vai trò Keycloak, nhóm LDAP | `kebab-case` | `it-admin`, `developers` |

- Tên bằng tiếng Anh, có nghĩa; hàm bắt đầu bằng động từ; biến đúng/sai bắt đầu bằng `is_`, `has_` (JavaScript: `is`, `has`).
- Tên do công cụ quy định (`SKILL.md`, `README.md`, file test Python) giữ theo chuẩn của công cụ đó.

## Mở PR

Dùng mẫu `.github/pull_request_template.md`, tiêu đề theo quy ước commit.

## Định dạng báo cáo

Mỗi phát hiện ghi: mức độ, `file:dòng`, vấn đề, hậu quả, cách sửa.

- **Chặn merge:** lộ secret, vượt quyền, đi vòng xác thực.
- **Nên sửa:** cấu hình yếu, thiếu kiểm thử hoặc tài liệu.
- **Góp ý:** dễ đọc, đặt tên.

Kết thúc bằng kết luận (được merge hay chưa) và những phần chưa kiểm tra được. Không có vấn đề thì nói rõ, không bịa thêm.
