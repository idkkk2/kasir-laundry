import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Tambahkan ini

class CustomerDetailScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  final String documentId;
  final bool isReadOnly;

  const CustomerDetailScreen({
    super.key,
    required this.data,
    required this.documentId,
    this.isReadOnly = false,
  });

  // --- HELPER: AMBIL IDENTITAS KASIR ---
  String _getCurrentUserEmailName() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null) {
      String name = user.email!.split('@')[0];
      return name.isNotEmpty
          ? "${name[0].toUpperCase()}${name.substring(1)} (${user.email})"
          : user.email!;
    }
    return "Unknown User";
  }

  // --- 1. FUNGSI EDIT DATA + CATAT LOG ---
  Future<void> _editCustomer(BuildContext context) async {
    // Data Lama (Sebelum Edit)
    final String oldName = data['name'] ?? '';
    final String oldPhone = data['phone'] ?? '';
    final String oldAddress = data['address'] ?? '';

    final nameController = TextEditingController(text: oldName);
    final phoneController = TextEditingController(text: oldPhone);
    final addressController = TextEditingController(text: oldAddress);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Edit Pelanggan"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: "Nama Lengkap",
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: "Nomor HP",
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: addressController,
                decoration: const InputDecoration(
                  labelText: "Alamat",
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                // 1. Cek Perubahan Data
                List<String> changes = [];
                if (nameController.text != oldName)
                  changes.add("Nama: '$oldName' -> '${nameController.text}'");
                if (phoneController.text != oldPhone)
                  changes.add("HP: '$oldPhone' -> '${phoneController.text}'");
                if (addressController.text != oldAddress)
                  changes.add("Alamat berubah");

                // Jika ada perubahan, update DB & Catat Log
                if (changes.isNotEmpty) {
                  try {
                    // A. Update Data Pelanggan
                    await FirebaseFirestore.instance
                        .collection('customers')
                        .doc(documentId)
                        .update({
                          'name': nameController.text,
                          'phone': phoneController.text,
                          'address': addressController.text,
                          'search_key': nameController.text.toLowerCase(),
                        });

                    // B. CATAT KE ACTIVITY LOG
                    await FirebaseFirestore.instance
                        .collection('activity_logs')
                        .add({
                          'action': 'UPDATE_CUSTOMER',
                          'actor_name':
                              _getCurrentUserEmailName(), // Siapa yang ubah
                          'actor_email':
                              FirebaseAuth.instance.currentUser?.email ?? '-',
                          'role': 'Kasir/Admin',
                          'target_doc': documentId, // ID Pelanggan
                          'reason': changes.join(
                            ", ",
                          ), // Detail perubahan (Nama lama -> baru)
                          'timestamp': FieldValue.serverTimestamp(),
                        });

                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "Data diperbarui & aktivitas tercatat!",
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                      Navigator.pop(
                        context,
                      ); // Tutup detail screen agar refresh
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text("Error: $e")));
                  }
                } else {
                  // Tidak ada perubahan
                  Navigator.pop(ctx);
                }
              }
            },
            child: const Text("Simpan", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- 2. FUNGSI HAPUS DATA (Hanya Master) ---
  Future<void> _deleteCustomer(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Pelanggan?"),
        content: const Text("Data ini akan dihapus permanen."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // Hapus data
      await FirebaseFirestore.instance
          .collection('customers')
          .doc(documentId)
          .delete();

      // CATAT LOG HAPUS PELANGGAN JUGA
      await FirebaseFirestore.instance.collection('activity_logs').add({
        'action': 'DELETE_CUSTOMER',
        'actor_name': _getCurrentUserEmailName(),
        'actor_email': FirebaseAuth.instance.currentUser?.email ?? '-',
        'reason': "Menghapus data pelanggan: ${data['name']}",
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Pelanggan dihapus.")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('customers')
          .doc(documentId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        if (!snapshot.hasData || !snapshot.data!.exists)
          return const Scaffold(
            body: Center(child: Text("Data tidak ditemukan")),
          );

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final int txCount = userData['transaction_count'] ?? 0;
        final bool isLoyal = txCount >= 5;
        final List<Color> cardGradient = isLoyal
            ? [const Color(0xFFD4AF37), const Color(0xFFFFD700)]
            : [Colors.blue.shade800, Colors.blue.shade400];

        return Scaffold(
          backgroundColor: Colors.grey[100],
          appBar: AppBar(
            title: const Text('Profil Pelanggan'),
            backgroundColor: isLoyal ? const Color(0xFFD4AF37) : Colors.blue,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                onPressed: () => _editCustomer(context),
                icon: const Icon(Icons.edit),
                tooltip: "Edit Data",
              ),
              if (isReadOnly)
                IconButton(
                  onPressed: () => _deleteCustomer(context),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: "Hapus Data",
                ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isLoyal ? const Color(0xFFD4AF37) : Colors.blue,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(30),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: cardGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 10,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isLoyal ? "GOLD MEMBER" : "NEW MEMBER",
                              style: const TextStyle(
                                color: Colors.white70,
                                letterSpacing: 2,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Icon(
                              isLoyal ? Icons.star : Icons.verified,
                              color: Colors.white70,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: Colors.white,
                              child: Text(
                                (userData['name'] ?? '?')[0].toUpperCase(),
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: isLoyal
                                      ? Colors.amber[800]
                                      : Colors.blue,
                                ),
                              ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    userData['name'] ?? '-',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    "${userData['code'] ?? '-'}",
                                    style: const TextStyle(
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        Text(
                          "Total Transaksi: $txCount",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      children: [
                        _buildTile(
                          Icons.phone,
                          "Nomor HP",
                          userData['phone'] ?? '-',
                        ),
                        const Divider(),
                        _buildTile(
                          Icons.location_on,
                          "Alamat",
                          userData['address'] ?? '-',
                        ),
                        const Divider(),
                        _buildTile(
                          Icons.calendar_today,
                          "Bergabung",
                          userData['created_at'] != null
                              ? (userData['created_at'] as Timestamp)
                                    .toDate()
                                    .toString()
                                    .split(' ')[0]
                              : '-',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTile(IconData icon, String title, String value) {
    return ListTile(
      leading: Icon(icon, color: Colors.blue),
      title: Text(
        title,
        style: const TextStyle(color: Colors.grey, fontSize: 12),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
    );
  }
}
