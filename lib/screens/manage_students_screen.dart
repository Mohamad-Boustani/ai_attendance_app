import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';

class ManageStudentsScreen extends StatefulWidget {
  const ManageStudentsScreen({super.key});

  @override
  State<ManageStudentsScreen> createState() => _ManageStudentsScreenState();
}

class _ManageStudentsScreenState extends State<ManageStudentsScreen> {
  final searchController = TextEditingController();

  List<Map<String, String>> students = [
    {
      "name": "Ali Ahmad",
      "id": "101",
      "email": "ali@university.com",
      "major": "Computer Science",
    },
    {
      "name": "Sara Khaled",
      "id": "102",
      "email": "sara@university.com",
      "major": "Information Technology",
    },
    {
      "name": "John Doe",
      "id": "103",
      "email": "john@university.com",
      "major": "Computer Science",
    },
  ];

  List<Map<String, String>> filteredStudents = [];

  @override
  void initState() {
    super.initState();
    filteredStudents = students;
  }

  void searchStudent(String query) {
    setState(() {
      filteredStudents = students.where((student) {
        final name = student["name"]!.toLowerCase();
        final id = student["id"]!.toLowerCase();
        final search = query.toLowerCase();

        return name.contains(search) || id.contains(search);
      }).toList();
    });
  }

  void deleteStudent(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Student"),
        content: const Text("Are you sure you want to delete this student?"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                final studentToRemove = filteredStudents[index];
                students.remove(studentToRemove);
                filteredStudents.removeAt(index);
              });

              Navigator.pop(context);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Student deleted successfully"),
                ),
              );
            },
            child: const Text(
              "Delete",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void editStudent() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Edit student will be added later")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ✅ FIXED DARK MODE BACKGROUND
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      appBar: AppBar(
        title: const Text("Manage Students"),
      ),

      body: Center(
        child: Container(
          width: Responsive.maxWidth(context),
          padding: const EdgeInsets.all(20),

          child: Column(
            children: [

              // 🔍 Search
              TextField(
                controller: searchController,
                onChanged: searchStudent,
                decoration: InputDecoration(
                  hintText: "Search by name or ID...",
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 📋 List
              Expanded(
                child: filteredStudents.isEmpty
                    ? Center(
                  child: Text(
                    "No students found",
                    style: TextStyle(
                      fontSize: 18,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black,
                    ),
                  ),
                )
                    : ListView.builder(
                  itemCount: filteredStudents.length,
                  itemBuilder: (context, index) {
                    final student = filteredStudents[index];

                    return Card(
                      color: Theme.of(context).cardColor, // ✅ keep cards white
                      elevation: 3,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),

                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),

                        // 👤 Avatar FIXED
                        leading: CircleAvatar(
                          backgroundColor: Colors.blue, // 🔥 fixed
                          child: Text(
                            student["name"]![0],
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),

                        title: Text(
                          student["name"]!,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? Colors.white
                                : Colors.black,
                          ),
                        ),

                        subtitle: Text(
                          "ID: ${student["id"]}\n"
                              "Email: ${student["email"]}\n"
                              "Major: ${student["major"]}",
                          style: TextStyle(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? Colors.white70
                                : Colors.black87,
                          ),
                        ),

                        isThreeLine: true,

                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.edit,
                                color: Colors.orange,
                              ),
                              onPressed: editStudent,
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete,
                                color: AppColors.dangerRed,
                              ),
                              onPressed: () {
                                deleteStudent(index);
                              },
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