## Mô tả
<!-- Thay đổi gì, vì sao -->

## Loại thay đổi
- [ ] feat
- [ ] fix / bug-fix / hotfix
- [ ] docs
- [ ] test
- [ ] refactor / chore

## Phạm vi
<!-- infra, identity, proxy, apps, remote-access, logging, tests, docs -->

## Cách kiểm thử
<!-- Các lệnh verify-*.sh / docker compose config --quiet / bước thực tế đã chạy và kết quả; ghi rõ phần chưa kiểm thử được -->

## Ảnh chụp / log (nếu có)
<!-- Che mật khẩu, token, cookie -->

## Checklist
- [ ] Đúng nhánh đích (`release/*`; chỉ `release/*` và `hotfix/*` vào `main`)
- [ ] Tên nhánh, commit, biến, hàm, file đúng quy ước trong `CONTRIBUTING.md`
- [ ] Không có secret, khóa riêng, `wg*.conf` hay file `.env`
- [ ] Đã chạy script kiểm tra tĩnh (`verify-*.sh`) / `docker compose config --quiet` (nếu có sửa Compose)
- [ ] Đã đối chiếu hợp đồng liên module (`infra/infra-contract.md`, `identity/keycloak/clients-contract.md`) nếu liên quan
- [ ] Đã cập nhật tài liệu (nếu cần)
- [ ] Đổi phân quyền thì đã cập nhật `docs/phan-quyen.md` và `tests/test-plan.md`
