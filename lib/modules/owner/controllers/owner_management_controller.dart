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

class OwnerManagementController extends GetxController {
  final AuthService _authService = Get.find();
  final FirebaseService _firebaseService = Get.find();

  // Add owner form
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  // Edit owner form
  final editNameController = TextEditingController();
  final editPhoneController = TextEditingController();
  final editPasswordController = TextEditingController();
  final editFormKey = GlobalKey<FormState>();

  final RxList<UserModel> owners = <UserModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isEditing = false.obs;
  final Rx<File?> selectedImage = Rx<File?>(null);
  final Rx<File?> editSelectedImage = Rx<File?>(null);
  final RxBool isPasswordVisible = false.obs;
  final RxBool isEditPasswordVisible = false.obs;
  final Rx<UserModel?> editingOwner = Rx<UserModel?>(null);

  String get buildingId {
    final user = _authService.currentUser.value;
    if (user == null) return '';
    final id = user.buildingId ?? user.uid;
    debugPrint('🏢 OwnerMgmt buildingId: $id');
    return id;
  }

  String get currentOwnerId => _authService.currentUser.value?.uid ?? '';

  @override
  void onInit() {
    super.onInit();
    debugPrint('👑 OwnerManagementController onInit');
    _listenOwners();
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

  void _listenOwners() {
    if (buildingId.isEmpty) return;
    debugPrint('👂 Listening to owners stream...');
    _firebaseService.getOwnersStream(buildingId).listen(
      (list) {
        debugPrint('👑 Owners received: ${list.length}');
        owners.assignAll(list);
      },
      onError: (e) {
        debugPrint('❌ Owners stream error: $e');
      },
    );
  }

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

  // ── Add Owner ─────────────────────────────────────────────────────
  Future<void> addOwner() async {
    if (!formKey.currentState!.validate()) return;
    isSubmitting.value = true;

    try {
      debugPrint('👑 Creating owner account...');

      // Use secondary app to avoid signing out current owner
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

      debugPrint('✅ Owner Auth created: ${cred.user?.uid}');
      await secondaryAuth.signOut();

      String? profileUrl;
      if (selectedImage.value != null) {
        profileUrl = await _firebaseService.uploadProfileImage(
            cred.user!.uid, selectedImage.value!);
      }

      // ✅ Create owner with same buildingId as current owner
      final newOwner = UserModel(
        uid: cred.user!.uid,
        email: emailController.text.trim(),
        name: nameController.text.trim(),
        phone: phoneController.text.trim(),
        role: 'owner', // ✅ Role is owner
        profileImageUrl: profileUrl,
        buildingId: buildingId, // ✅ Same building
        isActive: true,
        createdAt: DateTime.now(),
      );

      await _firebaseService.createUser(newOwner);
      _clearForm();
      Get.back();
      AppSnackbar.success(
          'Owner Added', '${newOwner.name} added as owner successfully');
    } catch (e) {
      debugPrint('❌ addOwner error: $e');
      AppSnackbar.error('Failed', e.toString());
    } finally {
      isSubmitting.value = false;
    }
  }

  // ── Open Edit Sheet ───────────────────────────────────────────────
  void openEditSheet(UserModel owner) {
    editingOwner.value = owner;
    editNameController.text = owner.name;
    editPhoneController.text = owner.phone;
    editPasswordController.clear();
    editSelectedImage.value = null;
    isEditPasswordVisible.value = false;
  }

  // ── Update Owner ──────────────────────────────────────────────────
  Future<void> updateOwner() async {
    if (!editFormKey.currentState!.validate()) return;
    if (editingOwner.value == null) return;
    isEditing.value = true;

    try {
      final owner = editingOwner.value!;
      String? newProfileUrl = owner.profileImageUrl;

      if (editSelectedImage.value != null) {
        newProfileUrl = await _firebaseService.uploadProfileImage(
            owner.uid, editSelectedImage.value!);
      }

      await _firebaseService.updateUser(owner.uid, {
        'name': editNameController.text.trim(),
        'phone': editPhoneController.text.trim(),
        'profileImageUrl': newProfileUrl,
      });

      if (editPasswordController.text.isNotEmpty) {
        await _authService.sendPasswordReset(owner.email);
        AppSnackbar.info(
            'Password Reset', 'Reset email sent to ${owner.email}');
      }

      Get.back();
      AppSnackbar.success(
          'Updated', '${editNameController.text} updated successfully');
    } catch (e) {
      debugPrint('❌ updateOwner error: $e');
      AppSnackbar.error('Failed', e.toString());
    } finally {
      isEditing.value = false;
      editingOwner.value = null;
    }
  }

  // ── Toggle Owner Status ───────────────────────────────────────────
  Future<void> toggleOwnerStatus(UserModel owner) async {
    // Cannot deactivate yourself
    if (owner.uid == currentOwnerId) {
      AppSnackbar.warning(
          'Cannot Deactivate', 'You cannot deactivate your own account');
      return;
    }
    try {
      await _firebaseService.updateUser(owner.uid, {
        'isActive': !owner.isActive,
      });
      AppSnackbar.success(
        'Updated',
        owner.isActive
            ? '${owner.name} deactivated'
            : '${owner.name} activated',
      );
    } catch (e) {
      AppSnackbar.error('Error', 'Failed to update status');
    }
  }

  // ── Remove Owner ──────────────────────────────────────────────────
  Future<void> removeOwner(UserModel owner) async {
    // Cannot remove yourself
    if (owner.uid == currentOwnerId) {
      AppSnackbar.warning(
          'Cannot Remove', 'You cannot remove your own account');
      return;
    }

    final confirmed = await Get.dialog<bool>(AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Remove Owner'),
      content: Text(
          'Remove ${owner.name} as owner? They will lose access to this building.'),
      actions: [
        TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () => Get.back(result: true),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          child: const Text('Remove', style: TextStyle(color: Colors.white)),
        ),
      ],
    ));

    if (confirmed != true) return;

    try {
      await _firebaseService.updateUser(owner.uid, {
        'isActive': false,
        'buildingId': null,
        'role': 'watchman', // Demote to watchman
      });
      AppSnackbar.success('Removed', '${owner.name} removed as owner');
    } catch (e) {
      AppSnackbar.error('Error', 'Failed to remove owner');
    }
  }

  void _clearForm() {
    nameController.clear();
    emailController.clear();
    phoneController.clear();
    passwordController.clear();
    selectedImage.value = null;
  }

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
    if (v == null || v.isEmpty) return null;
    if (v.length < 6) return 'Min 6 characters';
    return null;
  }
}
