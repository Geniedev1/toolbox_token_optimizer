# Tool selection

Nguyên tắc: **chọn tool rẻ nhất giải quyết được task**, chỉ leo thang khi cần.

```
direct_read / search_code   ──►   pack_context
   (1-5 file, đã biết chỗ)         (cả module, cần context lớn / đưa sang web AI)
```

| Task | Tool nên dùng |
|---|---|
| Sửa 1 bug nhỏ, đã biết file | `direct_read` |
| Chưa biết code nằm đâu | `search_code` rồi `direct_read` |
| Phân tích kiến trúc 1 module | `pack_context` |
| Sau khi sửa code | `agent-check.ps1` (`-Fast` khi đang lặp) |
| Trước khi kết thúc | `review-diff.ps1` |

Đừng `pack_context` cho task chỉ đụng vài file — tốn token vô ích.
