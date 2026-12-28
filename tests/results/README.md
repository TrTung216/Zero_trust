# Kết quả kiểm thử (Test Results)

Thư mục này lưu kết quả kiểm thử do TV5 thực hiện ở Tuần 4 (bảng CSV, file Markdown tổng hợp, output `nmap`/`k6` đã làm sạch).

## Quy tắc lưu trữ

- Không commit mật khẩu, token, cookie phiên, file `.env`, file cấu hình WireGuard có private key (`wg*.conf`, `*.wg.conf`).
- Không commit file bắt gói tin (`*.pcap`, `*.pcapng`) và file tạm trong `tests/results/tmp/` (đã được chặn trong `.gitignore`).
- Đặt tên file theo dạng `YYYY-MM-DD-<nhom-test>.md` hoặc `.csv`, ví dụ: `2026-01-15-network-scope-comparison.md`.
