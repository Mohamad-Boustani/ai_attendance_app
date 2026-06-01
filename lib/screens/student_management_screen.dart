/// Student Management Screen - CRUD operations for student records
/// Display all students, search, filter by major, add/edit/delete students
/// Integrated with face recognition for student face data

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/app_colors.dart';
import 'register_student_screen.dart';

/// StudentManagementScreen Widget - Stateful widget for student CRUD
class StudentManagementScreen extends StatefulWidget {
  const StudentManagementScreen({super.key});

  @override
  State<StudentManagementScreen> createState() =>
      _StudentManagementScreenState();
}

/// State class for StudentManagementScreen
/// Manages student list, search, filtering, and CRUD operations
class _StudentManagementScreenState extends State<StudentManagementScreen> {
  /// Future for fetching all students
  late Future<List<Map<String, dynamic>>> studentsFuture;
  /// Controller for search/filter input
  final searchController = TextEditingController();
  /// List of all students from API
  List<Map<String, dynamic>> allStudents = [];
  /// List of all available majors
  List<Map<String, dynamic>> majors = [];
  /// Currently selected major for filtering (null = all)
  int? selectedMajorId;

  @override
  void initState() {
    super.initState();
    /// Load students and majors on screen initialization
    _loadStudents();
    _loadMajors();
  }

  /// Fetches all students from the API
  /// Updates UI and stores in allStudents list
  void _loadStudents() {
    studentsFuture = ApiService.getStudents().then((students) {
      setState(() => allStudents = students);
      return students;
    });
  }

  /// Loads all available majors for filtering dropdown
  /// Continues even if load fails to keep page usable
  Future<void> _loadMajors() async {
    try {
      final loadedMajors = await ApiService.getMajors();
      if (mounted) {
        setState(() {
          majors = loadedMajors;
        });
      }
    } catch (_) {
      // Keep the page usable even if majors fail to load.
    }
  }

  /// Safely converts any dynamic value to integer
  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  /// Gets major name from major object
  String _majorLabel(Map<String, dynamic> major) {
    return major['major_name'] ?? major['name'] ?? 'Unknown Major';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Student Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showCreateStudentDialog(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _loadStudents());
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by name...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {});
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  value: selectedMajorId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Filter by Major',
                    prefixIcon: const Icon(Icons.school),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All Majors'),
                    ),
                    ...majors.map<DropdownMenuItem<int?>>((major) {
                      final majorId = _asInt(major['major_id'] ?? major['id']);
                      return DropdownMenuItem<int?>(
                        value: majorId,
                        child: Text(_majorLabel(major)),
                      );
                    }),
                  ],
                  onChanged: (value) {
                    setState(() {
                      selectedMajorId = value;
                    });
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: studentsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, color: Colors.red, size: 48),
                        const SizedBox(height: 16),
                        Text('Error: ${snapshot.error}'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            setState(() => _loadStudents());
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                final students = snapshot.data ?? [];
                var filteredStudents = students;

                if (searchController.text.isNotEmpty) {
                  filteredStudents = students
                      .where((student) =>
                          (student['full_name'] ?? '')
                              .toLowerCase()
                              .contains(searchController.text.toLowerCase()))
                      .toList();
                }

                if (selectedMajorId != null) {
                  filteredStudents = filteredStudents
                    .where((student) =>
                      _asInt(student['major_id'] ?? student['majorId']) ==
                      selectedMajorId)
                    .toList();
                }

                if (filteredStudents.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.person_off, size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text('No students found'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: filteredStudents.length,
                  itemBuilder: (context, index) {
                    final student = filteredStudents[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primaryBlue,
                          child: Text(
                            (student['full_name'] ?? 'S').substring(0, 1),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(
                          student['full_name'] ?? 'N/A',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (student['major_name'] != null)
                              Text(
                                'Major: ${student['major_name']}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            Text(
                              student['university_email'] ?? 'N/A',
                              style: const TextStyle(fontSize: 12),
                            ),
                            if (student['phone_number'] != null)
                              Text(
                                'Phone: ${student['phone_number']}',
                                style: const TextStyle(fontSize: 11),
                              ),
                          ],
                        ),
                        trailing: PopupMenuButton(
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              child: const Row(
                                children: [
                                  Icon(Icons.edit, size: 18),
                                  SizedBox(width: 8),
                                  Text('Edit'),
                                ],
                              ),
                              onTap: () => _showEditStudentDialog(student),
                            ),
                            PopupMenuItem(
                              child: const Row(
                                children: [
                                  Icon(Icons.archive, size: 18, color: Colors.red),
                                  SizedBox(width: 8),
                                  Text('Archive', style: TextStyle(color: Colors.red)),
                                ],
                              ),
                              onTap: () => _archiveStudent(student),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showCreateStudentDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const RegisterStudentScreen(),
      ),
    ).then((_) {
      // Refresh student list when returning from RegisterStudentScreen
      setState(() => _loadStudents());
    });
  }

  void _showEditStudentDialog(Map<String, dynamic> student) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RegisterStudentScreen(
          studentData: student,
          isEditMode: true,
        ),
      ),
    ).then((_) {
      // Refresh student list when returning from RegisterStudentScreen
      setState(() => _loadStudents());
    });
  }

  void _archiveStudent(Map<String, dynamic> student) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive Student'),
        content: Text(
          'Are you sure you want to archive ${student['full_name']}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await ApiService.archiveStudent(student['student_id']);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Student archived successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  _loadStudents();
                  Future.delayed(const Duration(milliseconds: 300), _loadStudents);
                }
              } catch (e) {
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}
