/// System Setup Screen - Admin configuration hub for academic structure
/// Provides access to department, major, course, section, instructor, and enrollment management
/// Displays as grid menu for quick navigation

import 'package:flutter/material.dart';
import 'department_management_screen.dart';
import 'major_management_screen.dart';
import 'instructor_management_screen.dart';
import 'course_management_screen.dart';
import 'section_management_screen.dart';
import 'enrollment_management_screen.dart';

/// SystemSetupScreen Widget - Stateless widget displaying system setup menu
class SystemSetupScreen extends StatelessWidget {
  const SystemSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    /// Define 6 setup categories with icons and navigation screens
    final setupItems = [
      {
        'title': 'Departments',
        'icon': Icons.apartment,
        'screen': const DepartmentManagementScreen(),
      },
      {
        'title': 'Majors',
        'icon': Icons.school,
        'screen': const MajorManagementScreen(),
      },
      {
        'title': 'Instructors',
        'icon': Icons.person,
        'screen': const InstructorManagementScreen(),
      },
      {
        'title': 'Courses',
        'icon': Icons.book,
        'screen': const CourseManagementScreen(),
      },
      {
        'title': 'Sections',
        'icon': Icons.class_,
        'screen': const SectionManagementScreen(),
      },
      {
        'title': 'Enrollments',
        'icon': Icons.person_add,
        'screen': const EnrollmentManagementScreen(),
      },
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('System Setup'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        /// Responsive grid layout for setup items
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 300,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
            childAspectRatio: 1.1,
          ),
          itemCount: setupItems.length,
          itemBuilder: (context, index) {
            final item = setupItems[index];
            return Card(
              elevation: 2,
              /// Tap to navigate to corresponding management screen
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => item['screen'] as Widget,
                    ),
                  );
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    /// Setup category icon
                    Icon(
                      item['icon'] as IconData,
                      size: 48,
                      color: Colors.blue,
                    ),
                    const SizedBox(height: 16),
                    /// Setup category title
                    Text(
                      item['title'] as String,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
