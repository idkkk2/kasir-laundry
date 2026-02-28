import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class ActivityLogScreen extends StatelessWidget {
  const ActivityLogScreen({super.key});

  // --- Helper Warna & Icon ---
  Color _getActionColor(String action) {
    if (action.contains('DELETE') || action.contains('VOID')) return Colors.red;
    if (action.contains('CREATE')) return Colors.green;
    if (action.contains('UPDATE')) return Colors.orange;
    return Colors.blue;
  }

  IconData _getActionIcon(String action) {
    if (action.contains('DELETE')) return Icons.delete_forever_rounded;
    if (action.contains('CREATE')) return Icons.add_circle_outline;
    if (action.contains('UPDATE')) return Icons.edit_note;
    return Icons.info_outline;
  }

  // ==========================================
  // FITUR: POPUP DETAIL TRANSAKSI (SMART FETCH)
  // ==========================================
  void _showDeletedTransactionDetail(BuildContext context, String docId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          builder: (_, controller) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('transaksi')
                    .doc(docId)
                    .get(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || !snapshot.data!.exists) {
                    return const Center(
                      child: Text("Data transaksi tidak ditemukan"),
                    );
                  }

                  final data = snapshot.data!.data() as Map<String, dynamic>;
                  final items = (data['items'] as List?) ?? [];
                  final total = data['total_price'] ?? 0;
                  final deleteReason = data['delete_reason'] ?? '-';

                  String cName = data['customer_name'] ?? '-';
                  String cPhone = data['customer_phone'] ?? '-';
                  String cAddress = data['customer_address'] ?? '-';
                  String cId = data['customer_id'] ?? '';

                  // Smart Fetch fallback
                  if ((cPhone == '-' || cAddress == '-') && cId.isNotEmpty) {
                    return FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance
                          .collection('customers')
                          .doc(cId)
                          .get(),
                      builder: (context, custSnap) {
                        if (custSnap.hasData && custSnap.data!.exists) {
                          final cData =
                              custSnap.data!.data() as Map<String, dynamic>;
                          cPhone = cData['phone'] ?? cPhone;
                          cAddress = cData['address'] ?? cAddress;
                        }
                        return _buildDetailContent(
                          controller,
                          docId,
                          cName,
                          cPhone,
                          cAddress,
                          deleteReason,
                          items,
                          total,
                        );
                      },
                    );
                  }

                  return _buildDetailContent(
                    controller,
                    docId,
                    cName,
                    cPhone,
                    cAddress,
                    deleteReason,
                    items,
                    total,
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDetailContent(
    ScrollController controller,
    String docId,
    String name,
    String phone,
    String address,
    String reason,
    List items,
    num total,
  ) {
    return ListView(
      controller: controller,
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          "Detail Transaksi Terhapus",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const Divider(),
        _detailRow("ID Transaksi", docId),
        const SizedBox(height: 10),
        const Text(
          "Identitas Pelanggan",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
        ),
        _detailRow("Nama", name, isBold: true),
        _detailRow("No. HP", phone),
        _detailRow("Alamat", address),
        const Divider(),
        const Text(
          "Info Penghapusan",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
        ),
        _detailRow("Alasan", reason, isRed: true, isBold: true),
        const Divider(),
        const Text(
          "Detail Item Laundry",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        ...items.map(
          (item) => ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              item['name'],
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            trailing: Text(
              "${item['qty']} x ${NumberFormat.currency(locale: 'id', symbol: '', decimalDigits: 0).format(item['price'])}",
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Total Transaksi",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                NumberFormat.currency(
                  locale: 'id',
                  symbol: 'Rp ',
                  decimalDigits: 0,
                ).format(total),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _detailRow(
    String label,
    String value, {
    bool isRed = false,
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: isRed ? Colors.red : Colors.black87,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100], // Background Abu Muda
      body: Column(
        children: [
          // --- HEADER CUSTOM (MIRIP MANAJEMEN STAF) ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 50, 20, 30),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF1E3A8A),
                  Color(0xFF3B82F6),
                ], // Warna Biru Tema
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: Row(
              children: [
                InkWell(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                const SizedBox(width: 15),
                const Text(
                  "Log Aktivitas & Audit",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          // --- LIST LOG AKTIVITAS ---
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('activity_logs')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history, size: 80, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        Text(
                          "Belum ada aktivitas tercatat",
                          style: TextStyle(color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(20), // Padding List
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final data =
                        snapshot.data!.docs[index].data()
                            as Map<String, dynamic>;

                    final action = data['action'] ?? 'UNKNOWN';
                    final actorName = data['actor_name'] ?? 'Unknown';
                    // Email bisa disembunyikan jika nama sudah cukup panjang
                    final actorEmail = data['actor_email'] ?? '-';
                    final reason = data['reason'] ?? '-';
                    final targetDoc = data['target_doc'] ?? '';
                    final ts = data['timestamp'] as Timestamp?;
                    final date = ts != null
                        ? DateFormat('dd MMM yyyy, HH:mm').format(ts.toDate())
                        : '-';
                    final color = _getActionColor(action);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 15),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(
                          15,
                        ), // Rounded Corner
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header Kartu
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  _getActionIcon(action),
                                  color: color,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "$actorName ($actorEmail)",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      action,
                                      style: TextStyle(
                                        color: color,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                date,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Body Kartu (Abu-abu Muda)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Catatan / Perubahan:",
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "\"$reason\"",
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),

                                if (action.contains('DELETE') &&
                                    targetDoc.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: InkWell(
                                      onTap: () =>
                                          _showDeletedTransactionDetail(
                                            context,
                                            targetDoc,
                                          ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.visibility_outlined,
                                            size: 14,
                                            color: Colors.blue[700],
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            "Lihat Detail",
                                            style: TextStyle(
                                              color: Colors.blue[700],
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
