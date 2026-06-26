# Workflow

## Lần đầu (setup)
1. User mở project, bảo agent: *"Đọc `<toolbox>\AGENT_ENTRYPOINT.md` và setup cho project này."*
2. Agent detect stack, chạy `bootstrap.ps1 -Preset <preset>`.
3. Agent báo lại: tạo gì, merge gì, doctor thiếu gì.

## Mỗi task về sau
1. Đọc `AGENTS.md` + `.agent/tools.yml`.
2. Chọn tool nhỏ nhất (xem `tool-selection.md`).
3. Sửa code (nhỏ, reviewable).
4. `agent-check.ps1 -Fast` khi đang lặp; `agent-check.ps1` (full) trước khi báo xong.
5. `review-diff.ps1` để xem lại.
6. Xin phép user trước khi commit/push.

## Khi nào hỏi user
Bất cứ mục nào trong `ask_first` của `policy.yml`: commit, push, delete, global install,
migration, CI, security config, hoặc đụng file ngoài phạm vi task.
