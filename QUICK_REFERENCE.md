# AI Attendance App - Quick Reference Guide

## Project Structure Overview

```
lib/
├── main.dart                           # App entry point
├── screens/                           # All UI screens (20 files)
│   ├── login_screen.dart             # User authentication
│   ├── signup_screen.dart            # User registration (UI only)
│   ├── dashboard_screen.dart         # Main menu with quick access
│   ├── main_navigation_screen.dart   # Role-based navigation hub
│   ├── take_attendance_screen.dart   # Camera-based attendance taking
│   ├── attendance_history_screen.dart # View past attendance records
│   ├── register_student_screen.dart  # Register students with face images
│   ├── student_management_screen.dart # CRUD operations for students
│   ├── manage_students_screen.dart   # Alternative student management
│   ├── admin_management_screen.dart  # Manage admin users
│   ├── system_setup_screen.dart      # Menu for system configuration
│   ├── course_management_screen.dart # CRUD for courses
│   ├── department_management_screen.dart # CRUD for departments
│   ├── department_management_screen_new.dart # Updated version
│   ├── major_management_screen.dart  # CRUD for majors
│   ├── instructor_management_screen.dart # CRUD for instructors
│   ├── section_management_screen.dart # CRUD for course sections
│   ├── enrollment_management_screen.dart # CRUD for enrollments
│   ├── attendance_result_screen.dart # Display face recognition results
│   └── settings_screen.dart          # App preferences
├── services/                          # API and backend services
│   └── api_service.dart              # All HTTP requests (50+ methods)
├── utils/                            # Helper utilities
│   ├── app_colors.dart               # Color definitions
│   ├── responsive.dart               # Responsive design utilities
│   ├── theme_provider.dart           # Theme management
│   └── other utilities
└── widgets/                          # Reusable UI components
    ├── custom_text_field.dart        # Text input widget
    ├── custom_button.dart            # Button widget
    └── other widgets
```

## File Descriptions & Key Features

### 1. **login_screen.dart** ⭐
   - Entry point of the app
   - Email validation + role selection (Admin/Instructor)
   - Keyboard shortcut support (Enter to login)
   - Theme toggle (Dark/Light)
   - **Key Method:** `login()` - Authenticates user

### 2. **signup_screen.dart**
   - User registration form
   - Form validation (name, email, password)
   - Status: UI placeholder - backend pending

### 3. **dashboard_screen.dart** ⭐
   - Main menu with 4 quick-access cards
   - Hover animations
   - Settings & logout buttons
   - **Sub-component:** `HoverCard` - Interactive menu cards

### 4. **main_navigation_screen.dart** ⭐
   - Central navigation hub
   - Role-based routing (Admin vs Instructor)
   - Admin: 4 tabs (Dashboard, Students, System Setup, Admin)
   - Instructor: 3 tabs (Dashboard, Take Attendance, History)

### 5. **take_attendance_screen.dart** ⭐
   - Camera integration for face recognition
   - Real-time student detection
   - Confidence score display
   - Attendance status management
   - **Key Features:**
     - Permission handling
     - Live camera preview
     - Face recognition API integration
     - Student tracking

### 6. **attendance_history_screen.dart** ⭐
   - View attendance records by date/section
   - Search & filter functionality
   - Edit/delete attendance records
   - Manual attendance adjustment
   - **Key Method:** `_loadAttendance()` - Fetches attendance data

### 7. **register_student_screen.dart** ⭐
   - Register new students
   - Up to 6 face image upload
   - Major selection
   - Form validation
   - Edit mode for updating students
   - **Key Feature:** Face image registration

### 8. **student_management_screen.dart**
   - List all students
   - Search by name
   - Filter by major
   - Add/Edit/Delete students
   - **Key Method:** `_loadStudents()` - Fetches student list

### 9. **admin_management_screen.dart**
   - Manage admin users
   - Create/Edit/Delete admins
   - Search functionality
   - Privilege level assignment

### 10. **system_setup_screen.dart** ⭐
    - Menu for system configuration
    - Access to 6 management areas:
      1. Departments
      2. Majors
      3. Instructors
      4. Courses
      5. Sections
      6. Enrollments

### 11-15. **Management Screens**
   - `course_management_screen.dart` - Course CRUD
   - `department_management_screen.dart` - Department CRUD
   - `major_management_screen.dart` - Major CRUD
   - `instructor_management_screen.dart` - Instructor CRUD
   - `section_management_screen.dart` - Section CRUD
   - `enrollment_management_screen.dart` - Enrollment CRUD
   - **Common Features:** Search, Create, Edit, Delete, Filter

### 16. **attendance_result_screen.dart**
    - Display face recognition results
    - Show recognized student info
    - Confidence score display
    - Confirmation options

### 17. **settings_screen.dart**
    - App preferences
    - Theme settings
    - Notification preferences
    - Camera/Permission settings

### 18-20. **Alternative Screens**
    - `manage_students_screen.dart` - Alternative student management
    - `department_management_screen_new.dart` - Updated version
    - `signup_screen.dart` - Registration (UI placeholder)

---

## API Service Reference (api_service.dart) ⭐

### Authentication (3 methods)
```dart
testBackendConnection()           // Test API connectivity
loginAdmin(email)                 // Admin login
loginInstructor(email)            // Instructor login
```

### Sections (8 methods)
```dart
getSections()                     // Get all sections
getInstructorSections(id)         // Get instructor's sections
getSectionStudents(id)            // Get students in section
createSection()                   // Create new section
updateSection()                   // Update section
deleteSection()                   // Delete section
archiveSection()                  // Soft delete section
```

### Students (6 methods)
```dart
getStudents()                     // Get all students
searchStudents(name)              // Search students
createStudent()                   // Create student
updateStudent()                   // Update student
deleteStudent()                   // Delete student
archiveStudent()                  // Soft delete student
```

### Face Recognition (6 methods)
```dart
registerFace()                    // Register single face image
registerMultipleFaces()           // Register up to 6 images
recognizeFace()                   // Recognize face & create attendance
enrollFaceTemplate()              // Create face encoding
getFaceTemplates()                // Get all templates
getFaceTemplateVectors()          // Get embedding vectors
```

### Attendance (8 methods)
```dart
getAttendance()                   // Get attendance for date/section
getAttendanceHistory()            // Get section attendance history
getInstructorAttendanceHistory()  // Get instructor-scoped history
createAttendance()                // Create attendance record
createManualAttendance()          // Manual attendance with override
deleteAttendanceById()            // Delete by record ID
archiveAttendanceById()           // Archive by record ID
deleteAttendance()                // Delete by student/section/date
archiveAttendance()               // Archive by student/section/date
```

### Departments (5 methods)
```dart
getDepartments()                  // Get all departments
createDepartment()                // Create department
updateDepartment()                // Update department
deleteDepartment()                // Delete department
archiveDepartment()               // Soft delete department
```

### Majors (5 methods)
```dart
getMajors()                       // Get all majors
createMajor()                     // Create major
updateMajor()                     // Update major
deleteMajor()                     // Delete major
archiveMajor()                    // Soft delete major
```

### Instructors (5 methods)
```dart
getInstructors()                  // Get all instructors
createInstructor()                // Create instructor
updateInstructor()                // Update instructor
deleteInstructor()                // Delete instructor
archiveInstructor()               // Soft delete instructor
```

### Courses (5 methods)
```dart
getCourses()                      // Get all courses
createCourse()                    // Create course
updateCourse()                    // Update course
deleteCourse()                    // Delete course
archiveCourse()                   // Soft delete course
```

### Admins (5 methods)
```dart
listAdmins()                      // Get all admins
createAdmin()                     // Create admin
updateAdmin()                     // Update admin
deleteAdmin()                     // Delete admin
archiveAdmin()                    // Soft delete admin
```

### Enrollments (4 methods)
```dart
getEnrollments()                  // Get all enrollments
createEnrollment()                // Enroll student in section
deleteEnrollment()                // Unenroll student
archiveEnrollment()               // Soft delete enrollment
```

### Dashboard (2 methods)
```dart
getDashboard()                    // Admin dashboard data
getInstructorDashboard()          // Instructor dashboard data
```

---

## Common Patterns & Conventions

### Data Type Conversions
```dart
/// Safe integer conversion from any type
int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
```

### Section Labeling
```dart
/// Convert section ID to letter (1→A, 2→B, etc.)
String _sectionLetter(int sectionId)

/// Format section display: "Course Code - Name | Section A"
String _sectionLabel(Map<String, dynamic> section)
```

### Course Labeling
```dart
/// Format course display: "CS101 - Introduction to CS"
String _courseLabelById(int courseId)
```

### Error Handling
- All API calls wrapped in try-catch
- User-friendly error messages via SnackBar
- Mounted checks for async operations

### Loading States
- `isLoading` boolean for API calls
- `FutureBuilder` for async widgets
- Loading indicators during operations

### State Management
- `setState()` for local state updates
- Provider pattern for theme switching
- FutureBuilder for async operations

---

## Navigation Flow

```
LoginScreen
    ↓
MainNavigationScreen (based on role)
    ├── Admin Path
    │   ├── Dashboard
    │   ├── Students → (RegisterStudent, StudentManagement)
    │   ├── System Setup → (Departments, Majors, Courses, Sections, Instructors, Enrollments)
    │   └── Admin → (AdminManagement)
    └── Instructor Path
        ├── Dashboard
        ├── Take Attendance → (Camera, Face Recognition)
        └── Attendance History
```

---

## Key Features

✅ **Face Recognition** - AI-powered student identification
✅ **Role-Based Access** - Different UI/permissions for Admin/Instructor
✅ **Real-Time Attendance** - Instant face-based attendance taking
✅ **Comprehensive CRUD** - Full management of students, courses, etc.
✅ **Dark/Light Theme** - Theme toggle support
✅ **Responsive Design** - Works on desktop/tablet/mobile
✅ **Error Handling** - Robust error management and validation
✅ **Keyboard Shortcuts** - Enter key for quick login
✅ **Search & Filter** - Find students, courses, etc.
✅ **Data Soft-Delete** - Archive instead of permanent delete

---

## Important Notes

⚠️ **Backend URL:** All requests go to `https://backend-python-aiattendance.up.railway.app/api/v1`

⚠️ **Face Recognition:** Requires proper image quality and lighting for accuracy

⚠️ **Permissions:** Requires camera permission for attendance taking

⚠️ **Data Safety:** Uses soft-delete (archive) for most operations to preserve data

⚠️ **Role-Based:** Instructor users have limited access to their own sections only

---

## Getting Started

1. **For Admins:**
   - Login with admin email
   - Set up departments, majors, courses via System Setup
   - Create instructors and students
   - Manage all enrollments

2. **For Instructors:**
   - Login with instructor email
   - View assigned sections
   - Take attendance using camera
   - View attendance history

3. **For Students:**
   - Register with face images
   - Appear for attendance via face recognition

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Login fails | Check email exists in system, verify backend connectivity |
| Camera not working | Check camera permissions, ensure good lighting |
| Face not recognized | Register more face images (up to 6), ensure good quality |
| Attendance not saved | Check network connection, verify section selected |
| Dark theme not working | Restart app, check theme provider |

