# Khảo sát hiện trạng và yêu cầu

> **Kịch bản giả định** phục vụ đồ án môn học; không phải số liệu khảo sát từ doanh nghiệp thật.

## 1. Doanh nghiệp giả định

Một công ty phần mềm khoảng 30 nhân viên, một phần làm việc từ xa thường xuyên. Công ty tự vận hành các ứng dụng nội bộ và máy chủ.

| Nhóm người dùng | Số người |
|---|---|
| Quản trị hệ thống | 2 |
| Lập trình viên | 14 |
| Vận hành | 4 |
| Văn phòng (nhân sự, kế toán) | 7 |
| Thực tập sinh | 3 |

Hiện nhân viên truy cập từ xa bằng VPN với mật khẩu, chưa có MFA. Mỗi ứng dụng quản lý tài khoản riêng, việc cấp và thu hồi quyền làm thủ công.

## 2. Ứng dụng và tài nguyên nội bộ

| Tài nguyên | Công dụng | Giao thức | Tích hợp SSO | Độ nhạy cảm |
|---|---|---|---|---|
| Nextcloud | Chia sẻ tài liệu | HTTPS | OIDC | Cao |
| Gitea | Quản lý mã nguồn | HTTPS | OIDC | Cao |
| Grafana | Giám sát, dashboard | HTTPS | OIDC | Trung bình |
| Keycloak Admin | Quản trị định danh | HTTPS | Sẵn có | Rất cao |
| dev-server | Máy phát triển | SSH | Qua NetBird | Cao |
| prod-server | Máy vận hành | SSH | Qua NetBird | Rất cao |
| office-desktop | Máy văn phòng từ xa | RDP | Qua NetBird | Cao |

## 3. Nhóm người dùng và nhu cầu

| Nhóm | Nhu cầu |
|---|---|
| Quản trị hệ thống | Quản trị định danh, giám sát, SSH vào máy chủ |
| Lập trình viên | Mã nguồn, tài liệu, dashboard (chỉ xem), SSH vào dev-server |
| Vận hành | Giám sát, tài liệu, SSH vào prod-server |
| Văn phòng | Tài liệu, RDP vào office-desktop |
| Thực tập sinh | Tài liệu và mã nguồn được chia sẻ |

## 4. Truy cập từ xa hiện tại và rủi ro

VPN trong kịch bản cho phép thiết bị đã kết nối thấy cả dải mạng nội bộ.

| Rủi ro | Mức độ | Biện pháp đề xuất |
|---|---|---|
| Lộ mật khẩu là vào được mạng | Cao | MFA (TOTP, WebAuthn) |
| Máy nhiễm mã độc dò quét, lây sang máy khác | Cao | Chỉ mở đúng máy và cổng |
| Quyền thừa sau khi chuyển vị trí, nghỉ việc | Cao | Quản lý tập trung theo nhóm, quy trình thu hồi |
| Dò mật khẩu | Cao | Khóa tài khoản tạm thời |
| Phiên đăng nhập kéo dài hoặc bị đánh cắp | Trung bình | Phiên ngắn, cookie an toàn, thu hồi phiên |
| Không biết ai đã truy cập gì | Trung bình | Log tập trung |

## 5. Yêu cầu rút ra

**Chức năng:** một cổng đăng nhập; SSO cho ít nhất 3 ứng dụng; MFA; phân quyền theo nhóm; SSH/RDP tới từng máy; thu hồi quyền; ghi log.

**Phi chức năng:** toàn bộ web dùng HTTPS; mặc định từ chối; triển khai bằng Docker Compose; đo được thời gian đăng nhập và độ trễ.
