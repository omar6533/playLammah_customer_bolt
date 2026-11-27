import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import '../models/main_category.dart';
import '../models/sub_category.dart';
import '../models/question.dart';
import '../models/game_record.dart';
import '../models/user_profile.dart';
import '../models/payment_record.dart';

class FirebaseService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  // Auth Methods
  Future<UserCredential> signUp({
    required String email,
    required String password,
    required String name,
    required String mobile,
  }) async {
    final userCredential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    if (userCredential.user != null) {
      await _firestore
          .collection('user_profiles')
          .doc(userCredential.user!.uid)
          .set({
        'id': userCredential.user!.uid,
        'email': email,
        'name': name,
        'mobile': mobile,
        'trials_remaining': 1,
        'available_games': 0,
        'created_at': FieldValue.serverTimestamp(),
      });
    }

    return userCredential;
  }

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  User? getCurrentUser() {
    return _auth.currentUser;
  }

  /// Waits for Firebase to restore a persisted session on app start;
  /// `currentUser` is null until that first auth event arrives.
  Future<User?> restoreSession() => _auth.authStateChanges().first;

  /// Branded Arabic emails come from our Cloud Functions (functions/index.js)
  /// and link straight to the Arabic handler page. If the function is
  /// unavailable, fall back to Firebase's built-in email so nobody is stuck.
  /// Rate-limit errors are passed on so the user sees "wait a moment".
  Future<bool> _sendViaFunction(String name, [Map<String, dynamic>? data]) async {
    try {
      await FirebaseFunctions.instance.httpsCallable(name).call(data);
      return true;
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'resource-exhausted') rethrow;
      debugPrint('⚠️ $name failed (${e.code}), using Firebase email: ${e.message}');
      return false;
    } catch (e) {
      debugPrint('⚠️ $name failed, using Firebase email: $e');
      return false;
    }
  }

  /// Deletes the account and its data on the server, then signs out locally.
  Future<void> deleteAccount() async {
    await FirebaseFunctions.instance.httpsCallable('deleteAccount').call();
    await _auth.signOut();
  }

  Future<void> sendEmailVerification() async {
    if (await _sendViaFunction('sendVerificationEmail')) return;
    await _auth.setLanguageCode('ar');
    // No ActionCodeSettings: on iOS Firebase wraps the continue URL in its
    // retired /__/auth/links page, which ends in "The operation is not valid".
    await _auth.currentUser?.sendEmailVerification();
  }

  /// Refreshes the user from Firebase so a verification done in the email
  /// link is picked up without signing in again.
  Future<bool> reloadEmailVerified() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  // Email action links (verify email / reset password) handled in-app.
  Future<void> applyActionCode(String code) => _auth.applyActionCode(code);

  Future<String> verifyPasswordResetCode(String code) =>
      _auth.verifyPasswordResetCode(code);

  Future<void> confirmPasswordReset(String code, String newPassword) =>
      _auth.confirmPasswordReset(code: code, newPassword: newPassword);

  Future<void> sendPasswordResetEmail(String email) async {
    if (await _sendViaFunction('sendPasswordResetEmail', {'email': email})) {
      return;
    }
    await _auth.setLanguageCode('ar');
    await _auth.sendPasswordResetEmail(email: email);
  }

  Stream<User?> authStateChanges() {
    return _auth.authStateChanges();
  }

  // User Profile Methods
  /// Creates the profile for an account that signed in without one (e.g. an
  /// interrupted sign-up), with the same defaults as [signUp].
  Future<void> createMissingProfile(User user) async {
    final ref = _firestore.collection('user_profiles').doc(user.uid);
    if ((await ref.get()).exists) return;
    final email = user.email ?? '';
    await ref.set({
      'id': user.uid,
      'email': email,
      'name': user.displayName ?? email.split('@').first,
      'mobile': '',
      'trials_remaining': 1,
      'available_games': 0,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  Future<UserProfile> getUserProfile(String userId) async {
    final doc = await _firestore.collection('user_profiles').doc(userId).get();

    if (!doc.exists) throw Exception('User profile not found');

    final data = doc.data()!;
    return UserProfile.fromJson({
      ...data,
      'created_at':
          (data['created_at'] as Timestamp).toDate().toIso8601String(),
    });
  }

  Future<void> updateUserProfile({
    required String userId,
    required String name,
    required String mobile,
  }) async {
    await _firestore.collection('user_profiles').doc(userId).update({
      'name': name,
      'mobile': mobile,
    });
  }

  Future<void> updateTrialsRemaining(String userId, int remaining) async {
    await _firestore.collection('user_profiles').doc(userId).update({
      'trials_remaining': remaining,
    });
  }

  Future<void> addGamesToUser(String userId, int gamesToAdd) async {
    final docRef = _firestore.collection('user_profiles').doc(userId);
    final doc = await docRef.get();

    if (doc.exists) {
      final currentGames = doc.data()?['available_games'] as int? ?? 0;
      await docRef.update({
        'available_games': currentGames + gamesToAdd,
      });
    }
  }

  Future<void> decrementAvailableGames(String userId) async {
    final docRef = _firestore.collection('user_profiles').doc(userId);
    final doc = await docRef.get();

    if (doc.exists) {
      final currentGames = doc.data()?['available_games'] as int? ?? 0;
      if (currentGames > 0) {
        await docRef.update({
          'available_games': currentGames - 1,
        });
      }
    }
  }

  // Payment Methods
  Future<String> recordPayment({
    required String userId,
    required String userEmail,
    required String userName,
    required String userMobile,
    required String packageId,
    required String packageTitle,
    required int gamesCount,
    required int amountInHalalas,
    required String invoiceId,
    String paymentStatus = 'completed',
    Map<String, dynamic>? metadata,
  }) async {
    final docRef = _firestore.collection('payment_transactions').doc();

    await docRef.set({
      'id': docRef.id,
      'user_id': userId,
      'user_email': userEmail,
      'user_name': userName,
      'user_mobile': userMobile,
      'package_id': packageId,
      'package_title': packageTitle,
      'games_count': gamesCount,
      'amount_in_halalas': amountInHalalas,
      'currency': 'SAR',
      'invoice_id': invoiceId,
      'payment_status': paymentStatus,
      'created_at': FieldValue.serverTimestamp(),
      'metadata': metadata,
    });

    return docRef.id;
  }

  Future<List<PaymentRecord>> getPaymentsByUser(String userId) async {
    final snapshot = await _firestore
        .collection('payment_transactions')
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      return PaymentRecord.fromJson({
        ...data,
        'created_at':
            (data['created_at'] as Timestamp?)?.toDate().toIso8601String() ??
                DateTime.now().toIso8601String(),
      });
    }).toList();
  }

  Future<List<PaymentRecord>> getAllPayments({int? limit}) async {
    var query = _firestore
        .collection('payment_transactions')
        .orderBy('created_at', descending: true);

    if (limit != null) {
      query = query.limit(limit);
    }

    final snapshot = await query.get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      return PaymentRecord.fromJson({
        ...data,
        'created_at':
            (data['created_at'] as Timestamp?)?.toDate().toIso8601String() ??
                DateTime.now().toIso8601String(),
      });
    }).toList();
  }

  Future<PaymentRecord?> getPaymentByInvoiceId(String invoiceId) async {
    final snapshot = await _firestore
        .collection('payment_transactions')
        .where('invoice_id', isEqualTo: invoiceId)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;

    final data = snapshot.docs.first.data();
    return PaymentRecord.fromJson({
      ...data,
      'created_at':
          (data['created_at'] as Timestamp?)?.toDate().toIso8601String() ??
              DateTime.now().toIso8601String(),
    });
  }

  // Category Methods
  Future<List<MainCategory>> getMainCategories() async {
    // Fetch all active main categories; sort in-memory to avoid composite index requirement.
    final snapshot = await _firestore
        .collection('main_categories')
        .where('is_active', isEqualTo: true)
        .get();

    final cats = snapshot.docs.map((doc) {
      final data = doc.data();
      return MainCategory.fromJson({
        'id': doc.id,
        ...data,
        // admin writes display_order; fall back to order_num for legacy docs
        'order': data['display_order'] ?? data['order_num'] ?? 0,
      });
    }).toList();
    cats.sort((a, b) => a.order.compareTo(b.order));
    return cats;
  }

  Future<List<SubCategory>> getSubCategoriesByMainCategory(
      String mainCategoryId) async {
    // Filter by main_category_id only; sort in-memory to avoid composite index.
    final snapshot = await _firestore
        .collection('sub_categories')
        .where('main_category_id', isEqualTo: mainCategoryId)
        .get();

    final subs = snapshot.docs
        .map((doc) {
          final data = doc.data();
          return SubCategory.fromJson({
            'id': doc.id,
            ...data,
            'order': data['display_order'] ?? data['order_num'] ?? 0,
          });
        })
        .where((s) => s.isActive)
        .toList();
    subs.sort((a, b) => a.order.compareTo(b.order));
    return subs;
  }

  // Question Methods
  Future<int> getQuestionCountBySubCategory(String subCategoryId) async {
    final agg = await _firestore
        .collection('questions')
        .where('sub_category_id', isEqualTo: subCategoryId)
        .count()
        .get();
    return agg.count ?? 0;
  }

  Future<List<Question>> getQuestionsBySubCategory(String subCategoryId) async {
    // Filter by sub_category_id only; sort in-memory to avoid composite index.
    final snapshot = await _firestore
        .collection('questions')
        .where('sub_category_id', isEqualTo: subCategoryId)
        .get();

    final questions = snapshot.docs
        .map((doc) {
          final data = doc.data();
          return Question.fromJson({
            'id': doc.id,
            ...data,
            'order': data['display_order'] ?? data['order_num'] ?? 0,
          });
        })
        .where((q) => q.isActive)
        .toList();
    questions.sort((a, b) => a.order.compareTo(b.order));
    return questions;
  }

  Future<Question?> getQuestionById(String questionId) async {
    final doc = await _firestore.collection('questions').doc(questionId).get();

    if (!doc.exists) return null;

    final data = doc.data()!;
    return Question.fromJson({
      'id': doc.id,
      ...data,
      'order': data['order_num'] ?? 0,
    });
  }

  // Game Methods
  Future<String> createGame({
    required String userId,
    required String gameName,
    required String leftTeamName,
    required String rightTeamName,
    required List<String> selectedSubcategories,
    List<String> leftTeamTools = const [],
    List<String> rightTeamTools = const [],
  }) async {
    final gameRef = await _firestore.collection('games').add({
      'user_id': userId,
      'game_name': gameName,
      'left_team_name': leftTeamName,
      'right_team_name': rightTeamName,
      'left_team_score': 0,
      'right_team_score': 0,
      'current_turn': 'left',
      'status': 'active',
      'winner': null,
      'played_questions': [],
      'selected_subcategories': selectedSubcategories,
      'left_team_tools': leftTeamTools,
      'right_team_tools': rightTeamTools,
      'used_tools': [],
      'play_count': 1,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'completed_at': null,
    });

    return gameRef.id;
  }

  Future<GameRecord> getGameById(String gameId) async {
    final doc = await _firestore.collection('games').doc(gameId).get();

    if (!doc.exists) throw Exception('Game not found');

    final data = doc.data()!;
    return GameRecord.fromJson({
      'id': doc.id,
      ...data,
      'created_at':
          (data['created_at'] as Timestamp).toDate().toIso8601String(),
      'updated_at':
          (data['updated_at'] as Timestamp).toDate().toIso8601String(),
      'completed_at': data['completed_at'] != null
          ? (data['completed_at'] as Timestamp).toDate().toIso8601String()
          : null,
    });
  }

  Future<List<GameRecord>> getUserGames(String userId) async {
    final snapshot = await _firestore
        .collection('games')
        .where('user_id', isEqualTo: userId)
        .get();

    final games = snapshot.docs.map((doc) {
      final data = doc.data();
      final createdTs = data['created_at'];
      final updatedTs = data['updated_at'];
      final completedTs = data['completed_at'];
      return GameRecord.fromJson({
        'id': doc.id,
        ...data,
        'created_at': createdTs is Timestamp
            ? createdTs.toDate().toIso8601String()
            : DateTime.now().toIso8601String(),
        'updated_at': updatedTs is Timestamp
            ? updatedTs.toDate().toIso8601String()
            : DateTime.now().toIso8601String(),
        'completed_at': completedTs is Timestamp
            ? completedTs.toDate().toIso8601String()
            : null,
      });
    }).toList();
    games.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return games;
  }

  Future<void> updateGameScore({
    required String gameId,
    required int leftTeamScore,
    required int rightTeamScore,
    required String currentTurn,
  }) async {
    await _firestore.collection('games').doc(gameId).update({
      'left_team_score': leftTeamScore,
      'right_team_score': rightTeamScore,
      'current_turn': currentTurn,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> addPlayedQuestion(String gameId, String questionId) async {
    await _firestore.collection('games').doc(gameId).update({
      'played_questions': FieldValue.arrayUnion([questionId]),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> completeGame({
    required String gameId,
    required String status,
    required String? winner,
  }) async {
    await _firestore.collection('games').doc(gameId).update({
      'status': status,
      'winner': winner,
      'completed_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateGamePlayCount(String gameId, int playCount) async {
    await _firestore.collection('games').doc(gameId).update({
      'play_count': playCount,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> resetGameForReplay(String gameId) async {
    await _firestore.collection('games').doc(gameId).update({
      'status': 'active',
      'left_team_score': 0,
      'right_team_score': 0,
      'current_turn': 'left',
      'played_questions': [],
      'used_tools': [],
      'winner': null,
      'completed_at': null,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> reportQuestion(Map<String, dynamic> report) async {
    await _firestore.collection('question_reports').add({
      ...report,
      'status': 'new',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> addUsedTool(String gameId, String entry) async {
    await _firestore.collection('games').doc(gameId).update({
      'used_tools': FieldValue.arrayUnion([entry]),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }
}
