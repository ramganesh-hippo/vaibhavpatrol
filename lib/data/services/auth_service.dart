import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_models.dart';
import 'firebase_service.dart';
import '../../core/constants/app_constants.dart';

class AuthService extends GetxService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseService _firebaseService = Get.find();

  final Rx<UserModel?> currentUser = Rx<UserModel?>(null);
  final RxBool isLoading = false.obs;
  final RxBool authStateResolved = false.obs;
  // Add this getter
  String get currentBuildingId =>
      currentUser.value?.buildingId ?? currentUser.value?.uid ?? '';

  String get currentUserRole => currentUser.value?.role ?? '';

  bool get isOwner => currentUser.value?.role == 'owner';

  bool get isWatchman => currentUser.value?.role == 'watchman';

  final Completer<void> _initCompleter = Completer<void>();
  Future<void> get initCompleted => _initCompleter.future;

  User? get firebaseUser => _auth.currentUser;
  bool get isLoggedIn => _auth.currentUser != null;

  @override
  void onInit() {
    super.onInit();
    debugPrint('🔧 AuthService onInit called');
    _initCurrentUser();
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  Future<void> _initCurrentUser() async {
    debugPrint('🔧 _initCurrentUser started');
    try {
      final user = _auth.currentUser;
      debugPrint('🔧 Firebase currentUser: $user');
      if (user != null) {
        debugPrint('🔧 Fetching Firestore profile for uid: ${user.uid}');
        final userModel = await _firebaseService.getUser(user.uid);
        debugPrint('🔧 Firestore userModel: $userModel');
        currentUser.value = userModel;
      } else {
        debugPrint('🔧 No Firebase user logged in');
      }
    } catch (e) {
      debugPrint('❌ _initCurrentUser error: $e');
      currentUser.value = null;
    } finally {
      debugPrint('✅ _initCurrentUser complete, completing initCompleted');
      authStateResolved.value = true;
      if (!_initCompleter.isCompleted) {
        _initCompleter.complete();
      }
    }
  }

  Future<void> _onAuthStateChanged(User? user) async {
    debugPrint('🔄 authStateChanged: $user');
    if (user != null) {
      final userModel = await _firebaseService.getUser(user.uid);
      debugPrint('🔄 authStateChanged userModel: $userModel');
      currentUser.value = userModel;
      if (userModel != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.prefUserId, user.uid);
        await prefs.setString(AppConstants.prefUserRole, userModel.role);
      }
    } else {
      debugPrint('🔄 authStateChanged: user is null');
      currentUser.value = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.prefUserId);
      await prefs.remove(AppConstants.prefUserRole);
    }
    if (!_initCompleter.isCompleted) {
      _initCompleter.complete();
    }
  }

  Future<UserCredential?> signIn(String email, String password) async {
    isLoading.value = true;
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
      final userModel = await _firebaseService.getUser(cred.user!.uid);
      currentUser.value = userModel;
      return cred;
    } on FirebaseAuthException catch (e) {
      throw _mapAuthError(e.code);
    } finally {
      isLoading.value = false;
    }
  }

  Future<UserCredential?> createWatchmanAccount(
      String email, String password) async {
    try {
      debugPrint('🔐 Creating secondary Firebase app for watchman account...');

      // ✅ Use a SECONDARY Firebase app so owner stays logged in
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
        email: email,
        password: password,
      );

      debugPrint('✅ Watchman account created without affecting owner session');
      debugPrint('✅ New UID: ${cred.user?.uid}');

      // Sign out from secondary app
      await secondaryAuth.signOut();

      return cred;
    } on FirebaseAuthException catch (e) {
      debugPrint('❌ createWatchmanAccount error: ${e.code}');
      throw _mapAuthError(e.code);
    }
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    await _auth.signOut();
    currentUser.value = null;
  }

  Future<void> refreshCurrentUser() async {
    if (firebaseUser != null) {
      final user = await _firebaseService.getUser(firebaseUser!.uid);
      currentUser.value = user;
    }
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'email-already-in-use':
        return 'Email already in use';
      case 'weak-password':
        return 'Password must be at least 6 characters';
      case 'invalid-email':
        return 'Invalid email address';
      case 'too-many-requests':
        return 'Too many attempts. Try again later';
      default:
        return 'Authentication failed. Please try again';
    }
  }
}
