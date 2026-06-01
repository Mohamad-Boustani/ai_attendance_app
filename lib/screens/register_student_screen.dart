import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../utils/app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/custom_button.dart';
import '../services/api_service.dart';

class RegisterStudentScreen extends StatefulWidget {
  final Map<String, dynamic>? studentData;
  final bool isEditMode;

  const RegisterStudentScreen({
    super.key,
    this.studentData,
    this.isEditMode = false,
  });

  @override
  State<RegisterStudentScreen> createState() => _RegisterStudentScreenState();
}

class _RegisterStudentScreenState extends State<RegisterStudentScreen> {
  final formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();

  List<File> selectedImages = [];
  final ImagePicker picker = ImagePicker();
  static const int maxFaceImages = 6;

  int? selectedCourseId;
  int? selectedSectionId;
  int? selectedMajorId;
  List<Map<String, dynamic>> majors = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final loadedMajors = await ApiService.getMajors();
      
      setState(() {
        majors = loadedMajors;
        isLoading = false;
        
        // Set default major if list is not empty
        if (majors.isNotEmpty) {
          selectedMajorId = majors[0]['major_id'] ?? majors[0]['id'];
        }
        
        // Pre-fill form with student data if editing
        if (widget.isEditMode && widget.studentData != null) {
          final student = widget.studentData!;
          nameController.text = student['full_name'] ?? '';
          emailController.text = student['university_email'] ?? '';
          phoneController.text = student['phone_number'] ?? '';
          selectedMajorId = student['major_id'];
        }
      });
    } catch (e) {
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error loading data: $e")),
        );
      }
    }
  }

  Future<void> pickImage() async {
    final List<XFile> images = await picker.pickMultipleMedia(
      limit: maxFaceImages - selectedImages.length,
    );

    if (images.isNotEmpty) {
      setState(() {
        selectedImages.addAll(images.map((img) => File(img.path)));
        // Limit to maxFaceImages
        if (selectedImages.length > maxFaceImages) {
          selectedImages = selectedImages.sublist(0, maxFaceImages);
        }
      });
    }
  }

  void removeImage(int index) {
    setState(() {
      selectedImages.removeAt(index);
    });
  }

  void saveStudent() async {
    if (formKey.currentState!.validate()) {
      // Face images are required for new students, optional for editing
      if (!widget.isEditMode && selectedImages.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please upload at least one face image")),
        );
        return;
      }

      if (selectedMajorId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please select a major")),
        );
        return;
      }

      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            content: Row(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(width: 20),
                Expanded(
                  child: Text(
                    widget.isEditMode
                        ? "Updating student and face..."
                        : "Saving student and uploading ${selectedImages.length} face image(s)...",
                    softWrap: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      try {
        if (widget.isEditMode) {
          // Update existing student
          final studentId = widget.studentData!['student_id'] ?? widget.studentData!['id'];
          await ApiService.updateStudent(
            studentId,
            nameController.text,
            emailController.text,
            phoneController.text,
            selectedMajorId!,
          );

          // Upload new faces if provided
          if (selectedImages.isNotEmpty) {
            try {
              List<List<int>> imageBytesArray = [];
              for (var image in selectedImages) {
                imageBytesArray.add(await image.readAsBytes());
              }
              await ApiService.registerMultipleFaces(studentId, imageBytesArray);
            } catch (faceError) {
              print("Face upload warning: $faceError");
            }
          }

          if (!mounted) return;
          Navigator.pop(context); // Close loading dialog

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Student updated successfully!"),
              backgroundColor: AppColors.successGreen,
              duration: Duration(seconds: 2),
            ),
          );

          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) Navigator.pop(context);
          });
        } else {
          // Create new student
          final response = await ApiService.createStudent(
            nameController.text,
            emailController.text,
            phoneController.text,
            selectedMajorId!,
          );

          if (!mounted) return;
          
          if (response['student_id'] != null || response['id'] != null) {
            // Get the student ID from response
            final studentId = response['student_id'] ?? response['id'];
            
            // Upload face images to database
            try {
              List<List<int>> imageBytesArray = [];
              for (var image in selectedImages) {
                imageBytesArray.add(await image.readAsBytes());
              }
              await ApiService.registerMultipleFaces(studentId, imageBytesArray);
              
              if (!mounted) return;
              Navigator.pop(context); // Close loading dialog
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Student created and ${selectedImages.length} face image(s) uploaded successfully!"),
                  backgroundColor: AppColors.successGreen,
                  duration: const Duration(seconds: 3),
                ),
              );
            } catch (faceError) {
              if (!mounted) return;
              Navigator.pop(context); // Close loading dialog
              
              // Student created, but face upload failed
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Student created, but face upload failed: $faceError"),
                  backgroundColor: Colors.orange,
                  duration: const Duration(seconds: 3),
                ),
              );
            }
            
            // Clear form
            formKey.currentState!.reset();
            nameController.clear();
            emailController.clear();
            phoneController.clear();
            setState(() => selectedImages.clear());
            
            // Go back to previous screen
            Future.delayed(const Duration(milliseconds: 1500), () {
              if (mounted) Navigator.pop(context);
            });
          } else {
            if (!mounted) return;
            Navigator.pop(context); // Close loading dialog
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("Error: ${response['message'] ?? 'Failed to save student'}"),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context); // Close loading dialog
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Error: $e"),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text("Register Student")),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: Responsive.isMobile(context)
                ? MediaQuery.of(context).size.width * 0.9
                : 450,
            padding: const EdgeInsets.all(24),
            margin: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_add_alt_1,
                    size: 65,
                    color: AppColors.primaryBlue,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "Student Information",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.bodyLarge!.color,
                    ),
                  ),
                  const SizedBox(height: 24),
                  CustomTextField(
                    hint: "Full Name",
                    icon: Icons.person,
                    controller: nameController,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Student name is required";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  CustomTextField(
                    hint: "University Email",
                    icon: Icons.email,
                    controller: emailController,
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
                  const SizedBox(height: 15),
                  CustomTextField(
                    hint: "Phone Number",
                    icon: Icons.phone,
                    controller: phoneController,
                  ),
                  const SizedBox(height: 15),

                  if (isLoading)
                    const Center(
                      child: CircularProgressIndicator(),
                    )
                  else ...[
                    DropdownButtonFormField<int>(
                      value: selectedMajorId,
                      isExpanded: true,
                      items: majors
                          .map<DropdownMenuItem<int>>((major) => DropdownMenuItem(
                            value: major['major_id'] ?? major['id'],
                            child: Text(major['major_name'] ?? major['name'] ?? 'Unknown Major'),
                          ))
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedMajorId = value;
                        });
                      },
                      decoration: InputDecoration(
                        labelText: "Select Major",
                        filled: true,
                        fillColor: Theme.of(context).cardColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  // Face images grid
                  if (selectedImages.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Selected Images (${selectedImages.length}/$maxFaceImages)",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Theme.of(context).textTheme.bodyMedium?.color,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 1,
                          ),
                          itemCount: selectedImages.length,
                          itemBuilder: (context, index) {
                            return Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: kIsWeb
                                      ? FutureBuilder<Uint8List>(
                                          future: selectedImages[index].readAsBytes(),
                                          builder: (context, snapshot) {
                                            if (snapshot.hasData) {
                                              return Image.memory(
                                                snapshot.data!,
                                                fit: BoxFit.cover,
                                              );
                                            } else if (snapshot.hasError) {
                                              return const Center(
                                                child: Icon(Icons.error),
                                              );
                                            }
                                            return const Center(
                                              child: SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              ),
                                            );
                                          },
                                        )
                                      : Image.file(
                                          selectedImages[index],
                                          fit: BoxFit.cover,
                                        ),
                                ),
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () => removeImage(index),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      padding: const EdgeInsets.all(4),
                                      child: const Icon(
                                        Icons.close,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                    )
                  else
                    Container(
                      height: 120,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade400),
                      ),
                      child: const Center(
                        child: Text("No face images selected"),
                      ),
                    ),
                  const SizedBox(height: 15),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: selectedImages.length < maxFaceImages ? pickImage : null,
                      icon: Icon(
                        selectedImages.isEmpty
                            ? Icons.camera_alt
                            : Icons.add_a_photo,
                        color: selectedImages.length < maxFaceImages
                            ? AppColors.primaryBlue
                            : Colors.grey,
                      ),
                      label: Text(
                        selectedImages.isEmpty
                            ? "Upload Face Images (up to $maxFaceImages)"
                            : selectedImages.length < maxFaceImages
                                ? "Add More Images (${selectedImages.length}/$maxFaceImages)"
                                : "Maximum Images Reached ($maxFaceImages/$maxFaceImages)",
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  CustomButton(
                    text: "Save Student",
                    icon: Icons.save,
                    onPressed: saveStudent,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}