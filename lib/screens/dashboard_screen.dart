/// Dashboard Screen - Main menu for accessing app features
/// Displays grid of quick-access cards for key functions
/// Supports settings and logout actions

import 'package:flutter/material.dart';
import 'register_student_screen.dart';
import 'manage_students_screen.dart';
import 'take_attendance_screen.dart';
import 'attendance_history_screen.dart';
import 'settings_screen.dart';
import 'login_screen.dart';

/// DashboardScreen Widget - Stateless widget showing main menu
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    /// Define menu items with title, icon, and corresponding screens
    final items = [
      {
        "title": "Register Student",
        "icon": Icons.person_add,
        "screen": const RegisterStudentScreen(),
      },
      {
        "title": "Manage Students",
        "icon": Icons.group,
        "screen": const ManageStudentsScreen(),
      },
      {
        "title": "Take Attendance",
        "icon": Icons.camera_alt,
        "screen": const TakeAttendanceScreen(),
      },
      {
        "title": "Attendance History",
        "icon": Icons.history,
        "screen": const AttendanceHistoryScreen(),
      },
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("Dashboard"),
        /// Settings and logout buttons in app bar
        actions: [
          /// Settings icon - navigates to settings screen
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
          /// Logout icon - shows confirmation dialog before logout
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text("Logout"),
                  content: const Text("Are you sure you want to logout?"),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Cancel"),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        /// Clear all navigation stack and return to login
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const LoginScreen(),
                          ),
                              (route) => false,
                        );
                      },
                      child: const Text("Logout"),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: SizedBox(
          width: 500,
          /// Grid layout for menu cards - 2 columns
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              final item = items[index];

              /// Create HoverCard for each menu item
              return HoverCard(
                title: item["title"] as String,
                icon: item["icon"] as IconData,
                screen: item["screen"] as Widget,
              );
            },
          ),
        ),
      ),
    );
  }
}

/// HoverCard Widget - Interactive card with hover animation
/// Displays icon, title, and navigates to associated screen on tap
class HoverCard extends StatefulWidget {
  /// Card title/label
  final String title;
  /// Icon to display
  final IconData icon;
  /// Screen to navigate to when tapped
  final Widget screen;

  const HoverCard({
    super.key,
    required this.title,
    required this.icon,
    required this.screen,
  });

  @override
  State<HoverCard> createState() => _HoverCardState();
}

/// State class for HoverCard
/// Handles hover animation and navigation
class _HoverCardState extends State<HoverCard> {
  /// Tracks if card is currently hovered
  bool isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      /// Update hover state on mouse enter/exit
      onEnter: (_) => setState(() => isHovered = true),
      onExit: (_) => setState(() => isHovered = false),
      child: GestureDetector(
        /// Navigate to associated screen on tap
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => widget.screen),
          );
        },
        /// Animated container that scales on hover
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          /// Scale up slightly on hover
          transform: Matrix4.identity()..scale(isHovered ? 1.05 : 1.0),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            /// Enhanced shadow on hover
            boxShadow: [
              BoxShadow(
                color: isHovered ? Colors.black26 : Colors.black12,
                blurRadius: isHovered ? 12 : 6,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              /// Icon container with circular background
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(widget.icon, size: 40, color: Colors.blue),
              ),
              const SizedBox(height: 12),
              /// Card title
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodyLarge!.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}