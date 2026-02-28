import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart'; // WAJIB: Import ini untuk Secondary App

import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ====================================================================
  // 1. FUNGSI LOGIN (Milik Anda - Tidak Berubah)
  // ====================================================================
  Future<UserModel?> signIn(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? user = result.user;

      if (user != null) {
        DocumentSnapshot userDoc = await _firestore
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          return UserModel.fromFirestore(
            userDoc.data() as Map<String, dynamic>,
            user.uid,
          );
        } else {
          await _auth.signOut();
          return null;
        }
      }
      return null;
    } catch (e) {
      print("Error login: $e");
      return null;
    }
  }

  // ====================================================================
  // 2. FUNGSI BARU: BUAT AKUN STAF (Tanpa Logout Master Admin)
  // ====================================================================
  Future<String?> createStaffAccount({
    required String email,
    required String password,
    required String name,
  }) async {
    FirebaseApp? secondaryApp;
    try {
      // A. Buat instance Firebase "Cadangan" (Secondary)
      // Ini trik agar Auth tidak mendeteksi ini sebagai sesi utama di HP ini
      secondaryApp = await Firebase.initializeApp(
        name: 'SecondaryApp',
        options: Firebase.app().options,
      );

      // B. Buat User menggunakan Auth dari instance cadangan tersebut
      UserCredential userCredential = await FirebaseAuth.instanceFor(
        app: secondaryApp,
      ).createUserWithEmailAndPassword(email: email, password: password);

      // C. Simpan data staf ke Firestore (Database Utama)
      // Kita set otomatis role-nya jadi 'admin' (Kasir)
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'uid': userCredential.user!.uid,
        'name': name,
        'email': email,
        'role': 'admin', // <--- PENTING: Role khusus Kasir
        'created_at': Timestamp.now(),
      });

      // D. Sukses (Return null artinya tidak ada error)
      return null;
    } on FirebaseAuthException catch (e) {
      // Tangkap error khusus Firebase (misal: email sudah dipakai)
      return e.message;
    } catch (e) {
      return "Terjadi kesalahan: $e";
    } finally {
      // E. Hapus instance cadangan agar memori bersih
      if (secondaryApp != null) {
        await secondaryApp.delete();
      }
    }
  }

  // ====================================================================
  // 3. FUNGSI LOGOUT
  // ====================================================================
  Future<void> signOut() async {
    return _auth.signOut();
  }
}
