import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// --- SERVICE AUTHENTICATION ---
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Login dan ambil Role user
  Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = userCredential.user;
      if (user != null) {
        // Ambil data role dari Firestore collection 'users'
        DocumentSnapshot doc = await _db
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists) {
          return {
            'user': user,
            'role': doc['role'], // 'master_admin' atau 'admin'
          };
        }
      }
    } catch (e) {
      rethrow; // Lempar error ke UI untuk ditampilkan
    }
    return null;
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}

// --- SERVICE TRANSAKSI (FIRESTORE) ---
class TransactionService {
  final CollectionReference _trxRef = FirebaseFirestore.instance.collection(
    'transactions',
  );

  // Create (Tambah Transaksi)
  Future<void> addTransaction({
    required String customerName,
    required String serviceName,
    required double weight,
    required double totalPrice,
  }) async {
    await _trxRef.add({
      'customerName': customerName,
      'serviceName': serviceName,
      'weight': weight,
      'totalPrice': totalPrice,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'Proses', // Default status
    });
  }

  // Update (Edit Transaksi)
  Future<void> updateTransaction({
    required String docId,
    required String customerName,
    required String serviceName,
    required double weight,
    required double totalPrice,
    required String status,
  }) async {
    await _trxRef.doc(docId).update({
      'customerName': customerName,
      'serviceName': serviceName,
      'weight': weight,
      'totalPrice': totalPrice,
      'status': status,
    });
  }

  // Delete (Hapus Transaksi)
  Future<void> deleteTransaction(String docId) async {
    await _trxRef.doc(docId).delete();
  }

  // Read (Stream Data untuk List)
  Stream<QuerySnapshot> getTransactions() {
    // Mengurutkan dari yang terbaru
    return _trxRef.orderBy('createdAt', descending: true).snapshots();
  }
}
