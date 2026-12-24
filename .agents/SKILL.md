---
name: quy-trinh-zero-trust
description: Quy trình viết code, sửa lỗi, review và dùng Git cho dự án Zero Trust. Dùng khi thêm tính năng, cấu hình dịch vụ, sửa lỗi, review PR hoặc diff, tạo nhánh, viết commit, đặt tên biến, hàm, file, kể cả yêu cầu ngắn như "làm phần này", "nó bị lỗi" hay "xem giúp thay đổi này".
---

# Quy trình dự án Zero Trust

## Phần A: Làm tính năng và sửa lỗi

Người dùng có thể không đọc hết code, nên phải làm từng bước nhỏ và kiểm chứng được.

### Trước khi viết

1. Đọc `AGENTS.md`, mục quy ước bên dưới và tài liệu liên quan trong `docs/`.
2. Kiểm tra nhánh hiện tại. Không code trên `main` hay `release/*`; tạo `feat/...` hoặc `bug-fix/...`.
3. Nói ngắn gọn sẽ sửa file nào, làm gì, kiểm tra bằng cách nào. Chờ đồng ý nếu đụng tới phân quyền, xác thực, mạng, chứng chỉ hoặc dữ liệu.

### Khi viết

- Mỗi lần một thay đổi nhỏ; không sửa ngoài phạm vi.
- Dùng đúng phiên bản đang khai báo trong repo. Không chắc tên biến hay tùy chọn thì tra tài liệu chính thức, không đoán.
- Không thêm dịch vụ, thư viện mới khi chưa hỏi.

### Khi gặp lỗi

- Đọc log, nêu nguyên nhân dự đoán và bằng chứng trước khi sửa.
- Không chữa lỗi bằng cách tắt TLS, tắt MFA, mở cổng ra host, dùng wildcard redirect URI, cấp quyền All hay chạy `privileged`.
- Thử 2 lần vẫn lỗi thì dừng, tóm tắt những gì đã thử và hỏi lại.

### Sau khi viết

1. Chạy kiểm tra thật (`docker compose config --quiet`, xem log, thử người đúng quyền và trái quyền). Chưa chạy được thì nói rõ, không báo là xong.
2. Giải thích bằng tiếng Việt dễ hiểu: đã đổi gì, vì sao, người dùng tự kiểm tra thế nào.
3. Commit theo quy ước và soạn nội dung PR theo `.github/pull_request_template.md`. Chỉ đánh dấu mục đã thực sự làm.
4. Hỏi trước khi push, xóa volume hoặc chạy lệnh không hoàn tác được.

## Phần B: Review

### Cách làm

1. Đọc `AGENTS.md`, và `docs/phan-quyen.md` nếu có.
2. Lấy phạm vi thay đổi: `git diff <nhánh-đích>...HEAD` (nhánh đích thường là `release/*`; hoặc diff/PR được chỉ định). Đọc thêm file liên quan khi diff chưa đủ ngữ cảnh.
3. Kiểm tra theo danh sách dưới, chỉ với phần thay đổi có liên quan.
4. Chỉ báo cáo, không tự sửa trừ khi được yêu cầu.

### Danh sách kiểm tra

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

### Định dạng báo cáo

Mỗi phát hiện ghi: mức độ, `file:dòng`, vấn đề, hậu quả, cách sửa.

- **Chặn merge:** lộ secret, vượt quyền, đi vòng xác thực.
- **Nên sửa:** cấu hình yếu, thiếu kiểm thử hoặc tài liệu.
- **Góp ý:** dễ đọc, đặt tên.

Kết thúc bằng kết luận (được merge hay chưa) và những phần chưa kiểm tra được. Không có vấn đề thì nói rõ, không bịa thêm.

## Phần C: Quy ước

### Quy ước Git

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

### Quy ước commit

Dạng `<loại>(<phạm vi>): <mô tả>`.

- Loại: `feat`, `fix`, `docs`, `test`, `refactor`, `chore`.
- Phạm vi: `infra`, `identity`, `proxy`, `apps`, `remote-access`, `logging`, `tests`, `docs`.
- Mô tả ngắn (khoảng 72 ký tự), không dấu chấm cuối. Mỗi commit một việc.

Ví dụ: `feat(identity): bật MFA bằng TOTP`

### Đặt tên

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

### Mở PR

Dùng mẫu `.github/pull_request_template.md`, tiêu đề theo quy ước commit.