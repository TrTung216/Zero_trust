# Quy ước đóng góp và làm việc nhóm (Contributing)

Tài liệu này áp dụng chung cho tất cả thành viên (TV1–TV5) và AI agent khi tạo nhánh, viết commit, đặt tên và mở Pull Request trong dự án Zero Trust.

## 1. Quy ước nhánh Git

| Nhánh | Tạo từ | Merge vào | Dùng cho |
|---|---|---|---|
| `main` | - | - | Bản ổn định để nộp, demo |
| `release/vX.Y` | `main` | `main` | Gom tính năng của một đợt |
| `feat/<tv>-<noi-dung>` | `release/*` | `release/*` | Tính năng mới |
| `bug-fix/<tv>-<noi-dung>` | `release/*` | `release/*` | Sửa lỗi trong đợt |
| `docs/<tv>-<noi-dung>` | `release/*` | `release/*` | Tài liệu, quy ước, hợp đồng |
| `hotfix/<noi-dung>` | `main` | `main`, rồi đưa về `release/*` | Lỗi gấp trên `main` |

- Mỗi tính năng hoặc nhóm tài liệu là một nhánh riêng; tên viết thường, không dấu, nối bằng dấu `-`.
- Phần `<tv>` chấp nhận **mã thành viên** (`tv1`–`tv5`) hoặc **tên thành viên viết thường không dấu** (ví dụ: `feat/tv2-mfa-totp`, `feat/nguyenminhduc-identity`, `docs/tv1-infra-contract`).
- Mọi thay đổi vào `main` và `release/*` đều đi qua Pull Request và cần ít nhất 1 thành viên khác duyệt. Không push thẳng, không `force push`.
- Chỉ mở PR từ `release/*` vào `main` sau khi đợt đó đã kiểm thử đạt yêu cầu.

## 2. Quy ước commit

Dạng chuẩn: `<loại>(<phạm vi>): <mô tả>`

- **Loại:** `feat`, `fix`, `docs`, `test`, `refactor`, `chore`.
- **Phạm vi:** `infra`, `identity`, `proxy`, `apps`, `remote-access`, `logging`, `tests`, `docs`.
- **Mô tả:** ngắn gọn (tối đa khoảng 72 ký tự), không dấu chấm cuối. Mỗi commit chỉ giải quyết một việc rõ ràng; có thể thêm body giải thích chi tiết các thay đổi nếu cần.

Ví dụ:
- `feat(identity): bật MFA bằng TOTP và WebAuthn`
- `docs(infra): bổ sung hợp đồng hạ tầng mạng và chứng chỉ TLS`
- `test(remote-access): kiểm tra ma trận ACL tối thiểu cho NetBird`

## 3. Quy ước đặt tên

| Đối tượng | Kiểu | Ví dụ |
|---|---|---|
| Biến môi trường | `UPPER_SNAKE_CASE` | `KEYCLOAK_CLIENT_SECRET` |
| Biến, hàm Bash/Python | `snake_case` | `user_name`, `check_access()` |
| Biến, hàm JavaScript | `camelCase` | `userName`, `checkAccess()` |
| Class | `PascalCase` | `AccessPolicy` |
| Hằng số | `UPPER_SNAKE_CASE` | `MAX_LOGIN_ATTEMPTS` |
| File, thư mục, service Compose | `kebab-case` | `oauth2-proxy`, `check-acl.sh` |
| Vai trò Keycloak, nhóm LDAP | `kebab-case` | `it-admin`, `developers` |

- Tên mã nguồn ưu tiên tiếng Anh, có nghĩa; hàm bắt đầu bằng động từ; biến đúng/sai bắt đầu bằng `is_`, `has_` (JavaScript: `is`, `has`).
- Tài liệu tiếng Việt trong `docs/` dùng `kebab-case` không dấu (ví dụ: `quan-tri-dinh-danh.md`, `ke-hoach-5-tuan-zero-trust.md`).
- Tên file do công cụ quy định (`README.md`, `AGENTS.md`, `CONTRIBUTING.md`, `REQUIREMENTS.md`, `SKILL.md`, file test chuẩn của framework) giữ theo chuẩn của công cụ đó.

## 4. Kiểm tra bắt buộc trước khi mở PR

1. Không commit file `.env`, mật khẩu, token, client secret, private key, chứng chỉ sinh cục bộ (`*.key`, `*.crt`), file `wg*.conf` hay file bắt gói tin (`*.pcap`).
2. Chạy kiểm tra cấu hình Docker Compose và script kiểm tra tĩnh trước khi mở PR (CI `.github/workflows/verify.yml` cũng sẽ tự động chạy bộ kiểm tra này trên PR vào `release/*` và `main`):
   - Chạy nhanh toàn bộ dự án: `bash tests/verify-all.sh`
   - Hoặc chạy riêng từng module: `identity/tests/verify-identity.sh` (khi stack đã chạy), `apps/tests/verify-apps.sh`, `remote-access/tests/verify-remote-access.sh`, `tests/verify-tests.sh`.
3. Nếu thay đổi phân quyền hoặc hợp đồng tích hợp, cập nhật đồng bộ [docs/phan-quyen.md](docs/phan-quyen.md), [tests/test-plan.md](tests/test-plan.md), [identity/keycloak/clients-contract.md](identity/keycloak/clients-contract.md) và [infra/infra-contract.md](infra/infra-contract.md) (tùy phạm vi ảnh hưởng).
4. Mở PR bằng mẫu [.github/pull_request_template.md](.github/pull_request_template.md) với tiêu đề theo quy ước commit.

> **Hỗ trợ bằng AI agent:** Repo đã cấu hình sẵn 4 skill chuẩn tại `.agents/skills/` (`implement-zero-trust-module`, `verify-zero-trust`, `review-zero-trust`, `run-security-tests`). Xem hướng dẫn sử dụng và ranh giới giao việc trong [AGENTS.md](AGENTS.md).
