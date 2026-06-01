# AI Attendance App - Code Documentation

## Project Overview
The AI Attendance App is a Flutter-based face recognition system for automated student attendance tracking. It includes role-based access for admins and instructors, facial recognition integration, and comprehensive attendance management features.

---

## Services Layer

### api_service.dart
**Purpose:** Centralized service for all HTTP requests to the backend API

**Base URL:** `https://backend-python-aiattendance.up.railway.app/api/v1`

#### Authentication Methods
- `testBackendConnection()` - Tests backend connectivity with 5-second timeout
- `loginAdmin(email)` - Authenticates admin user by email
- `loginInstructor(email)` - Authenticates instructor by email

#### Section Management
- `getSections()` - Fetches all sections in the system
- `getInstructorSections(instructorId)` - Gets sections for a specific instructor
- `getSectionStudents(sectionId)` - Retrieves students enrolled in a section
- `createSection()` - Creates a new section with course, instructor, timing details
- `updateSection()` - Updates existing section information
- `deleteSection()` - Permanently deletes a section
- `archiveSection()` - Soft deletes section (keeps data, marks as inactive)

#### Student Management
- `getStudents()` - Fetches all students in the system
- `searchStudents(name)` - Searches students by name
- `createStudent()` - Creates new student record
- `updateStudent()` - Updates student information
- `deleteStudent()` - Permanently deletes student
- `archiveStudent()` - Soft deletes student

#### Face Recognition & Registration
- `registerFace(studentId, imageBytes)` - Registers single face image
- `registerMultipleFaces(studentId, imageBytesArray)` - Registers up to 6 face images
- `recognizeFace(sectionId, imageBytes)` - Recognizes face and creates attendance
- `enrollFaceTemplate(studentId, imageBytesList)` - Creates face encoding for recognition
- `getFaceTemplates()` - Retrieves all face templates
- `getFaceTemplateVectors()` - Gets face embedding vectors

#### Attendance Operations
- `getAttendance(sectionId, date)` - Gets attendance records for specific date
- `getAttendanceHistory(sectionId)` - Gets all attendance history for a section
- `getInstructorAttendanceHistory(instructorId, sectionId)` - Gets instructor-scoped attendance
- `createAttendance()` - Creates attendance record with confidence score
- `createManualAttendance()` - Manually creates/updates attendance with override reason
- `deleteAttendanceById(recordId)` - Deletes attendance by record ID
- `archiveAttendanceById(recordId)` - Archives attendance (soft delete)
- `deleteAttendance()` - Deletes attendance for student/section/date
- `archiveAttendance()` - Archives attendance for soft delete

#### Department & Major Management
- `getDepartments()` - Fetches all departments
- `createDepartment(name)` - Creates new department
- `updateDepartment()` - Updates department name
- `deleteDepartment()` - Deletes department permanently
- `archiveDepartment()` - Archives department
- `getMajors()` - Fetches all majors
- `createMajor(name)` - Creates new major
- `updateMajor()` - Updates major name
- `deleteMajor()` - Deletes major permanently
- `archiveMajor()` - Archives major

#### Instructor Management
- `getInstructors()` - Fetches all instructors
- `createInstructor()` - Creates new instructor
- `updateInstructor()` - Updates instructor information
- `deleteInstructor()` - Deletes instructor permanently
- `archiveInstructor()` - Archives instructor

#### Course Management
- `getCourses()` - Fetches all courses
- `createCourse()` - Creates new course with name, credits, description
- `updateCourse()` - Updates course information
- `deleteCourse()` - Deletes course permanently
- `archiveCourse()` - Archives course

#### Admin Management
- `listAdmins()` - Fetches all admin users
- `createAdmin()` - Creates new admin with privilege level
- `updateAdmin()` - Updates admin information
- `deleteAdmin()` - Deletes admin permanently
- `archiveAdmin()` - Archives admin

#### Enrollment Management
- `getEnrollments()` - Fetches all student-section enrollments
- `createEnrollment()` - Enrolls student in section
- `deleteEnrollment()` - Unenrolls student from section
- `archiveEnrollment()` - Archives enrollment

#### Dashboard
- `getDashboard()` - Gets admin dashboard with system statistics
- `getInstructorDashboard(instructorId)` - Gets instructor-specific dashboard data

---

## Screen Files

### login_screen.dart
**Purpose:** Entry point for the application - authenticates users

**Features:**
- Email input validation
- Role selection (Admin/Instructor)
- Keyboard shortcuts (Enter key to login)
- Dark/Light theme toggle
- Gradient background
- Loading state during authentication
- Error handling with snackbar notifications

**Key Methods:**
- `login()` - Validates email and calls appropriate API based on role
- `build()` - Renders login form with theme support

**Navigation:** Routes to `MainNavigationScreen` on successful login

---

### signup_screen.dart
**Purpose:** User registration screen (UI placeholder)

**Features:**
- Form validation for name, email, password
- Custom text fields
- Password minimum length requirement
- Success notification

**Status:** Currently displays UI only - full backend integration pending

---

### dashboard_screen.dart
**Purpose:** Main menu displaying quick-access cards for app features

**Features:**
- Grid layout with 4 menu items
- Hover animations on cards (scale up effect)
- Settings and logout buttons
- Dynamic card styling with icons

**Menu Items:**
1. Register Student - Opens student registration
2. Manage Students - Opens student management
3. Take Attendance - Opens camera-based attendance
4. Attendance History - Views attendance records

**Sub-components:**
- `HoverCard` - Interactive menu card with hover effects
  - Displays icon and title
  - Navigates to corresponding screen
  - Animated shadow and scale on hover

---

### main_navigation_screen.dart
**Purpose:** Main navigation hub for the app - routes based on user role

**Features:**
- Role-based navigation (Admin vs Instructor)
- Bottom navigation bar with tab switching
- Back button handling

**Navigation Items for Admin:**
1. Dashboard - Enhanced dashboard screen
2. Students - Student management
3. System Setup - Department/Major/Course/Section setup
4. Admin - Admin user management

**Navigation Items for Instructor:**
1. Dashboard - Instructor dashboard
2. Take Attendance - Camera-based attendance
3. Attendance History - View attendance records

**Helper Methods:**
- `_asInt()` - Safe type conversion to integer

---

### register_student_screen.dart
**Purpose:** Register new students with face image capture

**Features:**
- Form validation (name, email, phone)
- Major selection dropdown
- Multiple image picker (up to 6 face images)
- Image preview with removal option
- Face registration/enrollment API call
- Edit mode for updating student data
- Loading states and error handling

**Key Methods:**
- `_loadData()` - Loads majors and pre-fills form in edit mode
- `pickImage()` - Opens image picker for face images
- `removeImage()` - Removes selected image from list
- `_registerStudent()` - Submits form and registers student faces

**Image Handling:**
- Supports up to 6 face images per student
- Displays image preview before submission
- Validates image selection

---

### take_attendance_screen.dart
**Purpose:** Real-time attendance taking using face recognition

**Features:**
- Camera integration with permission handling
- Section selection dropdown
- Live camera preview
- Face recognition with confidence score
- Student detection and tracking
- Detected students display with toggle
- Attendance status management
- Backend connectivity check

**Key Methods:**
- `requestCameraPermission()` - Requests camera access
- `_loadSections()` - Loads available sections
- `_startCamera()` - Initializes camera controller
- `_captureAndRecognize()` - Captures frame and sends for recognition
- `_sectionLabel()` - Formats section display name
- `_sectionLetter()` - Converts section ID to letter

**State Management:**
- `selectedSectionId` - Currently selected section
- `detectedStudentIds` - Set of students recognized
- `attendanceStateByStudentId` - Attendance status per student
- `scanStatus` - Current scan operation status

---

### attendance_history_screen.dart
**Purpose:** View and manage historical attendance records

**Features:**
- Section and date selection
- Search and filter functionality
- Attendance data display with edit/delete options
- Manual attendance adjustment
- Instructor-scoped data filtering
- Loading states and error handling

**Key Methods:**
- `_loadInitialData()` - Loads sections and courses
- `_loadAttendance()` - Fetches attendance for selected section/date
- `_filterAttendance()` - Filters by search query
- `_editAttendance()` - Opens dialog to edit attendance
- `_deleteAttendance()` - Removes attendance record

**Helper Methods:**
- `_courseLabelById()` - Formats course display name
- `_sectionLabel()` - Formats section display name
- `_formatDateIso()` - Converts date to ISO format

---

### student_management_screen.dart
**Purpose:** Manage all students - view, edit, delete, search

**Features:**
- Student list display with pagination/scroll
- Search by name functionality
- Major filter dropdown
- Add new student button
- Edit student information
- Delete student capability
- Face registration management
- Loading states

**Key Methods:**
- `_loadStudents()` - Fetches all students from API
- `_loadMajors()` - Loads major list for filtering
- `_filterStudents()` - Applies search and major filters
- `_showCreateStudentDialog()` - Opens student creation dialog
- `_editStudent()` - Opens student edit dialog
- `_deleteStudent()` - Deletes student with confirmation

---

### admin_management_screen.dart
**Purpose:** Manage admin users - create, edit, delete

**Features:**
- Admin user list display
- Search functionality
- Add new admin button
- Edit admin information
- Delete admin capability
- Privilege level management
- Refresh button

**Key Methods:**
- `_loadAdmins()` - Fetches all admins from API
- `_filterAdmins()` - Applies search filter
- `_showCreateAdminDialog()` - Opens admin creation dialog
- `_editAdmin()` - Opens admin edit dialog
- `_deleteAdmin()` - Deletes admin with confirmation

---

### system_setup_screen.dart
**Purpose:** Manage system configuration - departments, majors, courses, etc.

**Features:**
- Grid menu of 6 setup categories
- Navigation to management screens
- Icon and title for each category

**Setup Categories:**
1. Departments - Manage academic departments
2. Majors - Manage degree programs
3. Instructors - Manage faculty members
4. Courses - Manage course offerings
5. Sections - Manage course sections/classes
6. Enrollments - Manage student enrollments

---

### course_management_screen.dart
**Purpose:** CRUD operations for courses

**Features:**
- List all courses with details
- Search by course name
- Add new course
- Edit course details
- Delete course
- Filter and sort functionality
- Loading states

---

### department_management_screen.dart
**Purpose:** Manage academic departments

**Features:**
- List all departments
- Search functionality
- Create new department
- Edit department name
- Delete department
- Refresh button

---

### major_management_screen.dart
**Purpose:** Manage degree programs/majors

**Features:**
- List all majors
- Search functionality
- Create new major
- Edit major information
- Delete major
- Associate majors with departments

---

### instructor_management_screen.dart
**Purpose:** Manage faculty/instructor records

**Features:**
- List all instructors with details
- Search by instructor name
- Create new instructor
- Edit instructor information
- Delete instructor
- Department assignment
- Work email management

---

### section_management_screen.dart
**Purpose:** Manage course sections/classes

**Features:**
- List all sections
- Create new section with course/instructor/timing
- Edit section details
- Delete section
- Filter by course or instructor
- Display section schedule information

---

### enrollment_management_screen.dart
**Purpose:** Manage student enrollments in sections

**Features:**
- View all student-section enrollments
- Create new enrollment
- Delete enrollment (unenroll student)
- Search and filter
- Filter by course, instructor, or section
- Display enrollment status

---

### attendance_result_screen.dart
**Purpose:** Display results of face recognition during attendance

**Features:**
- Show recognized student info
- Display confidence score
- Confirmation for attendance record
- Error handling for unrecognized faces
- Option to manual override

---

### settings_screen.dart
**Purpose:** App settings and preferences

**Features:**
- Theme preferences
- Notification settings
- Camera/permission settings
- API endpoint configuration
- Clear cache/data
- App information

---

### register_student_screen.dart (Alternative)
**Purpose:** Additional student registration variant

**Features:** Similar to main register_student_screen with variations

---

### manage_students_screen.dart
**Purpose:** Alternative student management interface

**Features:**
- Student list with extended features
- Bulk operations
- Export functionality
- Advanced filtering
- Student details view

---

### department_management_screen_new.dart
**Purpose:** Updated department management interface

**Status:** Newer version of department management screen

---

## Utility Files

### app_colors.dart
- Primary color definitions
- Light/dark theme colors
- Gradient colors
- Status colors (success, error, warning)

### theme_provider.dart
- Theme switching logic
- Dark/light mode management
- Provider pattern implementation
- Theme persistence

### responsive.dart
- Responsive design utilities
- Mobile/tablet/desktop breakpoints
- Layout adjustments

### custom_text_field.dart
- Reusable text input widget
- Validation support
- Icon prefixes
- Error display

### custom_button.dart
- Reusable button widget
- Icon support
- Loading states
- Custom styling

---

## Data Flow

### Authentication Flow
1. User enters email on LoginScreen
2. Selects role (Admin/Instructor)
3. API authenticates user
4. On success, navigates to MainNavigationScreen
5. MainNavigationScreen creates role-specific navigation

### Attendance Flow
1. Instructor/Admin selects section on TakeAttendanceScreen
2. Camera captures face image
3. Image sent to backend for recognition
4. Backend returns student ID and confidence score
5. Attendance record created automatically
6. Updated student list displayed in real-time

### Student Registration Flow
1. Admin navigates to RegisterStudentScreen
2. Enters student details (name, email, phone, major)
3. Selects up to 6 face images
4. Submits form
5. API creates student and registers face templates
6. Student added to system for future recognition

---

## Error Handling Strategy

- Try-catch blocks around all API calls
- User-friendly error messages via SnackBar
- Fallback UI states (loading, error, empty)
- Network timeout handling (5 seconds default)
- Null safety checks on dynamic data

## State Management

- StatefulWidget for local state management
- Provider for theme switching
- FutureBuilder for async API calls
- setState() for UI updates
- Mounted checks for safety in async operations

---

## Key Features Summary

✅ Face recognition-based attendance
✅ Role-based access control (Admin/Instructor)
✅ Real-time student detection
✅ Multiple face image registration
✅ Comprehensive attendance management
✅ CRUD operations for all entities
✅ Dark/light theme support
✅ Responsive design
✅ Error handling and validation
✅ Keyboard shortcuts for efficiency
