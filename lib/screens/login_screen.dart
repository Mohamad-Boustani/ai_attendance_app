/// Login Screen - Entry point for the AI Attendance App
/// Allows both admin and instructor users to authenticate
/// Supports keyboard shortcuts (Enter key) for quick login
/// Features theme toggle (dark/light mode)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import '../utils/theme_provider.dart';
import '../widgets/custom_text_field.dart';
import '../services/api_service.dart';
import 'main_navigation_screen.dart';

/// LoginScreen Widget - Stateful widget for handling user login
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

/// State class for LoginScreen
/// Manages email input, user role selection, and login logic
class _LoginScreenState extends State<LoginScreen> {
  /// Controller for email input field
  final emailController = TextEditingController();
  /// Form key for validating email input
  final formKey = GlobalKey<FormState>();

  /// Loading state while making API request
  bool isLoading = false;
  /// Selected user role: 'admin' or 'instructor'
  String userRole = 'admin'; // 'admin' or 'instructor'

  /// Handles the login process
  /// Validates email, calls appropriate API endpoint based on role
  /// Navigates to MainNavigationScreen on successful login
  void login() async {
    if (formKey.currentState!.validate()) {
      setState(() => isLoading = true);
      try {
        final result = userRole == 'admin'
            ? await ApiService.loginAdmin(emailController.text)
            : await ApiService.loginInstructor(emailController.text);

        if (result['authenticated'] == true) {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => MainNavigationScreen(
                  adminEmail: emailController.text,
                  userRole: result['role'],
                  instructor: result['instructor'],
                ),
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Login failed: $e'),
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
  }

  @override
  Widget build(BuildContext context) {
    /// Get dark mode status and theme provider
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      body: Shortcuts(
        /// Define keyboard shortcuts - Enter key triggers login
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
        },
        child: Actions(
          /// Map keyboard intent to login action
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (intent) {
                if (!isLoading) {
                  login();
                }
                return null;
              },
            ),
          },
          child: Container(
            width: double.infinity,
            height: double.infinity,
            /// Background gradient - different colors for dark/light modes
            decoration: BoxDecoration(
              gradient: isDark
                  ? const LinearGradient(
                      colors: [Color(0xFF0D1117), Color(0xFF1E293B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : const LinearGradient(
                      colors: [AppColors.primaryBlue, AppColors.lightBlue],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
            ),
            child: Stack(
              children: [
                /// Theme toggle button in top-right corner
                Positioned(
                  top: 42,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          themeProvider.isDarkMode
                              ? Icons.dark_mode
                              : Icons.light_mode,
                          size: 18,
                        ),
                        /// Switch for theme toggle
                        Switch(
                          value: themeProvider.isDarkMode,
                          onChanged: themeProvider.toggleTheme,
                        ),
                      ],
                    ),
                  ),
                ),
                /// Main login form centered on screen
                Center(
                  child: SingleChildScrollView(
                    child: Container(
                      width: Responsive.isMobile(context)
                          ? MediaQuery.of(context).size.width * 0.9
                          : 380,
                      padding: const EdgeInsets.all(26),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Form(
                        key: formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.face_retouching_natural,
                              size: 72,
                              color: AppColors.primaryBlue,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              "AI Attendance App",
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).textTheme.bodyLarge!.color,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "Sign in to continue",
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                            const SizedBox(height: 30),
                            CustomTextField(
                              hint: "Email",
                              icon: Icons.email,
                              controller: emailController,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) {
                                if (!isLoading) {
                                  login();
                                }
                              },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "Email is required";
                                }
                                if (!value.contains("@")) {
                                  return "Enter a valid email";
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: RadioListTile<String>(
                                    title: const Text('Admin'),
                                    value: 'admin',
                                    groupValue: userRole,
                                    onChanged: (value) {
                                      setState(() => userRole = value ?? 'admin');
                                    },
                                  ),
                                ),
                                Expanded(
                                  child: RadioListTile<String>(
                                    title: const Text('Instructor'),
                                    value: 'instructor',
                                    groupValue: userRole,
                                    onChanged: (value) {
                                      setState(() => userRole = value ?? 'admin');
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isDark
                                      ? const Color(0xFF26C6DA)
                                      : AppColors.primaryBlue,
                                  foregroundColor:
                                      isDark ? Colors.black : Colors.white,
                                ),
                                onPressed: isLoading ? null : login,
                                icon: isLoading
                                    ? SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            isDark ? Colors.black : Colors.white,
                                          ),
                                        ),
                                      )
                                    : const Icon(Icons.login),
                                label: Text(isLoading ? 'Logging in...' : 'Login'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}