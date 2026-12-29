# Cách dùng: qa-test-case-generation

Viết bản nháp testcase từ PRD và design, kèm danh sách gap PRD ↔ design và câu hỏi cho BA. QC duyệt trước khi dùng.

## Gọi agent

Trong Claude Code, nhờ Claude gọi bằng tên agent, hoặc chỉ định `subagent_type: qa-test-case-generation`.
Mở session mới sau khi thêm/sửa agent để được nạp.

Ví dụ yêu cầu:
> Dùng agent qa-test-case-generation viết testcase cho `docs/prd-v1.0/01-fr01-dang-nhap/`, design: <link Figma có node-id>.

## Chuẩn bị

1. **PRD:** tách theo FR bằng skill `prd-breakdown`. Mỗi lần giao một FR.
2. **Figma:** mở file và plugin Figwright, đưa link có `node-id`. Không có Figma thì đưa screenshot hoặc wireframe.
3. **Testcase QC mẫu (nếu có):** đưa path để agent theo đúng giá trị `Group`, `Priority` và cách viết.

Hiện repo chưa có `docs/prd-v1.0/`; đưa path PRD thật khi giao việc.

## Output (trong folder FR)

| File | Dùng để |
|---|---|
| `testcase-draft.csv` | TC nháp, đúng cột của `testcase-parse`, mở được bằng Excel |
| `testcase-draft-rtm.csv` | Nối Req ID với BR/bước/field, cho `testcase-prd-compare` |
| `testcase-draft.md` | Gap PRD ↔ design, giả định, câu hỏi cho BA, phần chưa phủ |

Mã TC dạng `DRAFT_FR01.1` để không trùng mã `TC_01.x` của QC. Agent không ghi vào `testcase-csv/`.

## Kiểm độ phủ bản nháp

```bash
python3 .claude/skills/testcase-prd-compare/compare_fr.py \
  <FR>/index.md <FR>/testcase-draft.csv <FR>/testcase-draft-rtm.csv <FR>/testcase-draft-compare.md
```

Hook yêu cầu đọc `testcase-prd-compare/AGENT.md` trước. Script chỉ nối máy móc, `covered` không có nghĩa Expected đúng.

Lần đầu nên thử trên FR đã có testcase của QC, so hai bộ rồi mới dùng rộng.

## Lưu ý riêng cho repo này

- **PRD là nguồn chuẩn.** Lệch với design thì Expected theo PRD và ghi câu hỏi. PRD không nêu thì hỏi hoặc gắn `Inferred QA Risk`, không bịa.
- **Không đưa vào file:** token, mật khẩu, PII (số hợp đồng, SĐT, email thật).
- **Không tự commit/push:** hỏi trước; theo `isc-merge-request-rules`.
- **Việc khác dùng công cụ khác:** nhập testcase QC → `testcase-update`; đối chiếu code → `testcase-codebase-compare`; viết flow → `testcase-maestro-flow`.

## Cấu trúc

- `references/`: checklist độ phủ, giá trị biên, bỏ trùng, xem prototype URL
- `assets/`: template mặc định của bản gốc (agent dùng cột CSV ở trên thay cho template này)
- `examples/`: output mẫu của bản gốc
- `LICENSE`: MIT của tác giả gốc, giữ lại khi sao chép

## Nguồn chuẩn

Định nghĩa agent: [qa-test-case-generation.md](../../agents/qa-test-case-generation.md). Phần đầu viết riêng cho repo, phần sau giữ nguyên bản gốc [saleem-daqa/qa-test-case-generation](https://github.com/saleem-daqa/qa-test-case-generation) (commit `4b799d3`), chỉ đổi đường dẫn tài nguyên. Đọc `CLAUDE.md` của repo trước khi làm; trả lời bằng tiếng Việt.
