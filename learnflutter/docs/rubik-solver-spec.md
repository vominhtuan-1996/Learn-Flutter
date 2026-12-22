# Spec — Rubik Solver (chụp 6 mặt → ghép ma trận → lời giải)

Trạng thái: **đã chốt, đã code MVP** · Ngày: 2026-12-22

## 1. Mục tiêu

Tool trong app LearnFlutter: người dùng chụp lần lượt 6 mặt của khối Rubik 3×3 thật; app nhận màu 54 ô, ghép thành trạng thái khối (ma trận facelet), kiểm tra hợp lệ, giải và hướng dẫn từng bước xoay cho đến khi khối về trạng thái đã giải.

Ngoài phạm vi: Rubik 4×4/2×2, nhận diện realtime dạng AR đè lên khối, chế độ thi tốc độ.

## 2. Luồng người dùng

1. **Hướng dẫn**: cầm khối theo quy ước (mặt trắng lên trên, mặt xanh lá hướng vào camera).
2. **Quét 6 mặt** (stepper 6 bước): camera preview + khung lưới 3×3. Mỗi bước ghi rõ mặt cần chụp và mặt nào phải ở phía trên (ví dụ "Mặt F – xanh lá, trắng ở trên"). Màu nhận được hiện trực tiếp trong 9 ô; bấm Chụp để chốt, có thể Chụp lại.
3. **Duyệt lại**: hiện sơ đồ khối trải phẳng (hình chữ thập). Chạm vào một ô để sửa màu nếu nhận sai. Ô hoặc mặt nghi sai được tô viền đỏ.
4. **Giải**: chạy solver trong isolate, có loading.
5. **Hướng dẫn xoay**: danh sách nước đi (ký hiệu Singmaster: `R U R' U2 …`), nút Trước/Sau, khối 3D xoay theo từng nước, bộ đếm `bước 5/21`.

## 3. Quy ước ma trận (lõi của "ghép lại")

- Trạng thái = chuỗi **54 facelet** theo thứ tự chuẩn Kociemba: `U1..U9 R1..R9 F1..F9 D1..D9 L1..L9 B1..B9`. Mỗi mặt là ma trận 3×3, chỉ số theo hàng, trái sang phải, trên xuống dưới, **nhìn thẳng vào mặt đó**.
- Màu được quy về tên mặt nhờ **ô tâm**: tâm mặt nào màu gì thì màu đó là mặt đó. Vì vậy không cần biết trước bảng màu của khối.
- Hướng cầm khi chụp từng mặt (để ma trận chụp được khớp thẳng với chỉ số, không cần xoay):

  | Bước | Mặt | Hướng vào camera | Ở phía trên |
  |---|---|---|---|
  | 1 | F | xanh lá | trắng (U) |
  | 2 | R | đỏ | trắng (U) |
  | 3 | B | xanh dương | trắng (U) |
  | 4 | L | cam | trắng (U) |
  | 5 | U | trắng | xanh dương (B) |
  | 6 | D | vàng | xanh lá (F) |

- Nếu người dùng cầm lệch, mặt đó cần xoay ma trận 3×3 một góc k·90° (`rot90(M, k)`). Chọn k tự động: thử 4 góc, lấy góc làm cho mọi cạnh và góc của khối hợp lệ với các mặt đã chụp (xem 4). Không chọn được k duy nhất thì hỏi người dùng.

## 4. Kiểm tra hợp lệ

Theo thứ tự, mỗi lỗi có thông báo riêng và chỉ ra mặt hoặc ô nghi sai:

1. 6 tâm có 6 màu khác nhau.
2. Mỗi màu xuất hiện đúng 9 lần.
3. 12 cạnh và 8 góc ghép từ facelet đều là quân có thật: không có hai màu đối diện trên một quân, không quân nào lặp lại.
4. Ràng buộc chẵn lẻ: tổng hướng góc chia hết cho 3, tổng hướng cạnh chia hết cho 2, tính chẵn lẻ hoán vị góc bằng của cạnh. Sai ở bước này thường là do khối bị tháo lắp sai, hoặc có hai ô bị đọc nhầm cho nhau.

## 5. Nhận diện màu

- Lấy khung hình khi bấm chụp (`camera` đã có trong dự án). Cắt vùng lưới 3×3 và lấy mẫu ở tâm mỗi ô, khoảng 40% diện tích ô để tránh viền đen.
- Đổi sang không gian màu **CIE Lab**, lấy trung vị các điểm ảnh của mỗi ô.
- **Phân loại sau khi đủ 6 mặt**, không phân loại riêng từng mặt: gom 54 mẫu về 6 tâm bằng thuật toán gán cân bằng (mỗi cụm đúng 9 ô, giải bằng thuật toán Hungarian hoặc tham lam theo khoảng cách ΔE). Cách này chịu được ánh sáng lệch tốt hơn ngưỡng HSV cố định, nhất là cặp đỏ/cam và trắng/vàng.
- Khi đang quét chỉ hiện màu đoán gần đúng theo tâm, đủ để người dùng thấy app đang đọc đúng mặt.
- Thư viện:
  - **Mặc định:** đọc điểm ảnh bằng Dart thuần từ YUV/BGRA của `camera`. Không thêm dependency mới.
  - **`opencv_dart`** (đã có): chỉ dùng nếu sau này cần tự phát hiện vị trí khối thay cho khung cố định.

## 6. Thuật toán giải (cần chốt)

| Phương án | Số nước | Chi phí làm | Ghi chú |
|---|---|---|---|
| **A. Kociemba two-phase** (Dart thuần, tự viết) | ~18–22 | Cao: bảng move/pruning, khoảng 600–900 LOC | Lần chạy đầu tạo bảng mất vài giây, sau đó lưu vào file cache. Chạy trong `Isolate.run`. |
| B. Package `cuber` (pub.dev, Kociemba bằng Dart) | ~20 | Thấp | Cần đánh giá license, độ tương thích Dart 3.9 và độ ổn định trước khi thêm (theo quy trình testing-tool-evaluator). |
| C. Giải theo tầng (beginner/CFOP rút gọn) | 80–120 | Trung bình | Dễ hiểu, hợp để học cách giải. Số nước dài. |

**Đề xuất:** B nếu `cuber` qua được đánh giá, nếu không thì A. Có thể thêm C sau làm chế độ "học".

## 7. Kiến trúc (theo `docs/claude/rules-architecture.md`)

```
lib/features/rubik_solver/
├── domain/                 # Dart thuần, không import Flutter -> unit test được
│   ├── cube_state.dart         # 54 facelet, áp nước đi, kiểm tra đã giải
│   ├── face_matrix.dart        # ma trận 3×3, rot90, ghép 6 mặt vào chuỗi URFDLB
│   ├── cube_validator.dart     # các bước kiểm tra ở mục 4
│   ├── color_classifier.dart   # Lab, gom 54 mẫu về 6 tâm
│   └── solver.dart             # interface + phương án A/B
├── cubit/  rubik_solver_cubit.dart  # scanning -> review -> solving -> solved | error
├── state/  rubik_solver_state.dart  # equatable
└── screens/
    ├── scan_screen.dart         # camera + lưới 3×3 + stepper 6 mặt
    ├── review_screen.dart       # sơ đồ trải phẳng, sửa màu
    └── solution_screen.dart     # danh sách nước + khối 3D (Transform/Matrix4, 26 khối con)
```

- Route `Routes.rubikSolver`, mục trong catalog ở nhóm "Game" (hoặc "Camera & Vision").
- Không đụng vào feature `games/rubik` hiện có (đó là mini-game 2D, không liên quan).

## 8. Kiểm thử

- `face_matrix`: rot90 bốn lần trả về ma trận ban đầu; ghép 6 mặt của khối đã giải ra đúng chuỗi chuẩn.
- `cube_validator`: các ca sai (đổi 2 ô của cùng một cạnh, xoay một góc, đổi chỗ 2 cạnh, thiếu hoặc thừa màu) đều bị bắt với đúng mã lỗi.
- `solver`: 100 lần xáo ngẫu nhiên có seed, áp lời giải vào thì khối về trạng thái đã giải; số nước không quá 25 (với A/B).
- `color_classifier`: bộ ảnh mẫu trong `test/fixtures/rubik/` chụp ở 3 điều kiện ánh sáng, đạt ít nhất 95% ô đúng.
- Thử tay trên iPhone X với một khối thật.

## 9. Ước lượng

| Hạng mục | Ngày |
|---|---|
| domain: cube_state, face_matrix, validator + test | 1.5 |
| solver (B: 0.5 · A: 3) | 0.5–3 |
| scan screen + nhận màu + Lab/gom cụm | 2 |
| review screen (sửa màu) | 1 |
| solution screen + khối 3D | 1.5–2 |
| tinh chỉnh trên máy thật | 1 |
| **Tổng** | **7.5–10.5** |

## 10. Quyết định đã chốt (2026-12-22)

1. Thuật toán: **C – giải theo tầng** (`domain/lbl_solver.dart`). Đo trên 200 lần xáo: trung bình **~163 nước** (dài hơn ước tính 80–120 ban đầu), mất ~10 ms nên chạy luôn trên luồng UI, không cần isolate.
2. Màn hướng dẫn: **có khối 3D** xoay lớp theo từng nước (`widgets/cube_3d.dart`, vẽ bằng Canvas, kéo để xoay góc nhìn).
3. Nhập màu tay: **bỏ**. Vẫn sửa được từng ô ở màn Duyệt.
4. Vị trí: nhóm **Camera & Vision**.

Thay đổi so với bản nháp:
- Màu đọc trực tiếp từ luồng khung hình camera (`startImageStream`), không dùng ảnh chụp. Nhờ vậy màu đọc được khớp với preview.
- Nhận màu dùng **k-means cân bằng**: mốc ban đầu là ô tâm, sau đó lấy trung bình 9 ô; khoảng cách Lab giảm trọng số độ sáng.
- Tự thử 16 góc xoay của mặt U/D khi khối không hợp lệ.

## 11. Câu hỏi ban đầu (đã trả lời ở mục 10)

1. Thuật toán: A, B hay C (mục 6)?
2. Màn hướng dẫn có cần khối 3D xoay theo từng nước ngay ở MVP, hay chỉ cần sơ đồ phẳng và ký hiệu nước đi?
3. Có cần nhập màu bằng tay (không dùng camera) làm phương án dự phòng không? Phần này rẻ vì dùng lại màn Duyệt.
4. Đặt mục ở nhóm Game hay Camera & Vision?
