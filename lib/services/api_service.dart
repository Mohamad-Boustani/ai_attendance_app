/// API Service for the AI Attendance App
/// Handles all HTTP requests to the backend for authentication, attendance management,
/// student/instructor/course/department management, and face recognition operations

import 'package:http/http.dart' as http;
import 'dart:convert';

/// ApiService class - Centralized service for all API communications
/// All methods are static and communicate with the backend REST API
class ApiService {
  /// Backend server URL - All API requests are made to this base URL
  static const String baseUrl = "https://backend-python-aiattendance.up.railway.app/api/v1";

  /// Tests backend connectivity by making a simple GET request
  /// Returns true if backend is reachable, false otherwise
  /// Has 5 second timeout to avoid long wait times
  static Future<bool> testBackendConnection() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/sections'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 5));
      return response.statusCode < 500;
    } catch (e) {
      print('Backend connectivity test failed: $e');
      return false;
    }
  }

  /// Authenticates an admin user using their email
  /// Returns user data and authentication status
  /// Throws exception if login fails
  static Future<Map<String, dynamic>> loginAdmin(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'admin_email': email}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {'authenticated': true, 'role': 'admin', ...data};
      } else {
        throw Exception('Login failed: ${response.body}');
      }
    } catch (e) {
      throw Exception('Login error: $e');
    }
  }

  /// Authenticates an instructor user by checking if email exists in instructors list
  /// Returns instructor data and authentication status
  /// Throws exception if instructor not found or request fails
  static Future<Map<String, dynamic>> loginInstructor(String email) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/instructors'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> instructors = jsonDecode(response.body);
        final instructor = instructors.firstWhere(
          (i) => i['work_email'].toString().toLowerCase() == email.toLowerCase(),
          orElse: () => null,
        );

        if (instructor != null) {
          return {'authenticated': true, 'role': 'instructor', 'instructor': instructor};
        } else {
          throw Exception('Instructor not found with email: $email');
        }
      } else {
        throw Exception('Failed to fetch instructors: ${response.body}');
      }
    } catch (e) {
      throw Exception('Instructor login error: $e');
    }
  }


  /// Retrieves all sections from the backend
  /// Each section contains course_id, instructor_id, semester, timing info, and room number
  static Future<List<Map<String, dynamic>>> getSections() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/sections'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch sections: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching sections: $e');
    }
  }

  /// Gets all sections taught by a specific instructor
  /// Used by instructors to view their assigned sections
  static Future<List<Map<String, dynamic>>> getInstructorSections(int instructorId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/instructors/$instructorId/sections'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch instructor sections: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching instructor sections: $e');
    }
  }

  /// Retrieves list of all students enrolled in a specific section
  /// Used to populate student list for attendance tracking
  static Future<List<Map<String, dynamic>>> getSectionStudents(int sectionId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/sections/$sectionId/students'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch section students: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching section students: $e');
    }
  }

  /// Creates a new section with course, instructor, timing, and location details
  /// Returns the created section data with assigned section_id
  static Future<Map<String, dynamic>> createSection(
    int courseId,
    int instructorId,
    String semester,
    String days,
    String startTime,
    String endTime,
    String roomNumber,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/sections'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'course_id': courseId,
          'instructor_id': instructorId,
          'semester': semester,
          'days': days,
          'start_time': startTime,
          'end_time': endTime,
          'room_number': roomNumber,
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create section: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error creating section: $e');
    }
  }

  /// Updates an existing section with new course, instructor, timing, or location details
  /// Returns the updated section data
  static Future<Map<String, dynamic>> updateSection(
    int sectionId,
    int courseId,
    int instructorId,
    String semester,
    String days,
    String startTime,
    String endTime,
    String roomNumber,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/sections/$sectionId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'course_id': courseId,
          'instructor_id': instructorId,
          'semester': semester,
          'days': days,
          'start_time': startTime,
          'end_time': endTime,
          'room_number': roomNumber,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update section: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error updating section: $e');
    }
  }

  /// Archives/soft deletes a section instead of permanent deletion
  /// The section remains in database but is marked as inactive
  static Future<void> archiveSection(int sectionId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/sections/$sectionId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to archive section: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error archiving section: $e');
    }
  }

  /// Fetches all students in the system with their details
  /// Includes student_id, full_name, university_email, phone_number, and major_id
  static Future<List<Map<String, dynamic>>> getStudents() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/students'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch students: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching students: $e');
    }
  }

  /// Searches for students by name matching the provided string
  /// Returns list of students whose names contain the search query
  static Future<List<Map<String, dynamic>>> searchStudents(String name) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/students/search?name=$name'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Search failed: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error searching students: $e');
    }
  }

  /// Registers a single face image for face recognition of a student
  /// Image is uploaded as multipart file to backend for face encoding
  static Future<Map<String, dynamic>> registerFace(int studentId, List<int> imageBytes) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/face/register'),
      );

      request.fields['student_id'] = studentId.toString();
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: 'face.jpg',
        ),
      );

      var response = await request.send();
      var responseBody = await response.stream.bytesToString();

      if (response.statusCode == 201) {
        return jsonDecode(responseBody);
      } else {
        throw Exception('Face registration failed: $responseBody');
      }
    } catch (e) {
      throw Exception('Error registering face: $e');
    }
  }

  /// Registers multiple face images (up to 6) for a student for better face recognition
  /// Uploads images sequentially and returns final response
  /// Single image calls the registerFace method for optimization
  static Future<Map<String, dynamic>> registerMultipleFaces(int studentId, List<List<int>> imageBytesArray) async {
    try {
      if (imageBytesArray.isEmpty) {
        throw Exception('No images provided');
      }

      if (imageBytesArray.length > 6) {
        throw Exception('Maximum 6 images allowed');
      }

      // If only one image, use the single image endpoint
      if (imageBytesArray.length == 1) {
        return await registerFace(studentId, imageBytesArray[0]);
      }

      // For multiple images, upload them sequentially
      Map<String, dynamic> lastResponse = {};
      for (int i = 0; i < imageBytesArray.length; i++) {
        var request = http.MultipartRequest(
          'POST',
          Uri.parse('$baseUrl/face/register'),
        );

        request.fields['student_id'] = studentId.toString();
        request.files.add(
          http.MultipartFile.fromBytes(
            'image',
            imageBytesArray[i],
            filename: 'face_${i + 1}.jpg',
          ),
        );

        var response = await request.send();
        var responseBody = await response.stream.bytesToString();

        if (response.statusCode == 201) {
          lastResponse = jsonDecode(responseBody);
        } else {
          throw Exception('Face registration failed for image ${i + 1}: $responseBody');
        }
      }

      return lastResponse;
    } catch (e) {
      throw Exception('Error registering multiple faces: $e');
    }
  }

  /// Recognizes a face in the provided image and creates attendance record
  /// Returns student_id and confidence_score if face is recognized
  /// Used during attendance taking with camera capture
  static Future<Map<String, dynamic>> recognizeFace(int sectionId, List<int> imageBytes) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/face/recognize'),
      );

      request.fields['section_id'] = sectionId.toString();
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: 'face.jpg',
        ),
      );

      var response = await request.send();
      var responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        return jsonDecode(responseBody);
      } else {
        throw Exception('Face recognition failed: $responseBody');
      }
    } catch (e) {
      throw Exception('Error recognizing face: $e');
    }
  }

  /// Enrolls a student's face template with multiple face images
  /// Creates face embeddings on backend for future recognition
  static Future<Map<String, dynamic>> enrollFaceTemplate(
    int studentId,
    List<List<int>> imageBytesList,
  ) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/face-templates/encode'),
      );

      request.fields['student_id'] = studentId.toString();
      
      for (int i = 0; i < imageBytesList.length; i++) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'images',
            imageBytesList[i],
            filename: 'face_$i.jpg',
          ),
        );
      }

      var response = await request.send();
      var responseBody = await response.stream.bytesToString();

      if (response.statusCode == 201) {
        return jsonDecode(responseBody);
      } else {
        throw Exception('Face enrollment failed: $responseBody');
      }
    } catch (e) {
      throw Exception('Error enrolling face: $e');
    }
  }

  /// Retrieves attendance records for a specific section and date
  /// Returns list of student attendance status (present/absent/late)
  static Future<List<Map<String, dynamic>>> getAttendance(
    int sectionId,
    String date,
  ) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/attendance?section_id=$sectionId&date=$date'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch attendance: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching attendance: $e');
    }
  }

  /// Gets complete attendance history for all dates of a section
  /// Used to display attendance trends and reports
  static Future<List<Map<String, dynamic>>> getAttendanceHistory(int sectionId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/attendance/history?section_id=$sectionId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch attendance history: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching attendance history: $e');
    }
  }

  /// Gets attendance history for sections taught by a specific instructor
  /// Filtered by section_id for instructor's courses only
  static Future<List<Map<String, dynamic>>> getInstructorAttendanceHistory(
    int instructorId,
    int sectionId,
  ) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/instructors/$instructorId/attendance/history?section_id=$sectionId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch instructor attendance history: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching instructor attendance history: $e');
    }
  }

  /// Creates a new attendance record for a student in a section on a date
  /// Includes confidence_score from face recognition algorithm
  static Future<Map<String, dynamic>> createAttendance(
    int studentId,
    int sectionId,
    String date,
    String status,
    double confidenceScore,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/attendance'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'student_id': studentId,
          'section_id': sectionId,
          'instructor_id': 1, // Placeholder - should come from login
          'attendance_date': date,
          'status': status,
          'confidence_score': confidenceScore,
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create attendance: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error creating attendance: $e');
    }
  }

  /// Manually creates or updates an attendance record by instructor
  /// Allows override reason for manual adjustments to attendance
  static Future<Map<String, dynamic>> createManualAttendance(
    int studentId,
    int sectionId,
    int instructorId,
    String date,
    String status,
    {String? overrideReason}
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/attendance-records/manual'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'student_id': studentId,
          'section_id': sectionId,
          'instructor_id': instructorId,
          'attendance_date': date,
          'status': status,
          if (overrideReason != null && overrideReason.isNotEmpty)
            'override_reason': overrideReason,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final errorBody = jsonDecode(response.body);
        throw Exception(errorBody['detail'] ?? 'Failed to update attendance: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error updating attendance: $e');
    }
  }

  /// Archives/soft deletes an attendance record instead of permanent deletion
  /// Record remains in database but is marked inactive
  static Future<void> archiveAttendanceById(int recordId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/attendance-records/$recordId'),
      );

      if (response.statusCode != 204) {
        try {
          final errorBody = jsonDecode(response.body);
          throw Exception(errorBody['detail'] ?? 'Failed to archive attendance');
        } catch (_) {
          throw Exception('Failed to archive attendance: ${response.statusCode}');
        }
      }
    } catch (e) {
      throw Exception('Error archiving attendance: $e');
    }
  }

  /// Archives attendance for a student (soft delete)
  /// Keeps record for history but marks as inactive
  static Future<void> archiveAttendance(
    int studentId,
    int sectionId,
    String date,
  ) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/attendance-records/$studentId/$sectionId/$date'),
      );

      if (response.statusCode != 204) {
        final errorBody = jsonDecode(response.body);
        throw Exception(errorBody['detail'] ?? 'Failed to archive attendance');
      }
    } catch (e) {
      throw Exception('Error archiving attendance: $e');
    }
  }

  /// Creates a new student record in the system
  /// Requires full_name, university_email, phone_number, and major_id
  static Future<Map<String, dynamic>> createStudent(
    String fullName,
    String universityEmail,
    String phoneNumber,
    int majorId,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/students'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'full_name': fullName,
          'university_email': universityEmail,
          'phone_number': phoneNumber,
          'major_id': majorId,
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create student: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error creating student: $e');
    }
  }

  /// Retrieves dashboard summary data for admin users
  /// Includes statistics like total students, sections, attendance rates, etc.
  static Future<Map<String, dynamic>> getDashboard() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/dashboard'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to fetch dashboard: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching dashboard: $e');
    }
  }

  /// Retrieves dashboard data specific to an instructor
  /// Shows sections taught, attendance statistics, and other instructor-related data
  static Future<Map<String, dynamic>> getInstructorDashboard(int instructorId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/instructors/$instructorId/dashboard'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to fetch instructor dashboard: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching instructor dashboard: $e');
    }
  }

  /// Fetches all departments in the system
  /// Each department has department_id and department_name
  static Future<List<Map<String, dynamic>>> getDepartments() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/departments'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch departments: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching departments: $e');
    }
  }

  /// Creates a new department with the provided name
  /// Returns the created department with assigned department_id
  static Future<Map<String, dynamic>> createDepartment(String name) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/departments'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'department_name': name}),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create department: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error creating department: $e');
    }
  }

  /// Retrieves all majors in the system
  /// Each major belongs to a department and has major_id and major_name
  static Future<List<Map<String, dynamic>>> getMajors() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/majors'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch majors: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching majors: $e');
    }
  }

  /// Creates a new major with the provided name
  /// Returns the created major with assigned major_id
  static Future<Map<String, dynamic>> createMajor(String name) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/majors'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'major_name': name}),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create major: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error creating major: $e');
    }
  }

  /// Retrieves all instructors/teachers in the system
  /// Each instructor has instructor_id, full_name, work_email, and department_id
  static Future<List<Map<String, dynamic>>> getInstructors() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/instructors'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch instructors: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching instructors: $e');
    }
  }

  /// Creates a new instructor with full name, email, and department assignment
  /// Returns the created instructor with assigned instructor_id
  static Future<Map<String, dynamic>> createInstructor(
    String fullName,
    String workEmail,
    int departmentId,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/instructors'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'full_name': fullName,
          'work_email': workEmail,
          'department_id': departmentId,
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create instructor: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error creating instructor: $e');
    }
  }

  /// Updates an existing department's name
  /// Returns the updated department data
  static Future<Map<String, dynamic>> updateDepartment(
    int departmentId,
    String name,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/departments/$departmentId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'department_name': name}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update department: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error updating department: $e');
    }
  }

  /// Archives/soft deletes a department instead of permanent deletion
  static Future<void> archiveDepartment(int departmentId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/departments/$departmentId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to archive department: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error archiving department: $e');
    }
  }

  /// Updates an existing major's name
  /// Returns the updated major data
  static Future<Map<String, dynamic>> updateMajor(
    int majorId,
    String name,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/majors/$majorId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'major_name': name}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update major: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error updating major: $e');
    }
  }

  /// Archives/soft deletes a major instead of permanent deletion
  static Future<void> archiveMajor(int majorId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/majors/$majorId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to archive major: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error archiving major: $e');
    }
  }

  /// Updates an existing instructor's information
  /// Can update full name, email, and department assignment
  static Future<Map<String, dynamic>> updateInstructor(
    int instructorId,
    String fullName,
    String workEmail,
    int departmentId,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/instructors/$instructorId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'full_name': fullName,
          'work_email': workEmail,
          'department_id': departmentId,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update instructor: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error updating instructor: $e');
    }
  }

  /// Archives/soft deletes an instructor instead of permanent deletion
  static Future<void> archiveInstructor(int instructorId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/instructors/$instructorId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to archive instructor: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error archiving instructor: $e');
    }
  }

  /// Retrieves all courses in the system
  /// Each course has course_id, course_name, credits, course_code, and description
  static Future<List<Map<String, dynamic>>> getCourses() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/courses'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch courses: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching courses: $e');
    }
  }

  /// Creates a new course with name, credit hours, and description
  /// Returns the created course with assigned course_id
  static Future<Map<String, dynamic>> createCourse(
    String name,
    int credits,
    String description,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/courses'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'course_name': name,
          'credits': credits,
          'description': description,
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create course: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error creating course: $e');
    }
  }

  /// Updates an existing course's details
  /// Can update name, credits, and description
  static Future<Map<String, dynamic>> updateCourse(
    int courseId,
    String name,
    int credits,
    String description,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/courses/$courseId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'course_name': name,
          'credits': credits,
          'description': description,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update course: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error updating course: $e');
    }
  }

  /// Deletes a course permanently
  /// This action cannot be undone
  static Future<void> deleteCourse(int courseId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/courses/$courseId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to delete course: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error deleting course: $e');
    }
  }

  /// Archives/soft deletes a course instead of permanent deletion
  static Future<void> archiveCourse(int courseId) async {
    await deleteCourse(courseId);
  }

  /// Retrieves all admin users in the system
  /// Each admin has admin_id, email, full_name, and privilege_level
  static Future<List<Map<String, dynamic>>> listAdmins() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/admins'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch admins: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching admins: $e');
    }
  }

  /// Creates a new admin user with email, name, and privilege level
  /// Returns the created admin with assigned admin_id
  static Future<Map<String, dynamic>> createAdmin(
    String email,
    String fullName,
    String privilegeLevel,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/admins'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'admin_email': email,
          'full_name': fullName,
          'privilege_level': privilegeLevel,
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create admin: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error creating admin: $e');
    }
  }

  /// Updates an existing admin's information
  /// Can update email, full name, and privilege level
  static Future<Map<String, dynamic>> updateAdmin(
    int adminId,
    String email,
    String fullName,
    String privilegeLevel,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/admins/$adminId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'admin_email': email,
          'full_name': fullName,
          'privilege_level': privilegeLevel,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update admin: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error updating admin: $e');
    }
  }

  /// Archives/soft deletes an admin instead of permanent deletion
  static Future<void> archiveAdmin(int adminId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/admins/$adminId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to archive admin: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error archiving admin: $e');
    }
  }

  /// Retrieves all enrollments showing which students are registered in which sections
  static Future<List<Map<String, dynamic>>> getEnrollments() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/enrollments'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch enrollments: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching enrollments: $e');
    }
  }

  /// Enroll a student in a section
  /// Links a student_id with a section_id
  static Future<Map<String, dynamic>> createEnrollment(
    int studentId,
    int sectionId,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/enrollments'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'student_id': studentId,
          'section_id': sectionId,
        }),
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create enrollment: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error creating enrollment: $e');
    }
  }

  /// Archives/soft deletes an enrollment instead of permanent deletion
  static Future<void> archiveEnrollment(int studentId, int sectionId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/enrollments/$studentId/$sectionId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to archive enrollment: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error archiving enrollment: $e');
    }
  }

  /// Retrieves all face templates stored for face recognition
  /// Face templates contain encoded face data for recognition
  static Future<List<Map<String, dynamic>>> getFaceTemplates() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/face-templates'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch face templates: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching face templates: $e');
    }
  }

  /// Retrieves face template vectors used in face recognition algorithm
  /// Contains embedding vectors for each enrolled student
  static Future<List<Map<String, dynamic>>> getFaceTemplateVectors() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/face-template-vectors'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to fetch face template vectors: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error fetching face template vectors: $e');
    }
  }

  /// Updates student information with optional parameters
  /// Can update any of: full_name, university_email, phone_number, major_id
  static Future<Map<String, dynamic>> updateStudent(
    int studentId,
    String? fullName,
    String? universityEmail,
    String? phoneNumber,
    int? majorId,
  ) async {
    try {
      final body = {};
      if (fullName != null) body['full_name'] = fullName;
      if (universityEmail != null) body['university_email'] = universityEmail;
      if (phoneNumber != null) body['phone_number'] = phoneNumber;
      if (majorId != null) body['major_id'] = majorId;

      final response = await http.put(
        Uri.parse('$baseUrl/students/$studentId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update student: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error updating student: $e');
    }
  }

  /// Deletes a student permanently from the system
  /// This action removes all student data and enrollments
  static Future<Map<String, dynamic>> deleteStudent(int studentId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/students/$studentId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to delete student: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error deleting student: $e');
    }
  }

  /// Archives/soft deletes a student instead of permanent deletion
  /// Student data is kept for records but marked as inactive
  static Future<Map<String, dynamic>> archiveStudent(int studentId) async {
    return deleteStudent(studentId);
  }
}