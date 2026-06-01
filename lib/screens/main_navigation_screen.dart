/// Main Navigation Screen - Central hub for role-based navigation
/// Routes different UI layouts based on user role (Admin vs Instructor)
/// Manages bottom navigation bar and screen switching

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'student_management_screen.dart';
import 'admin_management_screen.dart';
import 'system_setup_screen.dart';
import 'take_attendance_screen.dart';
import 'attendance_history_screen.dart';
import 'settings_screen.dart';
import 'login_screen.dart';

/// MainNavigationScreen Widget - Stateful widget for role-based routing
class MainNavigationScreen extends StatefulWidget {
  /// Email of logged-in admin/user
  final String adminEmail;
  /// User role: 'admin' or 'instructor'
  final String userRole; // 'admin' or 'instructor'
  /// Instructor data map (null if admin user)
  final Map<String, dynamic>? instructor;
  
  const MainNavigationScreen({
    super.key,
    required this.adminEmail,
    required this.userRole,
    this.instructor,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

/// State class for MainNavigationScreen
/// Manages navigation items and current selected index
class _MainNavigationScreenState extends State<MainNavigationScreen> {
  /// Currently selected navigation tab index
  int _selectedIndex = 0;

  /// List of navigation items (populated based on user role)
  late final List<NavigationItem> navigationItems;

  /// Safely converts any dynamic value to integer
  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  void initState() {
    super.initState();
    /// Extract instructor ID from instructor data
    final instructorId = _asInt(widget.instructor?['instructor_id']);
    
    /// Create different navigation items based on user role
    if (widget.userRole == 'instructor') {
      /// Instructor has limited navigation - only view their own sections
      navigationItems = [
        NavigationItem(
          label: 'Dashboard',
          icon: Icons.dashboard,
          screen: EnhancedDashboardScreen(
            adminEmail: widget.adminEmail,
            userRole: widget.userRole,
            instructorId: instructorId,
          ),
        ),
        NavigationItem(
          label: 'Take Attendance',
          icon: Icons.camera_alt,
          screen: TakeAttendanceScreen(instructorId: instructorId),
        ),
        NavigationItem(
          label: 'Attendance History',
          icon: Icons.history,
          screen: AttendanceHistoryScreen(instructorId: instructorId),
        ),
      ];
    } else {
      /// Admin has full access to all management screens
      navigationItems = [
        NavigationItem(
          label: 'Dashboard',
          icon: Icons.dashboard,
          screen: EnhancedDashboardScreen(
            adminEmail: widget.adminEmail,
            userRole: widget.userRole,
          ),
        ),
        NavigationItem(
          label: 'Students',
          icon: Icons.group,
          screen: const StudentManagementScreen(),
        ),
        NavigationItem(
          label: 'System Setup',
          icon: Icons.settings,
          screen: const SystemSetupScreen(),
        ),
        NavigationItem(
          label: 'Admin',
          icon: Icons.admin_panel_settings,
          screen: const AdminManagementScreen(),
        ),
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (_selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
          return false;
        }
        return true;
      },
      child: Scaffold(
        body: navigationItems[_selectedIndex].screen,
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedIndex,
          type: BottomNavigationBarType.fixed,
          items: navigationItems
              .map((item) => BottomNavigationBarItem(
                    icon: Icon(item.icon),
                    label: item.label,
                  ))
              .toList(),
          onTap: (index) {
            setState(() => _selectedIndex = index);
          },
          backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
          selectedItemColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Colors.black,
          unselectedItemColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.white70
              : Colors.black54,
        ),
      ),
    );
  }
}

class NavigationItem {
  final String label;
  final IconData icon;
  final Widget screen;

  NavigationItem({
    required this.label,
    required this.icon,
    required this.screen,
  });
}

/// Enhanced Dashboard that fetches real data from backend
class EnhancedDashboardScreen extends StatefulWidget {
  final String adminEmail;
  final String userRole;
  final int? instructorId;
  const EnhancedDashboardScreen({
    super.key,
    required this.adminEmail,
    required this.userRole,
    this.instructorId,
  });

  @override
  State<EnhancedDashboardScreen> createState() =>
      _EnhancedDashboardScreenState();
}

class _EnhancedDashboardScreenState extends State<EnhancedDashboardScreen> {
  late Future<Map<String, dynamic>> dashboardData;

  Future<Map<String, dynamic>> _loadDashboardData() {
    if (widget.userRole == 'instructor' && widget.instructorId != null) {
      return ApiService.getInstructorDashboard(widget.instructorId!);
    }
    return ApiService.getDashboard();
  }

  @override
  void initState() {
    super.initState();
    dashboardData = _loadDashboardData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Dashboard'),
        leading: IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh',
          onPressed: () {
            setState(() {
              dashboardData = _loadDashboardData();
            });
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Center(
              child: Text(
                widget.adminEmail,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SettingsScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _showLogoutDialog(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            dashboardData = _loadDashboardData();
          });
        },
        child: FutureBuilder<Map<String, dynamic>>(
          future: dashboardData,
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
                    Text(
                      'Error: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          dashboardData = _loadDashboardData();
                        });
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            final data = snapshot.data ?? {};

            return SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.userRole == 'instructor') ...[
                      Text(
                        'My Teaching Overview',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 20),
                      GridView.builder(
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 280,
                          crossAxisSpacing: 20,
                          mainAxisSpacing: 20,
                          childAspectRatio: 1.1,
                        ),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 6,
                        itemBuilder: (context, index) {
                          final items = [
                            _StatCard(
                              title: 'My Students',
                              count: data['total_students'] ?? 0,
                              icon: Icons.group,
                              color: Colors.blue,
                            ),
                            _StatCard(
                              title: 'My Courses',
                              count: data['total_courses'] ?? 0,
                              icon: Icons.book,
                              color: Colors.deepPurple,
                            ),
                            _StatCard(
                              title: 'My Sections',
                              count: data['total_sections'] ?? 0,
                              icon: Icons.class_,
                              color: Colors.green,
                            ),
                            _StatCard(
                              title: 'Total Records',
                              count: data['total_attendance_records'] ?? 0,
                              icon: Icons.check_circle,
                              color: Colors.teal,
                            ),
                            _StatCard(
                              title: 'Present Today',
                              count: data['present_today'] ?? 0,
                              icon: Icons.done,
                              color: Colors.orange,
                            ),
                            _StatCard(
                              title: 'Today\'s Records',
                              count: data['attendance_today'] ?? 0,
                              icon: Icons.today,
                              color: Colors.indigo,
                            ),
                          ];
                          return items[index];
                        },
                      ),
                    ] else ...[
                      Text(
                        'System Overview',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 20),
                      GridView.builder(
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 280,
                          crossAxisSpacing: 20,
                          mainAxisSpacing: 20,
                          childAspectRatio: 1.1,
                        ),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 6,
                        itemBuilder: (context, index) {
                          final items = [
                            _StatCard(
                              title: 'Total Students',
                              count: data['total_students'] ?? 0,
                              icon: Icons.group,
                              color: Colors.blue,
                            ),
                            _StatCard(
                              title: 'Total Sections',
                              count: data['total_sections'] ?? 0,
                              icon: Icons.class_,
                              color: Colors.green,
                            ),
                            _StatCard(
                              title: 'Total Instructors',
                              count: data['total_instructors'] ?? 0,
                              icon: Icons.person,
                              color: Colors.orange,
                            ),
                            _StatCard(
                              title: 'Total Courses',
                              count: data['total_courses'] ?? 0,
                              icon: Icons.book,
                              color: Colors.purple,
                            ),
                            _StatCard(
                              title: 'Total Departments',
                              count: data['total_departments'] ?? 0,
                              icon: Icons.apartment,
                              color: Colors.red,
                            ),
                            _StatCard(
                              title: 'Total Majors',
                              count: data['total_majors'] ?? 0,
                              icon: Icons.school,
                              color: Colors.teal,
                            ),
                          ];
                          return items[index];
                        },
                      ),
                      const SizedBox(height: 32),
                      Text(
                        'Attendance Statistics',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 20),
                      GridView.builder(
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 280,
                          crossAxisSpacing: 20,
                          mainAxisSpacing: 20,
                          childAspectRatio: 1.1,
                        ),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 6,
                        itemBuilder: (context, index) {
                          final items = [
                            _StatCard(
                              title: 'Total Records',
                              count: data['total_attendance_records'] ?? 0,
                              icon: Icons.check_circle,
                              color: Colors.blue,
                            ),
                            _StatCard(
                              title: 'Present Today',
                              count: data['present_today'] ?? 0,
                              icon: Icons.done,
                              color: Colors.green,
                            ),
                            _StatCard(
                              title: 'Today\'s Records',
                              count: data['attendance_today'] ?? 0,
                              icon: Icons.today,
                              color: Colors.indigo,
                            ),
                            _StatCard(
                              title: 'Face Templates',
                              count: data['total_face_templates'] ?? 0,
                              icon: Icons.face,
                              color: Colors.pink,
                            ),
                            _StatCard(
                              title: 'Enrollments',
                              count: data['total_enrollments'] ?? 0,
                              icon: Icons.person_add,
                              color: Colors.amber,
                            ),
                            _StatCard(
                              title: 'Admins',
                              count: data['total_admins'] ?? 0,
                              icon: Icons.admin_panel_settings,
                              color: Colors.cyan,
                            ),
                          ];
                          return items[index];
                        },
                      ),
                    ],
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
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
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text("Logout"),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ),
        ],
      ),
    );
  }
}

