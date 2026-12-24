# Bảng phân quyền



## 1. Người dùng, nhóm, vai trò

Tài khoản đều là giả lập. Nhóm nằm trong LDAP, đồng bộ sang Keycloak và gán vai trò.

| Người dùng mẫu | Nhóm LDAP | Vai trò Keycloak |
|---|---|---|
| admin01 | it-admins | it-admin |
| dev01 | developers | developer |
| ops01 | operations | operator |
| office01 | office | office-staff |
| intern01 | interns | intern |

## 2. Vai trò và ứng dụng

"-" nghĩa là bị từ chối.

| Vai trò | Nextcloud | Gitea | Grafana | Keycloak Admin |
|---|---|---|---|---|
| it-admin | Quản trị | Quản trị | Admin | Toàn quyền |
| developer | Người dùng | Người dùng | Viewer | - |
| operator | Người dùng | - | Editor | - |
| office-staff | Người dùng | - | - | - |
| intern | Người dùng (được chia sẻ) | Người dùng (được chia sẻ) | - | - |

## 3. Vai trò và máy đích

| Vai trò | dev-server (SSH 22) | prod-server (SSH 22) | office-desktop (RDP 3389) |
|---|---|---|---|
| it-admin | Cho phép | Cho phép | Cho phép |
| developer | Cho phép | - | - |
| operator | - | Cho phép | - |
| office-staff | - | - | Cho phép |
| intern | - | - | - |

## 4. Chính sách đề xuất

| Chính sách | Giá trị |
|---|---|
| MFA | Bắt buộc mọi người; it-admin dùng WebAuthn |
| Phiên SSO không hoạt động / tối đa | 30 phút / 8 giờ |
| Access token | 5 phút |
| Khóa tài khoản | Sai 5 lần, khóa 15 phút |
