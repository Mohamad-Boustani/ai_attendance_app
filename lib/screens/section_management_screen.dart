import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SectionManagementScreen extends StatefulWidget {
  const SectionManagementScreen({super.key});

  @override
  State<SectionManagementScreen> createState() =>
      _SectionManagementScreenState();
}

class _SectionManagementScreenState extends State<SectionManagementScreen> {
  List<Map<String, dynamic>> sections = [];
  List<Map<String, dynamic>> filteredSections = [];
  List<Map<String, dynamic>> courses = [];
  List<Map<String, dynamic>> instructors = [];
  final searchCtrl = TextEditingController();
  bool isLoading = false;

  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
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

  @override
  void initState() {
    super.initState();
    _loadData();
    searchCtrl.addListener(_filterSections);
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    super.dispose();
  }

  void _filterSections() {
    final query = searchCtrl.text.toLowerCase();
    setState(() {
      filteredSections = sections
          .where((s) =>
              (s['semester'] ?? '').toString().toLowerCase().contains(query) ||
              (s['days'] ?? '').toString().toLowerCase().contains(query))
          .toList();
    });
  }

  void _loadData() async {
    setState(() => isLoading = true);
    try {
      final sectionData = await ApiService.getSections();
      final courseData = await ApiService.getCourses();
      final instructorData = await ApiService.getInstructors();
      
      setState(() {
        sections = sectionData;
        filteredSections = sectionData;
        courses = courseData;
        instructors = instructorData;
      });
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

  void _showCreateSectionDialog() {
    int selectedCourseId = courses.isNotEmpty ? courses[0]['course_id'] : 0;
    int selectedInstructorId =
        instructors.isNotEmpty ? instructors[0]['instructor_id'] : 0;
    final semesterCtrl = TextEditingController();
    final daysCtrl = TextEditingController();
    final startTimeCtrl = TextEditingController();
    final endTimeCtrl = TextEditingController();
    final roomCtrl = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Create Section'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: selectedCourseId,
                  decoration: InputDecoration(
                    labelText: 'Course',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: courses
                      .map<DropdownMenuItem<int>>((c) => DropdownMenuItem<int>(
                            value: c['course_id'] as int,
                            child: Text(c['course_name'] ?? 'N/A'),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() => selectedCourseId = value ?? 0);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: selectedInstructorId,
                  decoration: InputDecoration(
                    labelText: 'Instructor',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: instructors
                      .map<DropdownMenuItem<int>>((i) => DropdownMenuItem<int>(
                            value: i['instructor_id'] as int,
                            child: Text(i['full_name'] ?? 'N/A'),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() => selectedInstructorId = value ?? 0);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: semesterCtrl,
                  decoration: InputDecoration(
                    labelText: 'Semester',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: daysCtrl,
                  decoration: InputDecoration(
                    labelText: 'Days (e.g., MWF)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: startTimeCtrl,
                  decoration: InputDecoration(
                    labelText: 'Start Time (e.g., 09:00)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: endTimeCtrl,
                  decoration: InputDecoration(
                    labelText: 'End Time (e.g., 10:30)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: roomCtrl,
                  decoration: InputDecoration(
                    labelText: 'Room Number',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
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
                      if (semesterCtrl.text.isEmpty ||
                          daysCtrl.text.isEmpty ||
                          startTimeCtrl.text.isEmpty ||
                          endTimeCtrl.text.isEmpty ||
                          roomCtrl.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please fill all required fields'),
                          ),
                        );
                        return;
                      }

                      setState(() => isLoading = true);
                      try {
                        await ApiService.createSection(
                          selectedCourseId,
                          selectedInstructorId,
                          semesterCtrl.text,
                          daysCtrl.text,
                          startTimeCtrl.text,
                          endTimeCtrl.text,
                          roomCtrl.text,
                        );

                        if (mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Section created successfully'),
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

  void _showEditSectionDialog(Map<String, dynamic> section) {
    int selectedCourseId = section['course_id'] ?? 0;
    int selectedInstructorId = section['instructor_id'] ?? 0;
    final semesterCtrl =
        TextEditingController(text: section['semester'] ?? '');
    final daysCtrl = TextEditingController(text: section['days'] ?? '');
    final startTimeCtrl =
        TextEditingController(text: section['start_time'] ?? '');
    final endTimeCtrl =
        TextEditingController(text: section['end_time'] ?? '');
    final roomCtrl =
        TextEditingController(text: section['room_number'] ?? '');
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Edit Section'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: selectedCourseId,
                  decoration: InputDecoration(
                    labelText: 'Course',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: courses
                      .map<DropdownMenuItem<int>>((c) => DropdownMenuItem<int>(
                            value: c['course_id'] as int,
                            child: Text(c['course_name'] ?? 'N/A'),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() => selectedCourseId = value ?? 0);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: selectedInstructorId,
                  decoration: InputDecoration(
                    labelText: 'Instructor',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: instructors
                      .map<DropdownMenuItem<int>>((i) => DropdownMenuItem<int>(
                            value: i['instructor_id'] as int,
                            child: Text(i['full_name'] ?? 'N/A'),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() => selectedInstructorId = value ?? 0);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: semesterCtrl,
                  decoration: InputDecoration(
                    labelText: 'Semester',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: daysCtrl,
                  decoration: InputDecoration(
                    labelText: 'Days (e.g., MWF)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: startTimeCtrl,
                  decoration: InputDecoration(
                    labelText: 'Start Time (e.g., 09:00)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: endTimeCtrl,
                  decoration: InputDecoration(
                    labelText: 'End Time (e.g., 10:30)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: roomCtrl,
                  decoration: InputDecoration(
                    labelText: 'Room Number',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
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
                      if (semesterCtrl.text.isEmpty ||
                          daysCtrl.text.isEmpty ||
                          startTimeCtrl.text.isEmpty ||
                          endTimeCtrl.text.isEmpty ||
                          roomCtrl.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please fill all required fields'),
                          ),
                        );
                        return;
                      }

                      setState(() => isLoading = true);
                      try {
                        await ApiService.updateSection(
                          section['section_id'] ?? 0,
                          selectedCourseId,
                          selectedInstructorId,
                          semesterCtrl.text,
                          daysCtrl.text,
                          startTimeCtrl.text,
                          endTimeCtrl.text,
                          roomCtrl.text,
                        );

                        if (mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Section updated successfully'),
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
                  : const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  void _showArchiveConfirmation(Map<String, dynamic> section) {
    final parentContext = context;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive Section'),
        content: Text(
          'Are you sure you want to archive Section ${section['section_id']}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                await ApiService.archiveSection(section['section_id'] ?? 0);
                if (!mounted) return;
                ScaffoldMessenger.of(parentContext).showSnackBar(
                  const SnackBar(
                    content: Text('Section archived successfully'),
                    backgroundColor: Colors.green,
                  ),
                );
                await Future.delayed(const Duration(milliseconds: 250));
                if (mounted) {
                  _loadData();
                }
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(parentContext).showSnackBar(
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
        title: const Text('Section Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: courses.isEmpty || instructors.isEmpty
                ? null
                : _showCreateSectionDialog,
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
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search by semester or days...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          Expanded(
            child: isLoading && sections.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : filteredSections.isEmpty
                    ? Center(
                        child: Text(
                          searchCtrl.text.isEmpty
                              ? 'No sections found'
                              : 'No sections match your search',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: filteredSections.length,
                        itemBuilder: (context, index) {
                          final section = filteredSections[index];
                          final sectionId = _asInt(section['section_id']);
                          return Card(
                            child: ListTile(
                              title: Text('Section ${_sectionLetter(sectionId)}'),
                              subtitle: Text(
                                '${section['semester']} - ${section['days']} (${section['start_time']}-${section['end_time']})',
                              ),
                              trailing: PopupMenuButton(
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    child: const Text('Edit'),
                                    onTap: () =>
                                        _showEditSectionDialog(section),
                                  ),
                                  PopupMenuItem(
                                    child: const Text('Archive',
                                        style: TextStyle(color: Colors.red)),
                                    onTap: () =>
                                        _showArchiveConfirmation(section),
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
