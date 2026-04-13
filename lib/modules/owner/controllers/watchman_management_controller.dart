import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../../data/models/app_models.dart';
import '../../../widgets/app_snackbar.dart';

class WatchmanManagementController extends GetxController {
  final AuthService _authService = Get.find();
  final FirebaseService _firebaseService = Get.find();

  // Add watchman form
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  // Edit watchman form
  final editNameController = TextEditingController();
  final editPhoneController = TextEditingController();
  final editPasswordController = TextEditingController();
  final editFormKey = GlobalKey<FormState>();

  final RxList<UserModel> watchmen = <UserModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isEditing = false.obs;
  final Rx<File?> selectedImage = Rx<File?>(null);
  final Rx<File?> editSelectedImage = Rx<File?>(null);
  final RxBool isPasswordVisible = false.obs;
  final RxBool isEditPasswordVisible = false.obs;
  final Rx<UserModel?> editingWatchman = Rx<UserModel?>(null);

  String get buildingId {
    final user = _authService.currentUser.value;
    if (user == null) return '';
    final id = user.buildingId ?? user.uid;
    debugPrint('🏢 WatchmanMgmt buildingId: $id');
    return id;
  }

  @override
  void onInit() {
    super.onInit();
    debugPrint('🏗️ WatchmanManagementController onInit');
    debugPrint('🏗️ Building ID: $buildingId');
    _listenWatchmen();
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    editNameController.dispose();
    editPhoneController.dispose();
    editPasswordController.dispose();
    super.onClose();
  }

  void _listenWatchmen() {
    if (buildingId.isEmpty) {
      debugPrint('❌ buildingId is empty');
      return;
    }
    _firebaseService.getWatchmenStream(buildingId).listen(
      (list) {
        debugPrint('👥 Watchmen received: ${list.length}');
        watchmen.assignAll(list);
      },
      onError: (e) {
        debugPrint('❌ Watchmen stream error: $e');
      },
    );
  }

  // ── Pick Image ────────────────────────────────────────────────────
  Future<void> pickImage({bool isEdit = false}) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 500,
    );
    if (picked != null) {
      if (isEdit) {
        editSelectedImage.value = File(picked.path);
      } else {
        selectedImage.value = File(picked.path);
      }
    }
  }

  // ── Add Watchman ──────────────────────────────────────────────────
  Future<void> addWatchman() async {
    if (!formKey.currentState!.validate()) return;
    isSubmitting.value = true;

    try {
      debugPrint('➕ Creating watchman account...');

      // Use secondary Firebase app to avoid signing out owner
      FirebaseApp secondaryApp;
      try {
        secondaryApp = Firebase.app('secondary');
      } catch (_) {
        secondaryApp = await Firebase.initializeApp(
          name: 'secondary',
          options: Firebase.app().options,
        );
      }

      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      debugPrint('✅ Auth created: ${cred.user?.uid}');
      await secondaryAuth.signOut();

      String? profileUrl;
      if (selectedImage.value != null) {
        profileUrl = await _firebaseService.uploadProfileImage(
            cred.user!.uid, selectedImage.value!);
      }

      final watchman = UserModel(
        uid: cred.user!.uid,
        email: emailController.text.trim(),
        name: nameController.text.trim(),
        phone: phoneController.text.trim(),
        role: 'watchman',
        profileImageUrl: profileUrl,
        buildingId: buildingId,
        isActive: true,
        createdAt: DateTime.now(),
        // ✅ Store password so owner can update it later without re-entering
        tempPassword: passwordController.text,
      );

      await _firebaseService.createUser(watchman);
      _clearAddForm();
      Get.back();
      AppSnackbar.success('Success', '${watchman.name} added successfully');
    } catch (e) {
      debugPrint('❌ addWatchman error: $e');
      AppSnackbar.error('Failed', e.toString());
    } finally {
      isSubmitting.value = false;
    }
  }

  // ── Open Edit Sheet ───────────────────────────────────────────────
  void openEditSheet(UserModel watchman) {
    editingWatchman.value = watchman;
    editNameController.text = watchman.name;
    editPhoneController.text = watchman.phone;
    editPasswordController.clear();
    editSelectedImage.value = null;
    isEditPasswordVisible.value = false;
  }

  // ── Update Watchman ───────────────────────────────────────────────
  Future<void> updateWatchman() async {
    if (!editFormKey.currentState!.validate()) return;
    if (editingWatchman.value == null) return;

    isEditing.value = true;

    try {
      debugPrint('✏️ Updating watchman: ${editingWatchman.value!.name}');

      final watchman = editingWatchman.value!;
      String? newProfileUrl = watchman.profileImageUrl;

      // Upload new image if selected
      if (editSelectedImage.value != null) {
        debugPrint('📤 Uploading new profile image...');
        newProfileUrl = await _firebaseService.uploadProfileImage(
            watchman.uid, editSelectedImage.value!);
        debugPrint('✅ New image uploaded: $newProfileUrl');
      }

      final newPassword = editPasswordController.text.trim();

      // Update Firestore document
      final updateData = <String, dynamic>{
        'name': editNameController.text.trim(),
        'phone': editPhoneController.text.trim(),
        'profileImageUrl': newProfileUrl,
        // ✅ Keep tempPassword in sync if password is being changed
        if (newPassword.isNotEmpty) 'tempPassword': newPassword,
      };

      await _firebaseService.updateUser(watchman.uid, updateData);
      debugPrint('✅ Firestore updated');

      // Update Firebase Auth password if provided
      if (newPassword.isNotEmpty) {
        final storedPassword = watchman.tempPassword;
        if (storedPassword == null || storedPassword.isEmpty) {
          AppSnackbar.warning('Cannot Update',
              'No stored credentials found. Ask watchman to reset via email.');
          isEditing.value = false;
          return;
        }
        debugPrint('🔐 Updating password...');
        final passwordUpdated = await _updateWatchmanPassword(
          watchman.email,
          storedPassword,
          newPassword,
        );
        if (!passwordUpdated) {
          isEditing.value = false;
          return;
        }
      }

      Get.back();
      AppSnackbar.success(
          'Updated', '${editNameController.text} updated successfully');
    } catch (e) {
      debugPrint('❌ updateWatchman error: $e');
      AppSnackbar.error('Update Failed', e.toString());
    } finally {
      isEditing.value = false;
      editingWatchman.value = null;
    }
  }

  // ── Update Password via Secondary App (no email) ──────────────────
  Future<bool> _updateWatchmanPassword(
      String email, String currentPassword, String newPassword) async {
    try {
      FirebaseApp secondaryApp;
      try {
        secondaryApp = Firebase.app('secondary');
      } catch (_) {
        secondaryApp = await Firebase.initializeApp(
          name: 'secondary',
          options: Firebase.app().options,
        );
      }

      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

      // Sign in as the watchman on secondary app using stored credentials
      final cred = await secondaryAuth.signInWithEmailAndPassword(
        email: email,
        password: currentPassword,
      );

      // Directly update password — no email sent
      await cred.user!.updatePassword(newPassword);
      await secondaryAuth.signOut();

      debugPrint('✅ Password updated directly for $email');
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('❌ Password update error: ${e.code}');
      AppSnackbar.error('Error', 'Failed to update password: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('❌ Password update error: $e');
      AppSnackbar.error('Error', 'Failed to update password');
      return false;
    }
  }

  // ── Toggle Status ─────────────────────────────────────────────────
  Future<void> toggleWatchmanStatus(UserModel watchman) async {
    try {
      await _firebaseService.updateUser(watchman.uid, {
        'isActive': !watchman.isActive,
      });
      AppSnackbar.success(
        'Updated',
        watchman.isActive
            ? '${watchman.name} has been deactivated'
            : '${watchman.name} has been activated',
      );
    } catch (e) {
      AppSnackbar.error('Error', 'Failed to update status');
    }
  }

  // ── Delete Watchman ───────────────────────────────────────────────
  Future<void> deleteWatchman(UserModel watchman) async {
    final confirmed = await Get.dialog<bool>(AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Confirm Delete'),
      content: Text('Remove ${watchman.name} from your team?'),
      actions: [
        TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () => Get.back(result: true),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          child: const Text('Delete', style: TextStyle(color: Colors.white)),
        ),
      ],
    ));

    if (confirmed != true) return;

    try {
      await _firebaseService.updateUser(watchman.uid, {
        'isActive': false,
        'buildingId': null,
      });
      if (watchman.profileImageUrl != null) {
        await _firebaseService.deleteProfileImage(watchman.uid);
      }
      AppSnackbar.success('Removed', '${watchman.name} removed from team');
    } catch (e) {
      AppSnackbar.error('Error', 'Failed to remove watchman');
    }
  }

  void _clearAddForm() {
    nameController.clear();
    emailController.clear();
    phoneController.clear();
    passwordController.clear();
    selectedImage.value = null;
  }

  // ── Validators ────────────────────────────────────────────────────
  String? validateName(String? v) =>
      v == null || v.trim().isEmpty ? 'Name is required' : null;

  String? validateEmail(String? v) {
    if (v == null || v.isEmpty) return 'Email is required';
    if (!GetUtils.isEmail(v)) return 'Enter valid email';
    return null;
  }

  String? validatePhone(String? v) =>
      v == null || v.trim().isEmpty ? 'Phone is required' : null;

  String? validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Min 6 characters';
    return null;
  }

  String? validateEditPassword(String? v) {
    if (v == null || v.isEmpty) return null; // optional
    if (v.length < 6) return 'Min 6 characters';
    return null;
  }
}
