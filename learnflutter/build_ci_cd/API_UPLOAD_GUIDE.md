# Hướng dẫn upload APK/IPA lên Nexus AppHub

Tài liệu dành cho các team muốn upload bản build Android/iOS từ máy phát triển hoặc CI/CD lên Nexus AppHub bằng CLI.

## Tóm tắt nhanh

1. Nhận từ quản trị dự án: **Project ID**, **Upload API Key**, **tên repo GitHub storage**, **APPHUB_GH_TOKEN** (mục 2).
2. Copy hai tệp vào repository mobile: `scripts/upload-app-package.mjs` và `scripts/lib/gitStorage.mjs`.
3. Chạy:

```bash
export APPHUB_GH_TOKEN='github_pat_...'     # token ghi vào repo storage (ưu tiên hơn GH_TOKEN / gh auth login cá nhân)
export GITHUB_STORAGE_REPO='owner/storage-repo'
export APPHUB_UPLOAD_API_KEY='apphub_...'
node scripts/upload-app-package.mjs \
  --project-id <uuid> --file ./app-release.apk --platform android \
  --version 1.4.0 --build-number 140 --publish
```

CLI in `"success": true` là build đã được đăng ký trên AppHub.

## 1. Cách hoạt động

Tệp build không đi qua server AppHub. CLI làm hai bước:

1. **Đưa tệp lên GitHub storage** (repo public):
   - **APK**: một release asset `app.apk` của release có tag `builds-<projectId>-<uuid>`, tạo bằng `gh release create`. Không chia nhỏ, tối đa **2 GB**, người dùng tải thẳng một tệp.
   - **IPA**: `git push` lên nhánh mồ côi `builds/<projectId>/<uuid>` dưới dạng `app.ipa`. GitHub từ chối tệp lớn hơn 100 MB qua git, nên IPA tối đa **100 MB**.
2. **Đăng ký build**: CLI gọi `POST /api/upload` (JSON) với metadata và tag (APK) hoặc nhánh + commit (IPA). Server kiểm tra API key, project và trùng build, tự dựng link tải từ giá trị đã kiểm tra (không tin URL do client gửi), xác nhận tệp thật sự có trên GitHub rồi tạo build. Với iOS, server tự tạo `manifest.plist` để cài OTA qua `itms-services`.

> Repo storage là **public**: ai có link tải đều tải được tệp build. Chỉ dùng cho build mà bạn chấp nhận điều đó.

## 2. Thông tin cần nhận từ team AppHub

| Thông tin | Lấy ở đâu |
| --- | --- |
| **Project ID** (UUID) | Mã ứng dụng trong hộp thoại API key của dự án (có nút sao chép) |
| **Upload API Key** (`apphub_...`) | Trang quản lý dự án → biểu tượng chìa khóa → tạo key. Key gắn với đúng một dự án, chỉ hiển thị đầy đủ một lần |
| **APPHUB_GH_TOKEN** | Cùng hộp thoại: bấm **Lấy GH_TOKEN** (chỉ quản trị dự án thấy; giá trị này đặt vào `APPHUB_GH_TOKEN`). Token dùng chung, cho phép ghi vào repo storage |
| **GITHUB_STORAGE_REPO** | Hiển thị cùng lệnh mẫu sau khi bấm **Lấy GH_TOKEN**, dạng `owner/repo` |

Lưu ý bảo mật:
- Không gửi key/token qua kênh công khai, không commit vào source code.
- Mỗi team/môi trường nên dùng API key riêng để thu hồi độc lập.
- `APPHUB_GH_TOKEN` được ưu tiên hơn `GH_TOKEN` và `gh auth login` cá nhân, nên không bị token/tài khoản GitHub riêng của bạn ghi đè. Nếu không đặt, CLI dùng `GH_TOKEN` hoặc tài khoản `gh` (phải có quyền ghi vào repo storage).
- Nhập key mà không ghi vào lịch sử lệnh:

```bash
read -s APPHUB_UPLOAD_API_KEY && export APPHUB_UPLOAD_API_KEY
test -n "$APPHUB_UPLOAD_API_KEY" && echo "API key is configured"
```

## 3. Yêu cầu môi trường

- Node.js 18 trở lên.
- `git` và [GitHub CLI `gh`](https://cli.github.com). CLI dùng `gh release create` (APK) và `gh auth git-credential` khi `git push` (IPA). Máy/CI phải có `APPHUB_GH_TOKEN` (hoặc `GH_TOKEN`) hoặc đã chạy `gh auth login`, với quyền ghi vào repo storage.
- Không cần cài `@vercel/blob` hay package npm nào khác.

## 4. Giới hạn

| Hạng mục | Giới hạn |
| --- | --- |
| Định dạng | Android `.apk`, iOS `.ipa` (không hỗ trợ `.aab`, vì không cài đặt trực tiếp được) |
| Dung lượng APK | 2 GB |
| Dung lượng IPA | 100 MB |
| Trùng build | Tổ hợp `projectId + platform + version + buildNumber` phải duy nhất. Mỗi lần upload phải tăng `buildNumber` (hoặc đổi version) |

## 5. Metadata

| Trường | Bắt buộc | Kiểu | Quy tắc |
| --- | --- | --- | --- |
| `projectId` | Có | string | UUID của project trên AppHub |
| `platform` | Có | string | `android` hoặc `ios` |
| `version` | Có | string | 1–64 ký tự, ví dụ `1.4.0` |
| `buildNumber` | Có | integer | Số nguyên dương, ví dụ `140` |
| `fileName` | Có | string | `.apk` (Android) hoặc `.ipa` (iOS), tối đa 255 ký tự |
| `status` | Không | string | `staging`, `production` hoặc `archived`; mặc định `staging` |
| `releaseNotes` | Không | string | Tối đa 5.000 ký tự |
| `publish` | Không | boolean | `true` để phát hành ngay; mặc định `false` |

- `status: "production"` là trạng thái nghiệp vụ, không đồng nghĩa với publish. Build mới mặc định có tag `unpublished`; quản trị viên chọn bản dùng và publish trong CMS.
- Với `publish: true`, AppHub phát hành build vừa upload, bỏ publish bản cũ cùng project/platform trong một transaction và gửi thông báo đẩy cho người theo dõi project.
- iOS: project phải có `iOS Bundle Identifier` khớp chính xác với ứng dụng đã ký trong IPA. Team không cần tự tạo hay upload `manifest.plist`.

## 6. Dùng CLI

CLI nằm ở `scripts/upload-app-package.mjs`, phụ thuộc `scripts/lib/gitStorage.mjs`. Trong repo Nexus AppHub chạy `pnpm upload:build -- <tuỳ chọn>`; ở repository mobile, copy cả hai tệp và giữ nguyên cấu trúc:

```text
scripts/upload-app-package.mjs
scripts/lib/gitStorage.mjs
```

```bash
node scripts/upload-app-package.mjs --help
```

CLI kiểm tra tệp, platform, status, version và build number trước khi upload. API key chỉ đọc từ biến `APPHUB_UPLOAD_API_KEY`, không nhận qua command line.

### Bằng biến môi trường

```bash
export GITHUB_STORAGE_REPO='owner/storage-repo'
export APPHUB_PROJECT_ID='00000000-0000-4000-8000-000000000000'
export APP_PACKAGE_PATH='./app-release.apk'
export APP_PLATFORM='android'          # hoặc ios (đổi APP_PACKAGE_PATH thành ./App.ipa)
export APP_VERSION='1.4.0'
export BUILD_NUMBER='140'
export APP_STATUS='staging'
export RELEASE_NOTES='Fix login and improve startup time'
export APPHUB_PUBLISH='true'           # tuỳ chọn
node scripts/upload-app-package.mjs
```

### Bằng flag

```bash
node scripts/upload-app-package.mjs \
  --storage-repo owner/storage-repo \
  --project-id "$APPHUB_PROJECT_ID" \
  --file ./app-release.apk \
  --platform android \
  --version 1.4.0 \
  --build-number 140 \
  --release-notes 'Fix login and improve startup time' \
  --publish
```

Các tuỳ chọn khác: `--status`, `--uploaded-by` (`APPHUB_UPLOADED_BY`), `--apphub-url` (`APPHUB_URL`, mặc định `https://nexusapphub.vercel.app`).

### Kết quả thành công

```json
{
  "success": true,
  "projectId": "00000000-0000-4000-8000-000000000000",
  "platform": "android",
  "version": "1.4.0",
  "buildNumber": 140,
  "published": true,
  "storageKey": "builds-00000000-0000-4000-8000-000000000000-11111111-1111-4111-8111-111111111111"
}
```

`storageKey` là tag `builds-...` với APK, hoặc nhánh `builds/...` với IPA.

## 7. Ví dụ CI/CD

### GitHub Actions

Khai báo secret `APPHUB_UPLOAD_API_KEY` và `STORAGE_PUSH_TOKEN` (token ghi vào repo storage), cùng variable `APPHUB_PROJECT_ID`, `APPHUB_STORAGE_REPO`. `GITHUB_TOKEN` mặc định của workflow không đủ nếu repo storage là repo khác. Runner GitHub đã có `git` và `gh`.

```yaml
- name: Upload APK to Nexus AppHub
  env:
    APPHUB_GH_TOKEN: ${{ secrets.STORAGE_PUSH_TOKEN }}
    APPHUB_UPLOAD_API_KEY: ${{ secrets.APPHUB_UPLOAD_API_KEY }}
    GITHUB_STORAGE_REPO: ${{ vars.APPHUB_STORAGE_REPO }}
    APPHUB_PROJECT_ID: ${{ vars.APPHUB_PROJECT_ID }}
    APP_PACKAGE_PATH: app/build/outputs/apk/release/app-release.apk
    APP_PLATFORM: android
    APP_VERSION: ${{ github.ref_name }}
    BUILD_NUMBER: ${{ github.run_number }}
    APP_STATUS: staging
    RELEASE_NOTES: Uploaded from GitHub Actions
    APPHUB_PUBLISH: 'true'
  run: node scripts/upload-app-package.mjs
```

### GitLab CI

Khai báo `APPHUB_UPLOAD_API_KEY` và `APPHUB_GH_TOKEN` là biến **Masked** + **Protected**. Image cần có `git` và `gh`.

```yaml
upload_apphub:
  image: node:22
  stage: deploy
  variables:
    GITHUB_STORAGE_REPO: 'owner/storage-repo'
    APPHUB_PROJECT_ID: '00000000-0000-4000-8000-000000000000'
    APP_PACKAGE_PATH: 'app/build/outputs/apk/release/app-release.apk'
    APP_PLATFORM: 'android'
    APP_STATUS: 'staging'
    APPHUB_PUBLISH: 'true'
  before_script:
    - apt-get update -qq && apt-get install -y -qq git gh
  script:
    - APP_VERSION="$CI_COMMIT_TAG" BUILD_NUMBER="$CI_PIPELINE_IID" node scripts/upload-app-package.mjs
```

## 8. Gọi trực tiếp endpoint đăng ký

Nếu không dùng CLI, tự đưa tệp lên GitHub storage rồi đăng ký.

**APK**: tạo release có tag `builds-<projectId>-<uuid>` với asset tên đúng `app.apk`:

```bash
gh release create "builds-$PROJECT_ID-$(uuidgen | tr A-Z a-z)" ./app-release.apk#app.apk \
  --repo owner/storage-repo --target main --title "<tag>" --notes "Nexus AppHub build"
```

```bash
curl -sS -X POST https://nexusapphub.vercel.app/api/upload \
  -H "Authorization: Bearer $APPHUB_UPLOAD_API_KEY" \
  -H 'Content-Type: application/json' \
  -d '{
    "projectId": "00000000-0000-4000-8000-000000000000",
    "platform": "android",
    "version": "1.4.0",
    "buildNumber": 140,
    "fileName": "app-release.apk",
    "storage": { "tag": "builds-<projectId>-<uuid>" }
  }'
```

**IPA** (≤ 100 MB): đẩy `app.ipa` ở gốc commit lên nhánh mồ côi `builds/<projectId>/<uuid>`, rồi đăng ký với `"storage": { "branch": "builds/<projectId>/<uuid>", "commit": "<40 ký tự sha của commit đã push>" }`.

Server bỏ qua mọi URL do client gửi và tự dựng link từ `GITHUB_STORAGE_REPO` cùng tag/commit đã kiểm tra. Định dạng cũ cho APK chia phần `NNNN.part` (`branch` + `commit` + `fileParts`) vẫn được chấp nhận để tương thích, nhưng CLI mới không dùng.

Kiểm tra AppHub đang hoạt động:

```bash
curl -sS https://nexusapphub.vercel.app/api/health
# {"status":"ok","checks":{"database":true,"storage":true},"timestamp":"..."}
```

## 9. Mã lỗi thường gặp

Lỗi của `/api/upload` luôn là JSON `{ "error": "..." }`.

| HTTP | Thông báo | Nguyên nhân / cách xử lý |
| --- | --- | --- |
| `400` | `projectId không hợp lệ.` | `projectId` không phải UUID hợp lệ |
| `400` | `Không tìm thấy dự án.` | Dự án không tồn tại hoặc sai ID |
| `400` | `Dự án, nền tảng, phiên bản và số build này đã tồn tại.` | Tăng `buildNumber` hoặc sửa version |
| `400` | `fileName phải là tên tệp .apk/.ipa hợp lệ.` | Phần mở rộng không khớp `platform` |
| `400` | `Dự án này chưa có iOS Bundle Identifier.` | Cấu hình Bundle Identifier cho project trước khi upload IPA |
| `400` | `Nhánh GitHub không khớp với dự án.` / `Release GitHub không khớp với dự án.` | Nhánh `builds/<projectId>/<uuid>` hoặc tag `builds-<projectId>-<uuid>` không thuộc đúng project |
| `400` | `Commit GitHub không hợp lệ.` | `commit` phải là sha 40 ký tự |
| `400` | `Phần APK không hợp lệ.` / `Danh sách phần APK không hợp lệ.` | Chỉ với định dạng chia phần cũ: sai thứ tự/tên `NNNN.part`, thiếu checksum hoặc quá 100 phần |
| `400` | `Không tìm thấy tệp build trên GitHub storage. Hãy chạy lại bước upload lên GitHub.` | Asset `app.apk` / `app.ipa` chưa có trên GitHub; upload lại rồi đăng ký lại |
| `400` | `Build này đã được đăng ký trước đó.` | Tag/nhánh này đã gắn với một build; mỗi lần upload dùng tag/nhánh mới |
| `401` | `API key tải lên không hợp lệ hoặc bị thiếu.` | Key thiếu, sai, hết hạn, bị revoke, thiếu scope hoặc thuộc project khác |
| `405` | `Phương thức không được hỗ trợ.` | Gọi method khác `POST` |

Lỗi từ CLI trước khi gọi API:
- `IPA … vượt giới hạn 100 MB của GitHub.` hoặc `APK vượt giới hạn 2 GB…`: tệp quá lớn.
- Lỗi `git push` / `gh release create` (xác thực, quyền ghi): kiểm tra `APPHUB_GH_TOKEN`. Lỗi `denied to <user>` nghĩa là CLI đang dùng tài khoản `gh` cá nhân thay vì token dùng chung.

Nếu upload thành công nhưng build không xuất hiện trong CMS, gửi team AppHub: thời gian upload (kèm múi giờ), `Project ID`, `version`, `buildNumber`, `storageKey`, tên API key/pipeline (không gửi plaintext key) và log lỗi đã loại bỏ secret.

## 10. Quy tắc bảo mật

- Mỗi team/môi trường dùng API key riêng để revoke độc lập; nên đặt ngày hết hạn và xoay vòng định kỳ.
- Chỉ lưu key/token trong secret manager của CI hoặc password manager. Không commit `.env`, không in ra log, không nhúng vào mobile app/frontend, không gửi trong query string.
- `APPHUB_GH_TOKEN` chỉ nên có quyền Contents (đọc/ghi) trên đúng repo storage. Nhánh `main` của repo nên được bảo vệ bằng ruleset (cấm push trực tiếp và cấm xoá).
- Repo storage public: không upload build chứa dữ liệu nhạy cảm.
- Nghi ngờ lộ key: yêu cầu quản trị viên revoke và cấp key mới ngay.

## 11. Dọn nhánh và release cũ

Xoá build trong AppHub, publish đè bản cũ hoặc cron dọn build chưa publish chỉ xoá dữ liệu trong DB. Nhánh `builds/...` (IPA) và release `builds-...` (APK) trên GitHub vẫn còn. Quản trị viên chạy định kỳ:

```bash
node --env-file=.env.local scripts/prune-github-builds.mjs          # xem trước
node --env-file=.env.local scripts/prune-github-builds.mjs --apply  # xoá thật
```

Script xoá các nhánh và release (kèm tag) không còn build nào tham chiếu, bỏ qua mục mới hơn 1 giờ (`--min-age-hours` để đổi). Cần `VITE_SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `GITHUB_STORAGE_REPO` và `gh` có quyền ghi vào repo.

## 12. Checklist tích hợp

- [ ] Đã nhận `Project ID`, API key, tên repo storage và `APPHUB_GH_TOKEN`.
- [ ] Máy/CI có `git`, `gh` và quyền ghi vào repo storage.
- [ ] `APPHUB_UPLOAD_API_KEY` và `APPHUB_GH_TOKEN` lưu dạng secret/masked variable.
- [ ] Artifact là `.apk`/`.ipa` khớp `APP_PLATFORM`; APK ≤ 2 GB, IPA ≤ 100 MB.
- [ ] Project iOS đã có đúng `iOS Bundle Identifier` của IPA.
- [ ] `buildNumber` là số nguyên dương và tăng theo mỗi pipeline.
- [ ] CLI in `"success": true` cùng `storageKey`.
- [ ] Nếu `APPHUB_PUBLISH=true`, build xuất hiện trên Store; nếu không, build có tag `unpublished` trong CMS.
