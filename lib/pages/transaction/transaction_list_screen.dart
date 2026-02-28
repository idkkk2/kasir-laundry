import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../models/user_model.dart';
import 'transaction_input_screen.dart';
// import 'customer_history_screen.dart'; // Pastikan import ini ada jika file sudah dibuat

class TransactionListScreen extends StatefulWidget {
  final UserModel user;
  final String? initialStatus;
  final bool isReadOnly;
  final VoidCallback? onBack;

  const TransactionListScreen({
    super.key,
    required this.user,
    this.initialStatus,
    this.isReadOnly = false,
    this.onBack,
  });

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  String _searchQuery = "";

  // --- WARNA TEMA ---
  final Color _primaryDark = const Color(0xFF1E3A8A);
  final Color _primaryLight = const Color(0xFF3B82F6);

  String _formatCurrency(num amount) {
    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  String _formatDate(Timestamp timestamp) {
    return DateFormat('dd MMM, HH:mm').format(timestamp.toDate());
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Proses':
        return Colors.orange;
      case 'Siap Ambil':
        return Colors.purple;
      case 'Selesai':
        return Colors.green;
      case 'Batal':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // --- LOGIKA HAPUS (Dengan Activity Log) ---
  Future<void> _deleteTransaction(String docId) async {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Hapus Transaksi?"),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Wajib isi alasan penghapusan:",
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: reasonController,
                decoration: InputDecoration(
                  labelText: "Alasan",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Harus diisi' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      WriteBatch batch = FirebaseFirestore.instance.batch();
      DocumentReference transRef = FirebaseFirestore.instance
          .collection('transaksi')
          .doc(docId);

      batch.update(transRef, {
        'is_deleted': true,
        'deleted_at': FieldValue.serverTimestamp(),
        'deleted_by': widget.user.email,
        'delete_reason': reasonController.text.trim(),
      });

      DocumentReference logRef = FirebaseFirestore.instance
          .collection('activity_logs')
          .doc();
      batch.set(logRef, {
        'action': 'DELETE_TRANSACTION',
        'actor_name': widget.user.name,
        'actor_email': widget.user.email,
        'role': 'Kasir/Admin',
        'target_doc': docId,
        'reason': reasonController.text.trim(),
        'timestamp': FieldValue.serverTimestamp(),
      });

      await batch.commit();
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Transaksi dihapus.")));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Gagal: $e")));
    }
  }

  // --- LOGIKA UPDATE STATUS (Dengan Activity Log) ---
  void _showStatusDialog(String docId, String currentStatus) {
    String selectedStatus = currentStatus;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Update Status Laundry"),
        content: StatefulBuilder(
          builder: (context, setState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildRadioOption(
                  "Proses",
                  selectedStatus,
                  (val) => setState(() => selectedStatus = val),
                ),
                _buildRadioOption(
                  "Siap Ambil",
                  selectedStatus,
                  (val) => setState(() => selectedStatus = val),
                ),
                _buildRadioOption(
                  "Selesai",
                  selectedStatus,
                  (val) => setState(() => selectedStatus = val),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              if (selectedStatus == currentStatus) {
                Navigator.pop(ctx);
                return;
              }

              try {
                WriteBatch batch = FirebaseFirestore.instance.batch();
                DocumentReference transRef = FirebaseFirestore.instance
                    .collection('transaksi')
                    .doc(docId);
                batch.update(transRef, {'status': selectedStatus});

                DocumentReference logRef = FirebaseFirestore.instance
                    .collection('activity_logs')
                    .doc();
                batch.set(logRef, {
                  'action': 'UPDATE_STATUS',
                  'actor_name': widget.user.name,
                  'actor_email': widget.user.email,
                  'role': 'Kasir/Admin',
                  'target_doc': docId,
                  'reason': "Status: '$currentStatus' -> '$selectedStatus'",
                  'timestamp': FieldValue.serverTimestamp(),
                });

                await batch.commit();

                if (mounted) {
                  Navigator.pop(ctx);
                  // Navigator.pop(context); // Optional: Tutup bottom sheet jika masih terbuka
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Status diperbarui: $selectedStatus"),
                    ),
                  );
                }
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text("Gagal: $e")));
              }
            },
            child: const Text("Simpan", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildRadioOption(
    String value,
    String groupValue,
    Function(String) onChanged,
  ) {
    return RadioListTile<String>(
      title: Text(value),
      value: value,
      groupValue: groupValue,
      onChanged: (val) => onChanged(val!),
      activeColor: _primaryDark,
      contentPadding: EdgeInsets.zero,
    );
  }

  // --- MENU OPSI ---
  void _showOptions(BuildContext context, DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    // final String customerId = data['customer_id'] ?? '';
    // final String customerName = data['customer_name'] ?? 'Pelanggan';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 25),

              _buildOptionItem(
                icon: Icons.sync,
                color: Colors.blue,
                title: "Update Status",
                subtitle: "Ubah status laundry",
                onTap: () {
                  Navigator.pop(ctx);
                  _showStatusDialog(doc.id, data['status'] ?? 'Proses');
                },
              ),

              const SizedBox(height: 15),

              // _buildOptionItem(
              //   icon: Icons.history, color: Colors.purple,
              //   title: "Riwayat Pelanggan",
              //   subtitle: "Lihat pesanan sebelumnya",
              //   onTap: () {
              //     Navigator.pop(ctx);
              //     Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerHistoryScreen(customerId: customerId, customerName: customerName)));
              //   }
              // ),

              // const SizedBox(height: 15),
              _buildOptionItem(
                icon: Icons.delete_outline,
                color: Colors.red,
                title: "Hapus Transaksi",
                subtitle: "Data akan dihapus permanen",
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteTransaction(doc.id);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOptionItem({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Column(
        children: [
          // ================= HEADER CUSTOM =================
          Container(
            padding: const EdgeInsets.only(
              top: 50,
              left: 20,
              right: 20,
              bottom: 25,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_primaryDark, _primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Baris Atas: Back Button & Judul
                Row(
                  children: [
                    InkWell(
                      onTap: () {
                        if (widget.onBack != null) {
                          widget.onBack!();
                        } else {
                          if (Navigator.canPop(context)) Navigator.pop(context);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    const Text(
                      "Riwayat Transaksi",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Search Bar (Menyatu dalam Header)
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Cari nama pelanggan...',
                      prefixIcon: Icon(Icons.search, color: Colors.grey),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 15,
                      ),
                    ),
                    onChanged: (value) =>
                        setState(() => _searchQuery = value.toLowerCase()),
                  ),
                ),
              ],
            ),
          ),

          // ================= LIST TRANSAKSI =================
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('transaksi')
                  .orderBy('created_at', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData)
                  return const Center(child: CircularProgressIndicator());

                final docs = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  if (data['is_deleted'] == true) return false;
                  return (data['customer_name'] ?? '')
                      .toString()
                      .toLowerCase()
                      .contains(_searchQuery);
                }).toList();

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 60,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "Belum ada transaksi",
                          style: TextStyle(color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 15),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;

                    final String customerName =
                        data['customer_name'] ?? 'Pelanggan';
                    final Timestamp createdAt =
                        data['created_at'] ?? Timestamp.now();
                    final String status = data['status'] ?? 'Proses';
                    final int totalPrice = data['total_price'] ?? 0;
                    final List items = (data['items'] as List?) ?? [];

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: widget.isReadOnly
                              ? null
                              : () => _showOptions(context, doc),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Header Kartu: Tanggal & Status
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.calendar_today,
                                          size: 14,
                                          color: Colors.grey[500],
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          _formatDate(createdAt),
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getStatusColor(
                                          status,
                                        ).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: _getStatusColor(
                                            status,
                                          ).withOpacity(0.2),
                                        ),
                                      ),
                                      child: Text(
                                        status.toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: _getStatusColor(status),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Divider(height: 1),
                                const SizedBox(height: 12),

                                // Info Pelanggan
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: Colors.blue.shade50,
                                      child: Text(
                                        customerName[0].toUpperCase(),
                                        style: TextStyle(
                                          color: _primaryDark,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        customerName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 15),

                                // Daftar Item (Full List)
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[50],
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.grey[200]!,
                                    ),
                                  ),
                                  child: Column(
                                    children: items.map((item) {
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 4,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                "• ${item['name']}",
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: Colors.grey[800],
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text(
                                              "${item['qty']} ${item['unit']}",
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),

                                const SizedBox(height: 15),

                                // Total Harga
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    const Text(
                                      "Total: ",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      _formatCurrency(totalPrice),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 18,
                                        color: _primaryDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      // FAB (Hanya jika bukan ReadOnly)
      floatingActionButton: widget.isReadOnly
          ? null
          : Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [_primaryDark, _primaryLight]),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _primaryLight.withOpacity(0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: FloatingActionButton(
                backgroundColor: Colors.transparent,
                elevation: 0,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TransactionInputScreen(),
                  ),
                ),
                child: const Icon(Icons.add, color: Colors.white),
              ),
            ),
    );
  }
}
