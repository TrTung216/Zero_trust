# Kiến trúc hệ thống

Tên miền thử nghiệm: `*.corp.internal`.

## 1. Sơ đồ tổng thể

```mermaid
flowchart TB
    U[Nhân viên từ xa]

    subgraph EDGE[Cổng truy cập]
        NG[Nginx :443]
        OP[oauth2-proxy]
        NB[NetBird management, signal, relay]
    end

    subgraph ID[Vùng định danh]
        KC[Keycloak]
        LDAP[(LDAP)]
        DB[(PostgreSQL)]
    end

    subgraph APP[Vùng ứng dụng]
        NC[Nextcloud]
        GT[Gitea]
        GF[Grafana]
    end

    subgraph HOST[Máy đích]
        DEV[dev-server]
        PROD[prod-server]
        RDP[office-desktop]
    end

    CA[step-ca]

    U -->|HTTPS| NG
    U -->|Đăng ký thiết bị| NB
    U -.->|Đường hầm WireGuard| HOST
    NG --> OP
    NG --> KC
    NG --> NC
    NG --> GT
    NG --> GF
    OP --> KC
    NB --> KC
    NB -.->|Chính sách| HOST
    KC --> LDAP
    KC --> DB
    CA -.->|Chứng chỉ TLS| NG
```

## 2. Thành phần

| Thành phần | Vai trò | Mở ra cho người dùng |
|---|---|---|
| Nginx | Điểm vào web, kết thúc TLS | 443 |
| oauth2-proxy | Kiểm tra phiên và nhóm trước khi vào ứng dụng | Qua Nginx |
| Keycloak | Định danh, MFA, cấp token | Qua Nginx |
| LDAP, PostgreSQL | Lưu người dùng và dữ liệu Keycloak | Không |
| Nextcloud, Gitea, Grafana | Ứng dụng nội bộ | Qua Nginx |
| NetBird | Đường hầm và chính sách SSH/RDP | Cổng riêng của NetBird |
| step-ca | CA nội bộ | Không |

Mạng Docker chia thành `edge`, `identity`, `apps`, `data`. Máy đích là máy ảo riêng, có cài NetBird agent; tường lửa chỉ nhận SSH/RDP qua giao diện NetBird.

## 3. Luồng xác thực

### 3.1. Web qua cổng kiểm tra (Grafana, Gitea)

```mermaid
sequenceDiagram
    actor U as Người dùng
    participant N as Nginx
    participant P as oauth2-proxy
    participant K as Keycloak
    participant A as Ứng dụng
    U->>N: Mở ứng dụng
    N->>P: auth_request (kèm nhóm được phép)
    P-->>N: 401 chưa đăng nhập
    N-->>U: Chuyển tới oauth2-proxy rồi Keycloak
    U->>K: Mật khẩu + MFA
    K-->>U: Chuyển về kèm authorization code
    U->>P: Gọi callback
    P->>K: Đổi code lấy token
    K-->>P: ID token, access token
    P-->>U: Cookie phiên
    U->>N: Mở lại ứng dụng
    N->>P: auth_request
    alt Đúng nhóm
        P-->>N: 202
        N->>A: Chuyển tiếp
        A->>K: OIDC riêng của ứng dụng (dùng phiên SSO sẵn có)
        A-->>U: Nội dung theo vai trò
    else Sai nhóm
        P-->>N: 403
        N-->>U: Từ chối
    end
```

### 3.2. Web dùng OIDC của ứng dụng (Nextcloud)

```mermaid
sequenceDiagram
    actor U as Người dùng
    participant A as Nextcloud (sau Nginx)
    participant K as Keycloak
    U->>A: Mở ứng dụng
    A-->>U: Chuyển tới Keycloak
    U->>K: Đăng nhập + MFA (bỏ qua nếu còn phiên SSO)
    K->>K: Kiểm tra vai trò được dùng client
    K-->>U: Authorization code
    U->>A: Gọi callback
    A->>K: Đổi code lấy token
    K-->>A: Token
    A-->>U: Tạo phiên
```

Nextcloud không đi qua `auth_request` để tránh lỗi ứng dụng đồng bộ. Đây là ngoại lệ có chủ đích.

### 3.3. SSH/RDP

```mermaid
sequenceDiagram
    actor U as Người dùng
    participant C as NetBird client
    participant M as NetBird management
    participant K as Keycloak
    participant H as Máy đích
    U->>C: Kết nối
    C->>M: Yêu cầu đăng nhập
    M-->>U: Chuyển tới Keycloak
    U->>K: Mật khẩu + MFA
    K-->>C: Token
    C->>M: Đăng ký thiết bị bằng token
    M-->>C: Danh sách máy được phép theo nhóm
    C->>H: Đường hầm WireGuard
    U->>H: SSH hoặc RDP
    H->>H: Xác thực tài khoản trên máy đích
```

## 4. Điểm cần kiểm chứng khi triển khai

- Các container gọi Keycloak phải phân giải được tên miền và tin cậy CA gốc.
- Grafana, Gitea, Nextcloud phải tự giới hạn vai trò theo bảng phân quyền; Keycloak chặn theo client bằng authentication flow riêng.
- Khóa user trên Keycloak chưa chắc kết thúc phiên đang mở ở ứng dụng và NetBird; phải kiểm thử riêng.
- TV4 xác nhận cách đồng bộ nhóm từ Keycloak sang NetBird theo phiên bản được chọn.
