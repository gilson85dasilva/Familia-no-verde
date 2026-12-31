import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_state_model.dart';
import 'local_storage_service.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LocalStorageService _localStorage = LocalStorageService();

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserCredential> signUp(String email, String password) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<UserCredential> signIn(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> saveToCloud(AppStateModel state) async {
    if (currentUser == null) return;
    
    await _localStorage.saveState(state, currentUser!.uid);
    
    final docRef = _firestore
        .collection('artifacts')
        .doc('financas-pro-v3')
        .collection('users')
        .doc(currentUser!.uid)
        .collection('profile')
        .doc('data');

    await docRef.set(state.toJson());
  }

  Future<AppStateModel?> loadFromCloud() async {
    if (currentUser == null) return null;

    final docRef = _firestore
        .collection('artifacts')
        .doc('financas-pro-v3')
        .collection('users')
        .doc(currentUser!.uid)
        .collection('profile')
        .doc('data');

    final snapshot = await docRef.get();
    
    if (!snapshot.exists) return null;
    
    final state = AppStateModel.fromJson(snapshot.data()!);
    await _localStorage.saveState(state, currentUser!.uid);
    
    return state;
  }

  Stream<AppStateModel?> syncData() {
    if (currentUser == null) {
      return Stream.value(null);
    }

    final docRef = _firestore
        .collection('artifacts')
        .doc('financas-pro-v3')
        .collection('users')
        .doc(currentUser!.uid)
        .collection('profile')
        .doc('data');

    return docRef.snapshots().asyncMap((snapshot) async {
      if (!snapshot.exists) return null;
      
      final state = AppStateModel.fromJson(snapshot.data()!);
      await _localStorage.saveState(state, currentUser!.uid);
      
      return state;
    });
  }

  Future<AppStateModel?> loadFromLocal() async {
    if (currentUser == null) return null;
    return await _localStorage.loadState(currentUser!.uid);
  }
}
