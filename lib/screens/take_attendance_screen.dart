import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/api_service.dart';
import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import 'attendance_result_screen.dart';

class TakeAttendanceScreen extends StatefulWidget {
  final int? instructorId;

  const TakeAttendanceScreen({
    super.key,
    this.instructorId,
  });

  @override
  State<TakeAttendanceScreen> createState() => _TakeAttendanceScreenState();
}

class _TakeAttendanceScreenState extends State<TakeAttendanceScreen> {
  CameraController? cameraController;
  List<CameraDescription> cameras = [];

  bool isCameraReady = false;
  bool isRunning = false;
  bool permissionDenied = false;
  bool isLoadingSections = false;
  bool backendConnected = false;
  String scanStatus = 'Idle';

  int? selectedSectionId;
  List<Map<String, dynamic>> sections = [];
  List<Map<String, dynamic>> courses = [];
  final Map<int, String> studentNameById = {};
  final Set<int> detectedStudentIds = <int>{};
  final Map<int, bool> attendanceStateByStudentId = {};

  @override
  void initState() {
    super.initState();
    requestCameraPermission();
    _loadSections();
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

  String get _selectedSectionLabel {
    if (selectedSectionId == null) return 'Unknown section';
    final section = sections.cast<Map<String, dynamic>?>().firstWhere(
          (s) => _asInt(s?['section_id']) == selectedSectionId,
          orElse: () => null,
        );
    if (section == null) return 'Section ${_sectionLetter(selectedSectionId!)}';
    return _sectionLabel(section);
  }

  Future<void> _loadSections() async {
    setState(() => isLoadingSections = true);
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load sections: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoadingSections = false);
      }
    }
  }

  Future<void> _loadSectionStudents(int sectionId) async {
    try {
      final students = await ApiService.getSectionStudents(sectionId);
      if (!mounted) return;
      setState(() {
        studentNameById.clear();
        attendanceStateByStudentId.clear();
        for (final student in students) {
          final id = _asInt(student['student_id']);
          if (id != 0) {
            studentNameById[id] =
                (student['full_name'] ?? student['name'] ?? 'Student #$id')
                    .toString();
            attendanceStateByStudentId[id] = false;
          }
        }
      });
    } catch (_) {
      // Keep scanning flow running even if student list can't be loaded.
    }
  }

  Future<void> _setAttendanceState(
    int studentId,
    bool isPresent, {
    bool syncToBackend = true,
  }) async {
    if (selectedSectionId == null) return;

    if (syncToBackend) {
      try {
        final dateStr = _formatDateIso(DateTime.now());
        if (isPresent) {
          // Mark as present - create/update attendance
          try {
            await ApiService.createManualAttendance(
              studentId,
              selectedSectionId!,
              widget.instructorId ?? 1,
              dateStr,
              'Present',
              overrideReason: 'Manual override',
            );
          } catch (e) {
            // If record already exists, archive and recreate
            if (e.toString().contains('already exists') || e.toString().contains('already')) {
              try {
                await ApiService.archiveAttendance(studentId, selectedSectionId!, dateStr);
                await ApiService.createManualAttendance(
                  studentId,
                  selectedSectionId!,
                  widget.instructorId ?? 1,
                  dateStr,
                  'Present',
                  overrideReason: 'Manual override',
                );
              } catch (_) {
                rethrow;
              }
            } else {
              rethrow;
            }
          }
        } else {
          // Mark as absent - simply remove/archive the record
          try {
            await ApiService.archiveAttendance(studentId, selectedSectionId!, dateStr);
          } catch (e) {
            // If record doesn't exist or can't be archived, just continue
            // User wants to remove it anyway, so don't fail
            if (!e.toString().contains('not found') && !e.toString().contains('404')) {
              rethrow;
            }
          }
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update attendance: $e'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    if (!mounted) return;
    setState(() {
      attendanceStateByStudentId[studentId] = isPresent;
      if (isPresent) {
        detectedStudentIds.add(studentId);
      } else {
        detectedStudentIds.remove(studentId);
      }
      scanStatus = '${studentNameById[studentId] ?? 'Student #$studentId'} marked ${isPresent ? 'Present' : 'Absent'}';
    });
  }

  String _formatDateIso(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
  Future<void> requestCameraPermission() async {
    final status = await Permission.camera.request();

    if (status.isGranted) {
      await initializeCamera();
    } else {
      setState(() {
        permissionDenied = true;
      });
    }
  }
  Future<void> captureImage() async {
    if (cameraController == null ||
        !cameraController!.value.isInitialized ||
        selectedSectionId == null) {
      return;
    }

    try {
      final image = await cameraController!.takePicture();
      final imageBytes = await image.readAsBytes();
      final response =
          await ApiService.recognizeFace(selectedSectionId!, imageBytes);

      final matched = response['matched'] == true;
      final studentId = _asInt(response['student_id']);

      if (matched && studentId != 0 && !detectedStudentIds.contains(studentId)) {
        if (!mounted) return;
        setState(() {
          detectedStudentIds.add(studentId);
          attendanceStateByStudentId[studentId] = true;
          scanStatus =
              'Matched: ${studentNameById[studentId] ?? 'Student #$studentId'}';
        });
      } else if (matched && studentId != 0) {
        if (!mounted) return;
        setState(() {
          attendanceStateByStudentId[studentId] = true;
          scanStatus =
              'Already marked: ${studentNameById[studentId] ?? 'Student #$studentId'}';
        });
      } else {
        if (!mounted) return;
        setState(() {
          scanStatus =
              'Face detected but not matched in this section. Check enrollment/template.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        scanStatus = 'Scan error: $e';
      });
    }
  }

  Future<void> initializeCamera() async {
    try {
      cameras = await availableCameras();

      if (cameras.isEmpty) {
        setState(() {
          permissionDenied = true;
        });
        return;
      }

      cameraController = CameraController(
        cameras.first,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await cameraController!.initialize();

      if (!mounted) return;

      setState(() {
        isCameraReady = true;
      });
    } catch (e) {
      setState(() {
        permissionDenied = true;
      });
    }
  }

  void startAttendance() async {
    if (selectedSectionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a section first.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Test backend connectivity first
    setState(() {
      scanStatus = 'Testing backend connection...';
    });

    final isConnected = await ApiService.testBackendConnection();
    if (!isConnected) {
      if (!mounted) return;
      setState(() {
        scanStatus = 'Backend unreachable. Check network/CORS.';
        backendConnected = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cannot reach backend. Check your internet connection and that the backend is running.',
          ),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
      return;
    }

    setState(() {
      backendConnected = true;
    });

    await _loadSectionStudents(selectedSectionId!);
    if (studentNameById.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No students are enrolled in this section. Recognition cannot match anyone yet.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (mounted) {
      setState(() {
        for (final studentId in studentNameById.keys) {
          attendanceStateByStudentId[studentId] = false;
        }
      });
    }

    setState(() {
      isRunning = true;
      detectedStudentIds.clear();
      scanStatus = 'Scanning started...';
    });

    while (isRunning) {
      await captureImage();

      await Future.delayed(const Duration(seconds: 2));
    }
  }

  void stopAttendance() async {
    setState(() {
      isRunning = false;
      scanStatus = 'Stopped';
    });

    final now = DateTime.now();
    final dateStr = _formatDateIso(now);

    final presentStudents = attendanceStateByStudentId.entries
        .where((entry) => entry.value)
        .map(
          (entry) => {
            'name': studentNameById[entry.key] ?? 'Student #${entry.key}',
            'id': entry.key.toString(),
            'date': dateStr,
          },
        )
        .toList();

    final absentStudents = attendanceStateByStudentId.entries
        .where((entry) => !entry.value)
        .map(
          (entry) => {
            'name': studentNameById[entry.key] ?? 'Student #${entry.key}',
            'id': entry.key.toString(),
            'date': dateStr,
          },
        )
        .toList();

    // Sync absent students to backend
    if (absentStudents.isNotEmpty && selectedSectionId != null) {
      try {
        for (final absentStudent in absentStudents) {
          final studentId = int.tryParse(absentStudent['id'] as String) ?? 0;
          if (studentId != 0) {
            try {
              await ApiService.createManualAttendance(
                studentId,
                selectedSectionId!,
                widget.instructorId ?? 1,
                dateStr,
                'Absent',
                overrideReason: null,
              );
            } catch (e) {
              // If already exists, skip it
              if (!e.toString().contains('already exists') && !e.toString().contains('already')) {
                // Log but don't fail - continue syncing other students
              }
            }
          }
        }
      } catch (e) {
        // Silently fail - don't interrupt the results screen
      }
    }

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AttendanceResultsScreen(
          selectedSection: _selectedSectionLabel,
          presentStudents: presentStudents,
          absentStudents: absentStudents,
        ),
      ),
    );
  }

  Widget _buildStatusSection() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Backend connection status
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: backendConnected ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                backendConnected
                    ? "Backend: Connected"
                    : "Backend: Disconnected",
                style: TextStyle(
                  fontSize: 12,
                  color: backendConnected ? Colors.green : Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Scan status
          Text(
            scanStatus,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildControlPanel() {
    final isMobile = Responsive.isMobile(context);
    final isTablet = Responsive.isTablet(context);
    
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Status indicator (Scanning/Stopped)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          constraints: BoxConstraints(minWidth: isMobile ? 140 : 180),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isRunning)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              if (isRunning) const SizedBox(width: 6),
              Flexible(
                child: Text(
                  isRunning ? "Scanning..." : "Stopped",
                  style: TextStyle(
                    fontSize: isMobile ? 14 : 16,
                    fontWeight: FontWeight.bold,
                    color: isRunning
                        ? AppColors.successGreen
                        : AppColors.dangerRed,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        // Start button
        ElevatedButton.icon(
          onPressed:
          isCameraReady &&
              !isRunning &&
              selectedSectionId != null
            ? startAttendance
            : null,
          icon: const Icon(Icons.play_arrow),
          label: const Text("Start"),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.successGreen,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 16,
              vertical: isMobile ? 10 : 12,
            ),
          ),
        ),
        // Stop button
        ElevatedButton.icon(
          onPressed: isRunning ? stopAttendance : null,
          icon: const Icon(Icons.stop),
          label: const Text("Stop"),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.dangerRed,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 16,
              vertical: isMobile ? 10 : 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStudentsList() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header with detected count
        Text(
          "Detected Students: ${detectedStudentIds.length}",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        const SizedBox(height: 12),
        // Student list
        Expanded(
          child: attendanceStateByStudentId.isEmpty
              ? Center(
            child: Text(
              "No students loaded yet",
              style: TextStyle(
                fontSize: 16,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          )
              : ListView.builder(
            itemCount: attendanceStateByStudentId.length,
            itemBuilder: (context, index) {
              final studentId = attendanceStateByStudentId.keys.elementAt(index);
              final studentName =
                  studentNameById[studentId] ?? 'Student #$studentId';
              final isPresent = attendanceStateByStudentId[studentId] == true;

              return Card(
                color: Theme.of(context).cardColor,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: Responsive.isMobile(context) ? 12 : 16,
                    vertical: 4,
                  ),
                  leading: Icon(
                    isPresent ? Icons.check_circle : Icons.cancel,
                    color: isPresent ? AppColors.successGreen : AppColors.dangerRed,
                  ),
                  title: Text(
                    studentName,
                    style: TextStyle(
                      fontSize: Responsive.isMobile(context) ? 13 : 14,
                    ),
                  ),
                  subtitle: Text(
                    isPresent ? 'Present' : 'Absent',
                    style: TextStyle(
                      fontSize: Responsive.isMobile(context) ? 11 : 12,
                    ),
                  ),
                  trailing: Switch(
                    value: isPresent,
                    onChanged: (value) async {
                      await _setAttendanceState(studentId, value);
                    },
                  ),
                  minTileHeight: Responsive.isMobile(context) ? 56 : 64,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    cameraController?.dispose();
    super.dispose();
  }

  double _getCameraHeight(BuildContext context) {
    if (Responsive.isMobile(context)) {
      return 220;
    } else if (Responsive.isTablet(context)) {
      return 320;
    } else {
      return 400;
    }
  }

  double _getStudentsListHeight(BuildContext context, double viewportHeight) {
    final isMobile = Responsive.isMobile(context);
    final cameraHeight = _getCameraHeight(context);
    final padding = isMobile ? 16.0 : 24.0;
    final reservedHeight =
        cameraHeight + (padding * 6) + (isMobile ? 220 : 240);
    final availableHeight = viewportHeight - reservedHeight;

    if (availableHeight.isNaN || availableHeight.isInfinite) {
      return isMobile ? 320 : 420;
    }

    return availableHeight.clamp(isMobile ? 240.0 : 320.0, isMobile ? 420.0 : 560.0);
  }

  Widget buildCameraArea({double? height}) {
    final cameraHeight = height ?? _getCameraHeight(context);

    if (permissionDenied) {
      return Container(
        height: cameraHeight,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: Text(
            "Camera permission denied",
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    if (!isCameraReady || cameraController == null) {
      return Container(
        height: cameraHeight,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: cameraHeight,
        width: double.infinity,
        child: CameraPreview(cameraController!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final isTablet = Responsive.isTablet(context);
    final responsivePadding = isMobile ? 16.0 : (isTablet ? 20.0 : 24.0);
    final cameraHeight = _getCameraHeight(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("Take Attendance"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: isLoadingSections ? null : _loadSections,
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final studentsListHeight = _getStudentsListHeight(
              context,
              constraints.maxHeight,
            );

            return SingleChildScrollView(
              padding: EdgeInsets.all(responsivePadding),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: Responsive.maxWidth(context),
                  ),
                  child: Column(
                    children: [
                      DropdownButtonFormField<int>(
                        value: selectedSectionId,
                        isExpanded: true,
                        dropdownColor: Theme.of(context).cardColor,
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
                          setState(() {
                            selectedSectionId = value;
                          });
                        },
                        decoration: InputDecoration(
                          labelText: isLoadingSections
                              ? "Loading sections..."
                              : "Select Section",
                          filled: true,
                          fillColor: Theme.of(context).cardColor,
                          border: const OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 12 : 16,
                            vertical: isMobile ? 12 : 14,
                          ),
                        ),
                      ),
                      SizedBox(height: responsivePadding),
                      buildCameraArea(height: cameraHeight),
                      SizedBox(height: responsivePadding),
                      _buildStatusSection(),
                      SizedBox(height: isMobile ? 12 : 16),
                      _buildControlPanel(),
                      SizedBox(height: responsivePadding),
                      SizedBox(
                        height: studentsListHeight,
                        child: _buildStudentsList(),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}