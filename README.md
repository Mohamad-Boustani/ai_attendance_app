# AI Attendance App

Flutter frontend for the AI Attendance System.

## Features

- Admin, instructor, and student management screens
- Course, section, department, major, and enrollment management
- Attendance capture with face recognition support
- Archive-based delete flows with live refresh behavior

## Requirements

- Flutter SDK 3.0+
- Android Studio, Xcode, or Windows build tools depending on your target platform
- A running backend API

## Setup

1. Install dependencies:

```bash
flutter pub get
```

2. Confirm the backend is reachable.

The app currently points to this API base URL in `lib/services/api_service.dart`:

```text
https://backend-python-aiattendance.up.railway.app/api/v1
```

If you deploy the backend elsewhere, update that value before running the app.

3. Run the app:

```bash
flutter run
```

## Useful Screens

- `lib/screens/take_attendance_screen.dart` — live attendance capture
- `lib/screens/course_management_screen.dart` — manage and archive courses
- `lib/screens/section_management_screen.dart` — manage and archive sections
- `lib/screens/student_management_screen.dart` — manage students

## Backend Integration

The app talks to the backend through `ApiService` in `lib/services/api_service.dart`.
It expects the API to expose JSON endpoints under `/api/v1`.

## Notes

- Archive actions refresh the list after success.
- Attendance and face recognition screens depend on the backend being online.
