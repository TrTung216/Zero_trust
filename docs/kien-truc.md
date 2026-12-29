# Kiến trúc hệ thống

Tên miền thử nghiệm: `*.corp.internal`. Quy hoạch IP lab, đường dẫn chứng chỉ, mạng Docker và chính sách cổng xem tại [infra/infra-contract.md](../infra/infra-contract.md); hợp đồng OIDC xem tại [identity/keycloak/clients-contract.md](../identity/keycloak/clients-contract.md).

## 1. Sơ đồ tổng thể

```mermaid
flowchart TB
    U[Nhân viên từ xa]

    subgraph INFRA[Hạ tầng nền]
        DNS[DNS nội bộ]
        CA[step-ca]
    end

    subgraph EDGE[Cổng truy cập]
        NG[Nginx :443]
        OP[oauth2-proxy]
        NB[NetBird dashboard, management, signal, relay]
    end

    subgraph ID[Vùng định danh]
        KC[Keycloak]
        LDAP[(OpenLDAP)]
        DB[(PostgreSQL)]
    end

    subgraph APP[Vùng ứng dụng]
        NC[Nextcloud]
        GT[Gitea]
        GF[Grafana]
    end

    subgraph LOG[Nhật ký và giám sát]
        AL[Grafana Alloy]
        LK[(Loki)]
    end

    subgraph HOST[Máy đích]
        DEV[dev-server]
        PROD[prod-server]
        RDP[office-desktop]
    end

    U -.->|Phân giải *.corp.internal| DNS
    U -->|HTTPS / gRPC / WS :443| NG
    U -.->|Đường hầm WireGuard wt0| HOST
    NG --> OP
    NG --> KC
    NG --> NB
    NG --> NC
    NG --> GT
    NG --> GF
    OP --> KC
    NB --> KC
    NB -.->|Chính sách ACL| HOST
    KC --> LDAP
    KC --> DB
    CA -.->|Chứng chỉ TLS & Root CA| NG
    AL -->|Thu log Docker & dịch vụ| LK
    GF -->|Truy vấn log| LK
```

## 2. Thành phần

| Thành phần | Vai trò | Mở ra cho người dùng |
|---|---|---|
| Nginx | Điểm vào duy nhất cho web và NetBird, kết thúc TLS | `443/tcp` (`80/tcp` chỉ redirect nếu bật) |
| DNS nội bộ | Phân giải `*.corp.internal` trong mạng lab | `53/udp`, `53/tcp` (nội bộ lab) |
| `oauth2-proxy` | Kiểm tra phiên và nhóm trước khi vào ứng dụng web | Qua Nginx |
| Keycloak | Định danh, MFA (TOTP/WebAuthn), cấp OIDC token | Qua Nginx (`auth.corp.internal`) |
| OpenLDAP, PostgreSQL | Lưu người dùng/nhóm và cơ sở dữ liệu ứng dụng | Không |
| Nextcloud, Gitea, Grafana | Ứng dụng nội bộ mẫu | Qua Nginx |
| NetBird (`dashboard`, `management`, `signal`, `relay`) | Quản trị thiết bị, đường hầm WireGuard và chính sách ACL SSH/RDP | Qua Nginx `:443` (`netbird.corp.internal`; không publish cổng riêng) |
| `step-ca` | CA nội bộ cấp chứng chỉ TLS và Root CA | Không |
| Grafana Alloy, Loki | Thu thập, lưu trữ nhật ký truy cập và sự kiện bảo mật tập trung | Không (xem qua Grafana) |

Mạng Docker chia thành `edge`, `identity`, `apps`, `data`. Máy đích là máy ảo riêng, cài NetBird agent (`wt0`); tường lửa `ufw` mặc định chặn chiều vào, chỉ mở SSH (`22`) hoặc RDP (`3389`) trên giao diện `wt0`.

> Lưu ý: Nếu triển khai vượt NAT ngoài môi trường lab cần kết nối P2P trực tiếp thay vì đi qua `netbird-relay`, mới cân nhắc mở thêm cổng STUN/TURN UDP (`3478/udp`); mặc định lab dùng `rels://netbird.corp.internal:443` qua Nginx.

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
    C->>M: Yêu cầu đăng nhập (qua Nginx :443)
    M-->>U: Chuyển tới Keycloak
    U->>K: Mật khẩu + MFA
    K-->>C: Token (kèm claim groups)
    C->>M: Đăng ký thiết bị bằng token
    M-->>C: Danh sách máy được phép theo nhóm
    C->>H: Đường hầm WireGuard (qua wt0)
    U->>H: SSH hoặc RDP
    H->>H: Xác thực tài khoản trên máy đích
```

## 4. Điểm cần kiểm chứng và ranh giới tin cậy khi triển khai

- **Tin cậy Root CA nội bộ:** Các container gọi HTTPS tới Keycloak (`oauth2-proxy`, `grafana`, `gitea`, `nextcloud`, `netbird-management`) phải phân giải được `*.corp.internal` và mount `root_ca.crt` (xem [infra/infra-contract.md](../infra/infra-contract.md)), không tắt kiểm tra TLS.
- **Phân quyền ở tầng ứng dụng & Keycloak:** Grafana, Gitea, Nextcloud phải giới hạn vai trò đúng [docs/phan-quyen.md](phan-quyen.md); với ứng dụng không qua `oauth2-proxy` (như Nextcloud) hoặc khi cần chặn ngay tại IdP, cấu hình kiểm tra vai trò theo client trên Keycloak.
- **Thu hồi phiên đang mở (Back-Channel Logout vs Cookie Refresh):**
  - Endpoint `/logout`, `/user/logout`, `/oauth2/sign_out` là đăng xuất trình duyệt (Front-Channel), **không phải** chuẩn OIDC Back-Channel Logout (nhận HTTP POST `logout_token`). Riêng Nextcloud (`user_oidc`) hỗ trợ back-channel logout trực tiếp.
  - Để đảm bảo thu hồi quyền có hiệu lực nhanh ở `TC-D04`, TV2 và TV3 cần kết hợp: (1) khóa user & xóa phiên trên Keycloak (`revoke-user.sh`), (2) thời hạn Access Token ngắn (`5 phút`), và (3) cấu hình `oauth2-proxy` với `--cookie-refresh` ngắn (ví dụ `1m`–`2m`) hoặc session store có kiểm tra lại token, đồng thời ghi nhận rõ độ trễ tối đa khi kiểm thử.
- **Đồng bộ nhóm Keycloak → NetBird:** TV4 dùng JWT Group Sync (`IdpManagerConfig.ManagerType = "none"`, claim `groups` chứa tên nhóm LDAP: `it-admins`, `developers`, `operations`, `office`, `interns`). Khi thu hồi quyền khẩn cấp (`TC-D05`), cần thực hiện cả khóa user trên Keycloak lẫn vô hiệu hóa/xóa peer trên NetBird (hoặc tách thêm client confidential `netbird-idp-sync` ở Tuần 3–4 nếu bật đồng bộ chủ động).
- **Ranh giới tin cậy kết nối OpenLDAP nội bộ:** Hiện `openldap` (`identity/compose.identity.yml`) chạy `LDAP_TLS: "false"` và chỉ mở cổng `389` nội bộ trong mạng Docker cách ly `identity` (chỉ có `keycloak` và `openldap`, không nối ra `edge` hay host). Đây là ngoại lệ nội bộ có chủ đích ở giai đoạn đầu; có thể nâng cấp sang LDAPS bằng chứng chỉ từ `step-ca` ở Tuần 3 nếu cần tăng mức bảo vệ lưu lượng nội bộ.
