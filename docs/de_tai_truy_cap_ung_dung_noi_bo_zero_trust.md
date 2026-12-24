# ĐỀ TÀI: XÂY DỰNG HỆ THỐNG TRUY CẬP ỨNG DỤNG NỘI BỘ TỪ XA THEO MÔ HÌNH ZERO TRUST

## 1. Mục tiêu sản phẩm

Xây dựng giải pháp để nhân viên làm việc từ xa truy cập ứng dụng nội bộ
thông qua một cổng đăng nhập duy nhất, có xác thực đa yếu tố (MFA) và
phân quyền theo vai trò.

Mỗi người dùng chỉ được phép truy cập đúng những ứng dụng đã được cấp
quyền, thay thế phương thức sử dụng VPN truyền thống vốn có thể cho phép
thiết bị truy cập vào phạm vi rộng của mạng nội bộ.

## 2. Nội dung sinh viên triển khai

### 2.1. Khảo sát hiện trạng và yêu cầu

-   Khảo sát các ứng dụng nội bộ đang được sử dụng.
-   Xác định các nhóm người dùng và nhu cầu truy cập của từng nhóm.
-   Tìm hiểu phương thức truy cập từ xa hiện tại và các rủi ro bảo mật.
-   Xây dựng bảng phân quyền người dùng -- vai trò -- ứng dụng.

### 2.2. Thiết kế kiến trúc hệ thống

-   Thiết kế kiến trúc tổng thể gồm:
    -   Máy chủ định danh.
    -   Cổng truy cập.
    -   Vùng chứa các ứng dụng nội bộ.
    -   CA nội bộ dùng để cấp chứng chỉ TLS.
-   Vẽ sơ đồ kiến trúc hệ thống.
-   Mô tả và vẽ luồng xác thực tương ứng với từng loại ứng dụng.

### 2.3. Triển khai hệ thống quản lý định danh với Keycloak

-   Cài đặt và cấu hình Keycloak.
-   Tạo người dùng, nhóm và vai trò.
-   Tích hợp, đồng bộ người dùng với LDAP hoặc Samba Active Directory.
-   Bật xác thực đa yếu tố (MFA) bằng:
    -   Mã TOTP.
    -   Khóa bảo mật WebAuthn.

### 2.4. Bảo vệ ứng dụng web nội bộ

-   Triển khai reverse proxy để kiểm tra danh tính người dùng.
-   Sử dụng Pomerium hoặc oauth2-proxy kết hợp với Nginx.
-   Tích hợp đăng nhập một lần (SSO -- Single Sign-On) cho ít nhất 3 ứng
    dụng nội bộ.
-   Các ứng dụng mẫu có thể sử dụng:
    -   Nextcloud.
    -   Gitea.
    -   Grafana.
    -   Hoặc các ứng dụng tương đương.

### 2.5. Cung cấp truy cập SSH/RDP có kiểm soát

-   Triển khai đường hầm truy cập từ xa bằng WireGuard hoặc NetBird tự
    cài đặt.
-   Thiết lập quyền truy cập theo từng nhóm người dùng và từng máy đích.
-   Chỉ cho phép kết nối tới máy chủ được cấp quyền, không mở quyền truy
    cập toàn bộ dải mạng nội bộ.

### 2.6. Xây dựng chính sách bảo mật và quản lý truy cập

-   Thiết lập chính sách phiên đăng nhập.
-   Cấu hình khóa tài khoản khi nhập sai mật khẩu nhiều lần.
-   Xây dựng quy trình cấp mới, thay đổi và thu hồi quyền truy cập.
-   Ghi nhật ký truy cập để phục vụ giám sát, kiểm tra và truy vết khi
    cần thiết.

### 2.7. Kiểm thử và đánh giá

Thực hiện các nội dung kiểm thử:

-   Kiểm tra khả năng truy cập trái quyền.
-   Kiểm tra việc sử dụng lại phiên đăng nhập cũ.
-   Kiểm tra khả năng chống dò mật khẩu.
-   Kiểm tra việc thu hồi quyền khi người dùng đang đăng nhập.
-   So sánh phạm vi mạng mà người dùng có thể nhìn thấy giữa giải pháp
    đề xuất và VPN truyền thống.
-   Đo thời gian đăng nhập và độ trễ truy cập ứng dụng.

## 3. Công nghệ dự kiến

  Thành phần                      Công nghệ
  ------------------------------- -----------------------------------------------------
  Quản lý định danh và truy cập   Keycloak
  Giao thức xác thực              OpenID Connect (OIDC) / SAML
  Dịch vụ thư mục                 LDAP hoặc Samba Active Directory
  Cổng truy cập ứng dụng          Pomerium hoặc oauth2-proxy
  Reverse proxy / Web server      Nginx
  Truy cập SSH/RDP từ xa          WireGuard hoặc NetBird tự cài đặt
  CA nội bộ                       step-ca
  Đóng gói và triển khai          Docker Compose
  Hệ điều hành máy chủ            Ubuntu Server
  Ứng dụng mẫu                    Nextcloud, Gitea, Grafana hoặc ứng dụng tương đương

## 4. Sản phẩm bàn giao

Sinh viên cần hoàn thiện và bàn giao các sản phẩm sau:

1.  Hệ thống có thể triển khai và vận hành bằng Docker Compose trên máy
    ảo.
2.  Sơ đồ kiến trúc tổng thể và sơ đồ luồng xác thực.
3.  Bảng phân quyền người dùng -- vai trò -- ứng dụng.
4.  Tập tin cấu hình phục vụ triển khai hệ thống.
5.  Ít nhất 3 ứng dụng nội bộ được tích hợp đăng nhập một lần (SSO).
6.  Báo cáo kiểm thử bảo mật và so sánh với phương thức VPN truyền
    thống.
7.  Hướng dẫn sử dụng dành cho người dùng cuối.
8.  Tài liệu quản trị và vận hành hệ thống.
9.  Video trình diễn (demo) các chức năng chính.

## 5. Nội dung doanh nghiệp có thể phối hợp

Doanh nghiệp có thể hỗ trợ sinh viên trong quá trình khảo sát, triển
khai và đánh giá thông qua các nội dung:

-   Cung cấp danh sách các loại ứng dụng nội bộ và nhóm người dùng;
    không cần cung cấp tài khoản thật.
-   Thống nhất bảng phân quyền, thời hạn phiên đăng nhập và phương thức
    xác thực đa yếu tố phù hợp với nhân viên.
-   Mời một số nhân viên sử dụng thử hệ thống bằng tài khoản giả lập và
    góp ý về trải nghiệm.
-   Góp ý quy trình cấp, thay đổi và thu hồi quyền khi nhân viên chuyển
    vị trí công tác hoặc nghỉ việc.

## 6. Kết quả kỳ vọng

Sau khi hoàn thành, hệ thống cần đáp ứng các yêu cầu chính:

-   Người dùng truy cập ứng dụng nội bộ thông qua một cổng đăng nhập
    thống nhất.
-   Hỗ trợ xác thực đa yếu tố và đăng nhập một lần.
-   Phân quyền truy cập theo vai trò, nhóm người dùng và từng ứng dụng.
-   Hạn chế người dùng chỉ truy cập đúng tài nguyên được cấp phép, thay
    vì mở quyền vào toàn bộ mạng nội bộ.
-   Hỗ trợ truy cập SSH/RDP có kiểm soát tới từng máy đích.
-   Có cơ chế quản lý phiên, khóa tài khoản, thu hồi quyền và ghi nhật
    ký.
-   Có tài liệu triển khai, quản trị, hướng dẫn sử dụng và kết quả kiểm
    thử rõ ràng.


## 7. Bảng phân công công việc

| Hạng mục | TV1 | TV2 | TV3 | TV4 | TV5 |
|---|---|---|---|---|---|
| **Truy cập từ xa Zero Trust** | Trưởng nhóm; khảo sát, kiến trúc, bảng phân quyền, CA nội bộ | Keycloak, đồng bộ LDAP/Samba AD, xác thực đa yếu tố | Reverse proxy và tích hợp đăng nhập một lần cho 3 ứng dụng | Truy cập SSH/RDP qua WireGuard/NetBird, chính sách theo nhóm | Nhật ký truy cập, kiểm thử bảo mật, so sánh VPN, tài liệu người dùng |
