import 'package:flutter/material.dart';
import '../services/api_service.dart';

class EnrollmentManagementScreen extends StatefulWidget {
  const EnrollmentManagementScreen({super.key});

  @override
  State<EnrollmentManagementScreen> createState() =>
      _EnrollmentManagementScreenState();
}

class _EnrollmentManagementScreenState extends State<EnrollmentManagementScreen> {
  List<Map<String, dynamic>> enrollments = [];
  List<Map<String, dynamic>> filteredEnrollments = [];
  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> sections = [];
  List<Map<String, dynamic>> courses = [];
  List<Map<String, dynamic>> instructors = [];
  final searchCtrl = TextEditingController();
  bool isLoading = false;
  int? selectedCourseId;
  int? selectedInstructorId;
  int? selectedSectionId;

  @override
  void initState() {
    super.initState();
    _loadData();
    searchCtrl.addListener(_filterEnrollments);
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    super.dispose();
  }

  void _filterEnrollments() {
    final query = searchCtrl.text.toLowerCase();
    setState(() {
      filteredEnrollments = enrollments
          .where((e) {
            final studentName = _getStudentNameById(_asInt(e['student_id']));
            final section = _getSectionById(_asInt(e['section_id']));
            final sectionLabel = section == null ? 'Unknown section' : _getSectionLabel(section);
            final courseId = _asInt(section?['course_id']);
            final instructorId = _asInt(section?['instructor_id']);
            final matchesCourse = selectedCourseId == null || selectedCourseId == courseId;
            final matchesInstructor =
                selectedInstructorId == null || selectedInstructorId == instructorId;
            final matchesSection =
                selectedSectionId == null || selectedSectionId == _asInt(e['section_id']);
            return (studentName.toLowerCase().contains(query) ||
                    sectionLabel.toLowerCase().contains(query)) &&
                matchesCourse &&
                matchesInstructor &&
                matchesSection;
          })
          .toList();
    });
  }

  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _getStudentNameById(int studentId) {
    if (studentId == 0) return 'Unknown student';
    final student = students.cast<Map<String, dynamic>?>().firstWhere(
          (s) => _asInt(s?['student_id']) == studentId,
          orElse: () => null,
        );
    return (student?['full_name'] ?? student?['name'] ?? 'Student #$studentId')
        .toString();
  }

  String _getCourseNameById(int courseId) {
    if (courseId == 0) return 'Unknown course';
    final course = courses.cast<Map<String, dynamic>?>().firstWhere(
          (c) => _asInt(c?['course_id']) == courseId,
          orElse: () => null,
        );
    final code = (course?['course_code'] ?? '').toString().trim();
    final name = (course?['course_name'] ?? '').toString().trim();
    if (code.isNotEmpty && name.isNotEmpty) return '$code - $name';
    if (name.isNotEmpty) return name;
    if (code.isNotEmpty) return code;
    return 'Course #$courseId';
  }

  String _getInstructorNameById(int instructorId) {
    if (instructorId == 0) return 'Unknown instructor';
    final instructor = instructors.cast<Map<String, dynamic>?>().firstWhere(
          (i) => _asInt(i?['instructor_id']) == instructorId,
          orElse: () => null,
        );
    final name = (instructor?['full_name'] ?? '').toString().trim();
    final email = (instructor?['work_email'] ?? '').toString().trim();
    if (name.isNotEmpty) return name;
    if (email.isNotEmpty) return email;
    return 'Instructor #$instructorId';
  }

  String _getSectionLabel(Map<String, dynamic> section) {
    final sectionId = _asInt(section['section_id']);
    final courseId = _asInt(section['course_id']);
    final linkedCourse = _getCourseNameById(courseId);
    final directCourseName = (section['course_name'] ?? '').toString().trim();
    final directCourseCode = (section['course_code'] ?? '').toString().trim();
    final sectionName = (section['section_name'] ?? section['name'] ?? '')
        .toString()
        .trim();

    String coursePart = linkedCourse;
    if (directCourseCode.isNotEmpty && directCourseName.isNotEmpty) {
      coursePart = '$directCourseCode - $directCourseName';
    } else if (directCourseName.isNotEmpty) {
      coursePart = directCourseName;
    } else if (directCourseCode.isNotEmpty) {
      coursePart = directCourseCode;
    }

    if (sectionName.isNotEmpty) {
      return '$coursePart | $sectionName (Section ${_sectionLetter(sectionId)})';
    }
    return '$coursePart | Section ${_sectionLetter(sectionId)}';
  }

  String _sectionLetter(int sectionId) {
    if (sectionId <= 0) return '?';
    var value = sectionId;
    final letters = <String>[];
    while (value > 0) {
      value--;
      letters.add(String.fromCharCode(65 + (value % 26)));
      value ~/= 26;
    }
    return letters.reversed.join();
  }

  String _getSectionLabelById(int sectionId) {
    if (sectionId == 0) return 'Unknown section';
    final section = _getSectionById(sectionId);
    if (section == null) return 'Section ${_sectionLetter(sectionId)}';
    return _getSectionLabel(section);
  }

  String _getEnrollmentLabel(Map<String, dynamic> enrollment) {
    final studentName = _getStudentNameById(_asInt(enrollment['student_id']));
    final sectionLabel = _getSectionLabelById(_asInt(enrollment['section_id']));
    return '$studentName -> $sectionLabel';
  }

  Map<String, dynamic>? _getSectionById(int sectionId) {
    if (sectionId == 0) return null;
    final section = sections.cast<Map<String, dynamic>?>().firstWhere(
          (s) => _asInt(s?['section_id']) == sectionId,
          orElse: () => null,
        );
    return section;
  }

  List<Map<String, dynamic>> get _filteredSections {
    return sections.where((section) {
      final courseId = _asInt(section['course_id']);
      final instructorId = _asInt(section['instructor_id']);
      final matchesCourse = selectedCourseId == null || selectedCourseId == courseId;
      final matchesInstructor =
          selectedInstructorId == null || selectedInstructorId == instructorId;
      return matchesCourse && matchesInstructor;
    }).toList();
  }

  void _loadData() async {
    setState(() => isLoading = true);
    try {
      final enrollmentData = await ApiService.getEnrollments();
      final studentData = await ApiService.getStudents();
      final sectionData = await ApiService.getSections();
      final courseData = await ApiService.getCourses();
      final instructorData = await ApiService.getInstructors();
      
      setState(() {
        enrollments = enrollmentData;
        filteredEnrollments = enrollmentData;
        students = studentData;
        sections = sectionData;
        courses = courseData;
        instructors = instructorData;
        if (selectedSectionId != null &&
            !_filteredSections.any((section) => _asInt(section['section_id']) == selectedSectionId)) {
          selectedSectionId = null;
        }
        if (selectedCourseId != null &&
            !sections.any((section) => _asInt(section['course_id']) == selectedCourseId)) {
          selectedCourseId = null;
        }
        if (selectedInstructorId != null &&
            !sections.any((section) => _asInt(section['instructor_id']) == selectedInstructorId)) {
          selectedInstructorId = null;
        }
      });
      _filterEnrollments();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _showCreateEnrollmentDialog() {
    int selectedStudentId =
      students.isNotEmpty ? _asInt(students[0]['student_id']) : 0;
    int selectedSectionId =
      _filteredSections.isNotEmpty ? _asInt(_filteredSections[0]['section_id']) :
      (sections.isNotEmpty ? _asInt(sections[0]['section_id']) : 0);
    bool isLoading = false;
    final dialogSections = _filteredSections.isNotEmpty ? _filteredSections : sections;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Create Enrollment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                value: selectedStudentId,
                decoration: InputDecoration(
                  labelText: 'Student',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                items: students
                    .map<DropdownMenuItem<int>>((s) => DropdownMenuItem<int>(
                          value: _asInt(s['student_id']),
                          child: Text(s['full_name'] ?? 'N/A'),
                        ))
                    .toList(),
                onChanged: (value) {
                  setState(() => selectedStudentId = value ?? 0);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: selectedSectionId,
                decoration: InputDecoration(
                  labelText: 'Section',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                items: dialogSections
                    .map<DropdownMenuItem<int>>((s) => DropdownMenuItem<int>(
                          value: _asInt(s['section_id']),
                          child: Text(_getSectionLabel(s)),
                        ))
                    .toList(),
                onChanged: (value) {
                  setState(() => selectedSectionId = value ?? 0);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      setState(() => isLoading = true);
                      try {
                        await ApiService.createEnrollment(
                          selectedStudentId,
                          selectedSectionId,
                        );

                        if (mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Enrollment created successfully'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          _loadData();
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      } finally {
                        setState(() => isLoading = false);
                      }
                    },
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditEnrollmentDialog(Map<String, dynamic> enrollment) {
    int selectedStudentId = _asInt(enrollment['student_id']);
    int selectedSectionId = _asInt(enrollment['section_id']);
    final int originalStudentId = selectedStudentId;
    final int originalSectionId = selectedSectionId;
    bool isLoading = false;
    final dialogSections = _filteredSections.isNotEmpty ? _filteredSections : sections;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Edit Enrollment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                value: selectedStudentId,
                decoration: InputDecoration(
                  labelText: 'Student',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                items: students
                    .map<DropdownMenuItem<int>>((s) => DropdownMenuItem<int>(
                          value: _asInt(s['student_id']),
                          child: Text((s['full_name'] ?? 'N/A').toString()),
                        ))
                    .toList(),
                onChanged: (value) {
                  setState(() => selectedStudentId = value ?? 0);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: selectedSectionId,
                decoration: InputDecoration(
                  labelText: 'Section',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                items: dialogSections
                    .map<DropdownMenuItem<int>>((s) => DropdownMenuItem<int>(
                          value: _asInt(s['section_id']),
                          child: Text(_getSectionLabel(s)),
                        ))
                    .toList(),
                onChanged: (value) {
                  setState(() => selectedSectionId = value ?? 0);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (selectedStudentId == 0 || selectedSectionId == 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please select both student and section.'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      if (selectedStudentId == originalStudentId &&
                          selectedSectionId == originalSectionId) {
                        Navigator.pop(context);
                        return;
                      }

                      setState(() => isLoading = true);
                      try {
                        if (selectedStudentId != originalStudentId ||
                            selectedSectionId != originalSectionId) {
                          await ApiService.createEnrollment(
                            selectedStudentId,
                            selectedSectionId,
                          );
                          await ApiService.archiveEnrollment(
                            originalStudentId,
                            originalSectionId,
                          );
                        }

                        if (mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Enrollment updated successfully'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          _loadData();
                          Future.delayed(const Duration(milliseconds: 300), _loadData);
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error updating enrollment: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      } finally {
                        setState(() => isLoading = false);
                      }
                    },
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showArchiveConfirmation(Map<String, dynamic> enrollment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive Enrollment'),
        content: Text(
          'Are you sure you want to archive ${_getEnrollmentLabel(enrollment)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await ApiService.archiveEnrollment(
                  _asInt(enrollment['student_id']),
                  _asInt(enrollment['section_id']),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Enrollment archived successfully'),
                    backgroundColor: Colors.green,
                  ),
                );
                _loadData();
                Future.delayed(const Duration(milliseconds: 300), _loadData);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Enrollment Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: students.isEmpty || sections.isEmpty
                ? null
                : _showCreateEnrollmentDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int?>(
                        value: selectedCourseId,
                        decoration: InputDecoration(
                          labelText: 'Filter by Course',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('All Courses'),
                          ),
                          ...courses.map<DropdownMenuItem<int?>>((course) => DropdownMenuItem<int?>(
                                value: _asInt(course['course_id']),
                                child: Text(_getCourseNameById(_asInt(course['course_id']))),
                              )),
                        ],
                        onChanged: (value) {
                          setState(() {
                            selectedCourseId = value;
                            selectedSectionId = null;
                          });
                          _filterEnrollments();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int?>(
                        value: selectedInstructorId,
                        decoration: InputDecoration(
                          labelText: 'Filter by Instructor',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('All Instructors'),
                          ),
                          ...instructors.map<DropdownMenuItem<int?>>((instructor) => DropdownMenuItem<int?>(
                                value: _asInt(instructor['instructor_id']),
                                child: Text(_getInstructorNameById(_asInt(instructor['instructor_id']))),
                              )),
                        ],
                        onChanged: (value) {
                          setState(() {
                            selectedInstructorId = value;
                            selectedSectionId = null;
                          });
                          _filterEnrollments();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int?>(
                        value: selectedSectionId,
                        decoration: InputDecoration(
                          labelText: 'Filter by Section',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('All Sections'),
                          ),
                          ..._filteredSections.map<DropdownMenuItem<int?>>((section) => DropdownMenuItem<int?>(
                                value: _asInt(section['section_id']),
                                child: Text(_getSectionLabel(section)),
                              )),
                        ],
                        onChanged: (value) {
                          setState(() {
                            selectedSectionId = value;
                          });
                          _filterEnrollments();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          selectedCourseId = null;
                          selectedInstructorId = null;
                          selectedSectionId = null;
                        });
                        _filterEnrollments();
                      },
                      icon: const Icon(Icons.clear),
                      label: const Text('Clear Filters'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search by student name, section, or course...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          Expanded(
            child: isLoading && enrollments.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : filteredEnrollments.isEmpty
                    ? Center(
                        child: Text(
                          searchCtrl.text.isEmpty
                              ? 'No enrollments found'
                              : 'No enrollments match your search',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: filteredEnrollments.length,
                        itemBuilder: (context, index) {
                          final enrollment = filteredEnrollments[index];
                          final studentName =
                              _getStudentNameById(_asInt(enrollment['student_id']));
                          final section = _getSectionById(_asInt(enrollment['section_id']));
                          final sectionLabel = section == null
                              ? _getSectionLabelById(_asInt(enrollment['section_id']))
                              : _getSectionLabel(section);
                          final instructorName = section == null
                              ? 'Unknown instructor'
                              : _getInstructorNameById(_asInt(section['instructor_id']));
                          final courseName = section == null
                              ? 'Unknown course'
                              : _getCourseNameById(_asInt(section['course_id']));
                          return Card(
                            child: ListTile(
                              title: Text(
                                '$studentName -> $sectionLabel',
                              ),
                              subtitle: Text(
                                '$courseName | $instructorName',
                              ),
                              leading: const Icon(Icons.assignment),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.orange),
                                    tooltip: 'Edit Enrollment',
                                    onPressed: () => _showEditEnrollmentDialog(enrollment),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.archive, color: Colors.red),
                                    tooltip: 'Archive Enrollment',
                                    onPressed: () => _showArchiveConfirmation(enrollment),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
