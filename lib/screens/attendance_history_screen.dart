import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  final int? instructorId;

  const AttendanceHistoryScreen({
    super.key,
    this.instructorId,
  });

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  int? selectedSectionId;
  DateTime? selectedDate;

  final searchController = TextEditingController();

  List<Map<String, dynamic>> sections = [];
  List<Map<String, dynamic>> courses = [];
  List<Map<String, dynamic>> attendanceData = [];
  List<Map<String, dynamic>> filteredData = [];
  final Map<int, String> studentNameById = {};
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _courseLabelById(int courseId) {
    final course = courses.cast<Map<String, dynamic>?>().firstWhere(
          (c) => _asInt(c?['course_id']) == courseId,
          orElse: () => null,
        );
    if (course == null) return 'Course #$courseId';
    final code = (course['course_code'] ?? '').toString().trim();
    final name = (course['course_name'] ?? '').toString().trim();
    if (code.isNotEmpty && name.isNotEmpty) return '$code - $name';
    if (name.isNotEmpty) return name;
    if (code.isNotEmpty) return code;
    return 'Course #$courseId';
  }

  String _sectionLabel(Map<String, dynamic> section) {
    final sectionId = _asInt(section['section_id']);
    final courseId = _asInt(section['course_id']);
    final sectionName = (section['section_name'] ?? section['name'] ?? '')
        .toString()
        .trim();
    final coursePart = _courseLabelById(courseId);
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

  String _selectedSectionLabel() {
    if (selectedSectionId == null) return 'Unknown section';
    final section = sections.cast<Map<String, dynamic>?>().firstWhere(
          (s) => _asInt(s?['section_id']) == selectedSectionId,
          orElse: () => null,
        );
    if (section == null) return 'Section ${_sectionLetter(selectedSectionId!)}';
    return _sectionLabel(section);
  }

  String _formatDateIso(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  Future<void> _loadInitialData() async {
    setState(() => isLoading = true);
    try {
      final loadedSections = widget.instructorId != null
          ? await ApiService.getInstructorSections(widget.instructorId!)
          : await ApiService.getSections();
      final loadedCourses = await ApiService.getCourses();
      if (!mounted) return;

      setState(() {
        sections = loadedSections;
        courses = loadedCourses;
        if (sections.isNotEmpty) {
          selectedSectionId ??= _asInt(sections.first['section_id']);
        }
      });

      if (selectedSectionId != null) {
        await _loadAttendanceForSection(selectedSectionId!);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load attendance data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _loadAttendanceForSection(int sectionId) async {
    setState(() => isLoading = true);
    try {
      final history = widget.instructorId != null
          ? await ApiService.getInstructorAttendanceHistory(widget.instructorId!, sectionId)
          : await ApiService.getAttendanceHistory(sectionId);
      final students = await ApiService.getSectionStudents(sectionId);

      if (!mounted) return;
      setState(() {
        attendanceData = history;
        studentNameById.clear();
        for (final student in students) {
          final id = _asInt(student['student_id']);
          if (id != 0) {
            studentNameById[id] =
                (student['full_name'] ?? student['name'] ?? 'Student #$id')
                    .toString();
          }
        }
      });
      _applyFilters();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load history: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void searchStudent(String query) {
    _applyFilters();
  }

  void _applyFilters() {
    final search = searchController.text.toLowerCase();
    final targetDate = selectedDate != null ? _formatDateIso(selectedDate!) : null;

    setState(() {
      filteredData = attendanceData.where((record) {
        final studentId = _asInt(record['student_id']);
        final studentName =
            (studentNameById[studentId] ?? 'Student #$studentId').toLowerCase();
        final studentIdText = studentId.toString().toLowerCase();
        final status = (record['status'] ?? '').toString().toLowerCase();
        final attendanceDate = (record['attendance_date'] ?? '').toString();
        final datePart = attendanceDate.length >= 10
            ? attendanceDate.substring(0, 10)
            : attendanceDate;

        final matchesSearch = search.isEmpty ||
            studentName.contains(search) ||
            studentIdText.contains(search) ||
            status.contains(search) ||
            datePart.toLowerCase().contains(search);
        final matchesDate = targetDate == null || datePart == targetDate;

        return matchesSearch && matchesDate;
      }).toList();
    });
  }

  Future<void> pickDate() async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      setState(() {
        selectedDate = pickedDate;
      });
      _applyFilters();
    }
  }

  void clearDateFilter() {
    setState(() {
      selectedDate = null;
    });
    _applyFilters();
  }

  String formatDate(DateTime date) {
    return "${date.year}-${date.month}-${date.day}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("Attendance History"),
      ),
      body: Center(
        child: Container(
          width: Responsive.maxWidth(context),
          padding: EdgeInsets.all(Responsive.isMobile(context) ? 16 : 20),
          child: Column(
            children: [
              // Section and Date Filter
              Responsive.isMobile(context)
                  ? Column(
                      children: [
                        // Section dropdown
                        DropdownButtonFormField<int>(
                          value: selectedSectionId,
                          isExpanded: true,
                          items: sections
                              .map(
                                (section) => DropdownMenuItem<int>(
                                  value: _asInt(section['section_id']),
                                  child: Text(
                                    _sectionLabel(section),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              selectedSectionId = value;
                            });
                            _loadAttendanceForSection(value);
                          },
                          decoration: InputDecoration(
                            labelText: "Select Section",
                            border: const OutlineInputBorder(),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            suffixIcon: isLoading
                                ? const Padding(
                                    padding: EdgeInsets.all(10),
                                    child: SizedBox(
                                      height: 16,
                                      width: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Date filter
                        TextField(
                          readOnly: true,
                          onTap: pickDate,
                          decoration: InputDecoration(
                            labelText: "Date Filter",
                            border: const OutlineInputBorder(),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            suffixIcon: selectedDate == null
                                ? const Icon(Icons.calendar_today)
                                : IconButton(
                                    icon: const Icon(Icons.clear),
                                    tooltip: 'Clear date filter',
                                    onPressed: clearDateFilter,
                                  ),
                            hintText: selectedDate == null
                                ? 'All dates'
                                : formatDate(selectedDate!),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: selectedSectionId,
                            isExpanded: true,
                            items: sections
                                .map(
                                  (section) => DropdownMenuItem<int>(
                                    value: _asInt(section['section_id']),
                                    child: Text(
                                      _sectionLabel(section),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() {
                                selectedSectionId = value;
                              });
                              _loadAttendanceForSection(value);
                            },
                            decoration: InputDecoration(
                              labelText: "Select Section",
                              border: const OutlineInputBorder(),
                              suffixIcon: isLoading
                                  ? const Padding(
                                      padding: EdgeInsets.all(10),
                                      child: SizedBox(
                                        height: 16,
                                        width: 16,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            readOnly: true,
                            onTap: pickDate,
                            decoration: InputDecoration(
                              labelText: "Date Filter",
                              border: const OutlineInputBorder(),
                              suffixIcon: selectedDate == null
                                  ? const Icon(Icons.calendar_today)
                                  : IconButton(
                                      icon: const Icon(Icons.clear),
                                      tooltip: 'Clear date filter',
                                      onPressed: clearDateFilter,
                                    ),
                              hintText: selectedDate == null
                                  ? 'All dates'
                                  : formatDate(selectedDate!),
                            ),
                          ),
                        ),
                      ],
                    ),
              const SizedBox(height: 15),

              TextField(
                controller: searchController,
                onChanged: searchStudent,
                decoration: InputDecoration(
                  hintText: "Search by student name, ID, or status...",
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  selectedDate == null
                      ? "${_selectedSectionLabel()} - All Dates"
                      : "${_selectedSectionLabel()} - ${formatDate(selectedDate!)}",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).textTheme.bodyLarge!.color,
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Expanded(
                child: filteredData.isEmpty
                    ? const Center(
                  child: Text(
                    "No attendance records found",
                    style: TextStyle(fontSize: 18),
                  ),
                )
                    : ListView.builder(
                  itemCount: filteredData.length,
                  itemBuilder: (context, index) {
                    final student = filteredData[index];
                    final status = (student['status'] ?? '').toString();
                    final isPresent = status.toLowerCase() == 'present';
                    final studentId = _asInt(student['student_id']);
                    final studentName =
                        studentNameById[studentId] ?? 'Student #$studentId';
                    final isManualOverride = student['manual_override'] == true;
                    final attendanceDate = (student['attendance_date'] ?? '').toString();
                    final datePart = attendanceDate.length >= 10
                        ? attendanceDate.substring(0, 10)
                        : 'N/A';
                    final isMobile = Responsive.isMobile(context);

                    return Card(
                      elevation: 3,
                      margin: EdgeInsets.only(bottom: isMobile ? 8 : 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 8 : 12,
                          vertical: isMobile ? 4 : 8,
                        ),
                        child: Row(
                          children: [
                            // Leading icon
                            Padding(
                              padding: EdgeInsets.only(right: isMobile ? 8 : 12),
                              child: Icon(
                                isPresent
                                    ? Icons.check_circle
                                    : Icons.cancel,
                                color: isPresent
                                    ? AppColors.successGreen
                                    : AppColors.dangerRed,
                                size: isMobile ? 24 : 28,
                              ),
                            ),
                            // Title and subtitle
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    studentName,
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: isMobile ? 13 : 14,
                                    ),
                                  ),
                                  SizedBox(height: isMobile ? 2 : 4),
                                  Text(
                                    'ID: $studentId • $datePart',
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: isMobile ? 11 : 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  if (isManualOverride) ...[
                                    SizedBox(height: isMobile ? 2 : 4),
                                    Text(
                                      'Manual override${(student['override_reason'] ?? '').toString().isNotEmpty ? ' • ${student['override_reason']}' : ''}',
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontSize: isMobile ? 10 : 11,
                                        color: Colors.orange,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            // Status badge
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 8 : 12,
                                vertical: isMobile ? 4 : 6,
                              ),
                              decoration: BoxDecoration(
                                color: isPresent
                                    ? AppColors.successGreen
                                    : AppColors.dangerRed,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                status.isEmpty ? 'Unknown' : status,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isMobile ? 11 : 12,
                                ),
                              ),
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
        ),
      ),
    );
  }
}