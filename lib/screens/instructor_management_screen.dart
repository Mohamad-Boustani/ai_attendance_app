import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/app_colors.dart';

class InstructorManagementScreen extends StatefulWidget {
  const InstructorManagementScreen({super.key});

  @override
  State<InstructorManagementScreen> createState() =>
      _InstructorManagementScreenState();
}

class _InstructorManagementScreenState extends State<InstructorManagementScreen> {
  late Future<List<Map<String, dynamic>>> instructorsFuture;
  late Future<List<Map<String, dynamic>>> departmentsFuture;
  final searchController = TextEditingController();
  List<Map<String, dynamic>> allInstructors = [];
  List<Map<String, dynamic>> departments = [];

  @override
  void initState() {
    super.initState();
    departmentsFuture = _loadDepartments();
    _loadInstructors();
  }

  Future<List<Map<String, dynamic>>> _loadDepartments() async {
    try {
      final depts = await ApiService.getDepartments();
      setState(() => departments = depts);
      return depts;
    } catch (e) {
      return [];
    }
  }

  void _loadInstructors() {
    instructorsFuture = ApiService.getInstructors().then((instructors) {
      setState(() => allInstructors = instructors);
      return instructors;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Instructor Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showCreateInstructorDialog(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _loadInstructors());
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or email...',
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
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: instructorsFuture,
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
                            setState(() => _loadInstructors());
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                final instructors = snapshot.data ?? [];
                var filtered = instructors;

                if (searchController.text.isNotEmpty) {
                  final query = searchController.text.toLowerCase();
                  filtered = instructors
                      .where((i) =>
                          (i['full_name'] ?? '')
                              .toLowerCase()
                              .contains(query) ||
                          (i['work_email'] ?? '')
                              .toLowerCase()
                              .contains(query))
                      .toList();
                }

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.person_off, size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text('No instructors found'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final instructor = filtered[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primaryBlue,
                          child: Text(
                            (instructor['full_name'] ?? 'I').substring(0, 1),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(
                          instructor['full_name'] ?? 'N/A',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              instructor['work_email'] ?? 'N/A',
                              style: const TextStyle(fontSize: 12),
                            ),
                            if (instructor['department_id'] != null)
                              Text(
                                'Dept ID: ${instructor['department_id']}',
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
                              onTap: () =>
                                  _showEditInstructorDialog(instructor),
                            ),
                            PopupMenuItem(
                              child: const Row(
                                children: [
                                  Icon(Icons.archive, size: 18, color: Colors.red),
                                  SizedBox(width: 8),
                                  Text('Archive',
                                      style: TextStyle(color: Colors.red)),
                                ],
                              ),
                              onTap: () => _archiveInstructor(instructor),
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

  void _showCreateInstructorDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    int selectedDeptId =
        departments.isNotEmpty ? departments.first['department_id'] : 1;
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Create New Instructor'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  decoration: InputDecoration(
                    labelText: 'Work Email',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: selectedDeptId,
                  decoration: InputDecoration(
                    labelText: 'Department',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: departments
                      .map<DropdownMenuItem<int>>((d) => DropdownMenuItem<int>(
                            value: d['department_id'] as int,
                            child: Text(d['department_name'] ?? 'N/A'),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() => selectedDeptId = value ?? 1);
                  },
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
                      if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please fill all required fields'),
                          ),
                        );
                        return;
                      }

                      setState(() => isLoading = true);
                      try {
                        await ApiService.createInstructor(
                          nameCtrl.text,
                          emailCtrl.text,
                          selectedDeptId,
                        );

                        if (mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Instructor created successfully'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          _loadInstructors();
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

  void _showEditInstructorDialog(Map<String, dynamic> instructor) {
    final nameCtrl = TextEditingController(text: instructor['full_name'] ?? '');
    final emailCtrl =
        TextEditingController(text: instructor['work_email'] ?? '');
    int selectedDeptId = instructor['department_id'] ?? 1;
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Edit Instructor'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  decoration: InputDecoration(
                    labelText: 'Work Email',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: selectedDeptId,
                  decoration: InputDecoration(
                    labelText: 'Department',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: departments
                      .map<DropdownMenuItem<int>>((d) => DropdownMenuItem<int>(
                            value: d['department_id'] as int,
                            child: Text(d['department_name'] ?? 'N/A'),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() => selectedDeptId = value ?? 1);
                  },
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
                      setState(() => isLoading = true);
                      try {
                        await ApiService.updateInstructor(
                          instructor['instructor_id'],
                          nameCtrl.text,
                          emailCtrl.text,
                          selectedDeptId,
                        );

                        if (mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Instructor updated successfully'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          _loadInstructors();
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

  void _archiveInstructor(Map<String, dynamic> instructor) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive Instructor'),
        content: Text(
          'Are you sure you want to archive ${instructor['full_name']}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await ApiService.archiveInstructor(
                    instructor['instructor_id']);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Instructor archived successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  _loadInstructors();
                  Future.delayed(const Duration(milliseconds: 300), _loadInstructors);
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
