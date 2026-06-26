# AGENT_ENTRYPOINT.md

> Đây là "manual cho agent". User sẽ bảo bạn (Codex/Claude/agent khác) đọc file này
> đầu tiên để **setup toolbox vào project hiện tại**.
> Đọc kỹ toàn bộ trước khi hành động.

---

## 0. Bạn đang làm gì

Bạn KHÔNG sửa code nghiệp vụ. Nhiệm vụ duy nhất ở bước này là **cài bộ toolbox**
vào project mà user đang mở, bằng cách chạy script bootstrap (hoặc copy thủ công nếu
script lỗi).

Kết quả mong đợi sau khi xong:

```text
<project>/
├── AGENTS.md            (tạo mới nếu chưa có, MERGE nếu đã có)
├── CLAUDE.md            (tạo mới nếu chưa có, MERGE nếu đã có)
├── .repomixignore       (tạo nếu chưa có)
└── .agent/
    ├── tools.yml
    ├── policy.yml
    ├── preset.yml       (preset đã chọn, vd java-spring)
    ├── context/         (rỗng, nơi chứa context pack)
    └── scripts/
        ├── doctor.ps1
        ├── pack-context.ps1
        ├── agent-check.ps1
        ├── review-diff.ps1
        └── safe-git.ps1
```

---

## 1. Nguyên tắc bắt buộc (đọc trước khi làm)

- **KHÔNG** sửa source code nghiệp vụ của project.
- **KHÔNG** chạy `git commit`, `git push`, hay bất kỳ lệnh git thay đổi lịch sử nào.
- **KHÔNG** overwrite file `AGENTS.md` / `CLAUDE.md` đã tồn tại. Phải **backup** rồi **merge**.
- **KHÔNG** cài package global (npm -g, choco, ...) mà không hỏi user trước.
- **KHÔNG** clone source của repomix/gitingest/code2prompt vào project user.
- Nếu nghi ngờ một hành động có thể phá hỏng gì đó → **dừng và hỏi user**.

---

## 2. Quy trình setup (làm theo thứ tự)

### Bước 1 — Xác định vị trí toolbox và project
- Toolbox = thư mục chứa file này (vd `D:\tools\agent-toolbox`).
- Project = thư mục làm việc hiện tại của user (`pwd`).
- Nếu hai cái trùng nhau → báo user, không tự setup vào chính toolbox.

### Bước 2 — Detect stack của project
Kiểm tra sự tồn tại của các file đặc trưng để chọn preset:

| Tín hiệu | Preset |
|---|---|
| `pom.xml` hoặc `build.gradle` + `src/main/java` | `java-spring` |
| `package.json` | `node` |
| không khớp gì | `generic` |

Nếu user đã chỉ định preset trong prompt → ưu tiên cái user nói.

### Bước 3 — Chạy bootstrap
Từ thư mục project, chạy:

```powershell
& <toolbox>\scripts\bootstrap.ps1 -Preset <preset> -ProjectPath .
```

Ví dụ:

```powershell
& D:\tools\agent-toolbox\scripts\bootstrap.ps1 -Preset java-spring -ProjectPath .
```

Bootstrap sẽ tự: tạo `.agent/`, copy scripts + tools.yml + policy.yml + preset,
backup-then-merge AGENTS.md/CLAUDE.md, tạo `.repomixignore`, rồi chạy doctor.

> Nếu bootstrap lỗi (vd execution policy chặn .ps1), KHÔNG ép chạy bằng cách hạ
> security. Báo user và đề nghị copy thủ công theo cấu trúc ở mục 0.

### Bước 4 — Verify
- Kiểm tra `.agent/` đã có đủ file như mục 0.
- Đọc lại `AGENTS.md` để chắc phần merge không làm hỏng nội dung cũ.

### Bước 5 — Báo cáo lại cho user
Tóm tắt ngắn gọn:
- Preset đã chọn (và lý do detect).
- File nào được tạo mới, file nào được merge (và backup nằm đâu).
- Kết quả `doctor` (môi trường thiếu gì).
- Việc gì cần user quyết (vd: thiếu Java, hoặc muốn cài global package).

---

## 3. Sau khi setup xong

Từ giờ user chỉ cần prompt task bình thường. Khi làm task, bạn phải:
1. Đọc `AGENTS.md` của project (quy tắc làm việc).
2. Đọc `.agent/tools.yml` để chọn tool nhỏ nhất phù hợp.
3. Tôn trọng `.agent/policy.yml` (xin phép trước các hành động nhạy cảm).

> Lưu ý quan trọng: `tools.yml` và `policy.yml` là **ý định/hướng dẫn**, không phải
> hàng rào kỹ thuật. Hàng rào cưỡng chế thật sự (chặn lệnh nguy hiểm) nằm ở
> `.claude/settings.json` permissions + hooks của Claude Code. Xem `docs/safety-rules.md`.
