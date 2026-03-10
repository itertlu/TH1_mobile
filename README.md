# tasktodo_app — TaskTodo

Ứng dụng quản lý việc cần làm (To-do) viết bằng Flutter. README này mô tả cấu trúc mã nguồn, luồng dữ liệu, các tệp chính và cách chạy/phát triển dự án.

## Tính năng chính

- Thêm, sửa, xóa công việc
- Đánh dấu công việc đã hoàn thành / chưa hoàn thành
- Lọc theo trạng thái (Tất cả / Chưa xong / Đã xong)
- Lưu trạng thái cục bộ bằng `shared_preferences` (JSON)

## Công nghệ & dependencies

- Flutter SDK (xem `environment` trong `pubspec.yaml`)
- Package chính: `shared_preferences: ^2.0.15`

## Cấu trúc dự án (tóm tắt)

- `lib/` — mã nguồn Flutter chính
  - `lib/main.dart` — entry point và hầu hết logic UI:
    - `Task` model (id, title, done, createdAt, completedAt)
    - `TaskHomePage` (stateful): giữ danh sách `tasks`, filter, xử lý thêm/sửa/xóa, persist/load dữ liệu.
    - UI: AppBar, filter chips, ListView với `Dismissible`, floating action button, dialog thêm/chỉnh sửa.
  - `lib/todo_item_widget.dart` — widget hiển thị 1 công việc (title, thời gian, trạng thái, nút edit/delete) và callback (`onToggle`, `onEdit`, `onDelete`).
- `pubspec.yaml` — khai báo package và môi trường SDK
- `android/`, `ios/`, `web/`, `windows/`, `linux/`, `macos/` — cấu trúc native/target do Flutter tạo

## Mô tả chi tiết các tệp chính

- `lib/main.dart`
  - `Task`:
    - phương thức `toJson()` / `fromJson()` để serialize/deserialize.
  - Persistence:
    - `_persistTasks()` lưu danh sách `tasks` thành JSON vào `SharedPreferences` với key `tasks`.
    - `_loadTasks()` đọc JSON từ `SharedPreferences` và khôi phục danh sách, thiết lập `_nextId`.
  - Dialog thêm/chỉnh sửa (`_showTaskDialog`) sử dụng `TextEditingController`, chọn `DateTime` + `TimeOfDay`.
  - Logic thêm/chỉnh sửa (`_saveTask`), xóa (`_deleteTask`), confirm xóa (`_confirmDelete`).
  - Lọc và sắp xếp: `filteredTasks` chọn theo `selectedFilter` và sắp theo `createdAt` giảm dần.

- `lib/todo_item_widget.dart`
  - Widget không state (`StatelessWidget`) hiển thị giao diện của một mục công việc.
  - Có custom checkbox, format thời gian, hiển thị badge hoàn thành.
  - Cung cấp `IconButton` cho sửa và xóa.

## Luồng dữ liệu & state

- Toàn bộ state ứng dụng hiện được giữ trong `State` của `TaskHomePage` (`List<Task> tasks`).
- Khi thay đổi (thêm/sửa/xóa/đánh dấu), `setState()` được gọi và `_persistTasks()` lưu hiện trạng.

## Cách chạy (local)

1. Cài đặt Flutter theo hướng dẫn chính thức: https://docs.flutter.dev/get-started
2. Từ gốc dự án, lấy dependency:

```bash
flutter pub get
```

3. Chạy ứng dụng trên thiết bị/emulator (ví dụ Android):

```bash
flutter run -d emulator-5554
```

Hoặc chạy cho một platform cụ thể (Windows):

```bash
flutter run -d windows
```

## Kiểm thử

- Dự án có `test/widget_test.dart` mặc định của Flutter; chạy tất cả test:

```bash
flutter test
```

## Gợi ý cải tiến (TODOs)

- Tách logic lưu trữ ra service riêng (Repository) để dễ test và mở rộng.
- Thay `SharedPreferences` bằng `Hive`/`sqflite` cho dữ liệu lớn hơn hoặc cần truy vấn.
- Thêm unit/integration tests cho `_saveTask`, `_loadTasks`, bộ lọc và widget `TodoItemWidget`.
- Thêm localization (i18n) nếu cần hỗ trợ nhiều ngôn ngữ.

## Góp ý & đóng góp

- Muốn thay đổi: mở PR, mô tả mục tiêu và kèm ảnh chụp màn hình nếu liên quan.

## Liên hệ / License

- Thêm thông tin license hoặc tác giả tại đây nếu cần.

---

Tôi đã cập nhật README để mô tả chi tiết mã nguồn và hướng dẫn phát triển cơ bản. Nếu bạn muốn, tôi có thể:

- Thêm phần API docs tự động (ví dụ `dartdoc`) cho lớp `Task`.
- Viết một vài unit tests mẫu cho `Task` và `TodoItemWidget`.
