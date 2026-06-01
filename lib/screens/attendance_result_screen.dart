import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../widgets/custom_button.dart';
import '../utils/responsive.dart';

class AttendanceResultsScreen extends StatelessWidget {
  final String selectedSection;
  final List<Map<String, String>> presentStudents;
  final List<Map<String, String>> absentStudents;

  const AttendanceResultsScreen({
    super.key,
    required this.selectedSection,
    required this.presentStudents,
    required this.absentStudents,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text("Attendance Results")),
      body: Center(
        child: Container(
          width: Responsive.maxWidth(context),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                "$selectedSection  - Attendance Results",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodyLarge!.color,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                "Date: ${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}",
                style: TextStyle(color: Colors.grey[700]),
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: summaryCard(
                      title: "Present",
                      count: presentStudents.length,
                      icon: Icons.check_circle,
                      color: AppColors.successGreen,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: summaryCard(
                      title: "Absent",
                      count: absentStudents.length,
                      icon: Icons.cancel,
                      color: AppColors.dangerRed,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    bool isWide = constraints.maxWidth > 650;

                    if (isWide) {
                      return Row(
                        children: [
                          Expanded(
                            child: studentSection(
                              title: "Present Students",
                              students: presentStudents,
                              icon: Icons.check_circle,
                              color: AppColors.successGreen,
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: studentSection(
                              title: "Absent Students",
                              students: absentStudents,
                              icon: Icons.cancel,
                              color: AppColors.dangerRed,
                            ),
                          ),
                        ],
                      );
                    }

                    return ListView(
                      children: [
                        SizedBox(
                          height: 300,
                          child: studentSection(
                            title: "Present Students",
                            students: presentStudents,
                            icon: Icons.check_circle,
                            color: AppColors.successGreen,
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          height: 300,
                          child: studentSection(
                            title: "Absent Students",
                            students: absentStudents,
                            icon: Icons.cancel,
                            color: AppColors.dangerRed,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              const SizedBox(height: 15),

              CustomButton(
                text: "Done",
                icon: Icons.check,
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget summaryCard({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(icon, color: color, size: 38),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "$count",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(title),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget studentSection({
    required String title,
    required List<Map<String, String>> students,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                itemCount: students.length,
                itemBuilder: (context, index) {
                  final student = students[index];
                  final isMobile = Responsive.isMobile(context);

                  return Container(
                    margin: EdgeInsets.symmetric(
                      vertical: isMobile ? 4 : 6,
                    ),
                    child: ListTile(
                      leading: Icon(icon, color: color, size: isMobile ? 22 : 28),
                      title: Text(
                        student["name"]!,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: isMobile ? 13 : 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "ID: ${student["id"]}",
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: isMobile ? 11 : 12,
                            ),
                          ),
                          Text(
                            "Date: ${student["date"] ?? 'N/A'}",
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: isMobile ? 11 : 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 8 : 12,
                        vertical: isMobile ? 2 : 4,
                      ),
                      minVerticalPadding: isMobile ? 0 : 4,
                      dense: isMobile ? true : false,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}