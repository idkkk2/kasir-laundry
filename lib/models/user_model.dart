enum UserRole { masterAdmin, admin, none }

class UserModel {
  final String uid;
  final String email;
  final String name;
  final UserRole role;

  UserModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
  });

  // Factory untuk mengubah Data Mentah (Map) dari Firestore menjadi Object UserModel
  factory UserModel.fromFirestore(Map<String, dynamic> data, String uid) {
    // 1. Ambil Role dari Database
    // Default ke 'none' jika field role tidak ada
    final roleString = data['role'] ?? 'none';

    // 2. Konversi String (Database) ke Enum (Codingan)
    UserRole role;
    if (roleString == 'master_admin') {
      role = UserRole.masterAdmin;
    } else if (roleString == 'admin' || roleString == 'admin_kasir') {
      // Menangani 'admin' (sesuai screenshot Anda) atau 'admin_kasir'
      role = UserRole.admin;
    } else {
      role = UserRole.none;
    }

    return UserModel(
      uid: uid,
      email: data['email'] ?? '',

      // --- PERBAIKAN UTAMA DI SINI ---
      // Logikanya:
      // 1. Cek field 'name' (Inggris)
      // 2. Kalau gak ada, cek field 'nama' (Indonesia - jaga-jaga)
      // 3. Kalau gak ada juga, kasih STRING KOSONG ('')
      //    (Jangan kasih 'Admin', biar Dashboard tau kalau ini kosong)
      name: data['name'] ?? data['nama'] ?? '',

      role: role,
    );
  }
}
