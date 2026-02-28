import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class TransactionDetailScreen extends StatefulWidget {
  final String docId; // ID unik dari Firestore
  final Map<String, dynamic> data; // Data transaksi awal

  const TransactionDetailScreen({
    super.key,
    required this.docId,
    required this.data,
  });

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late String _currentStatus;

  // Variabel lokal untuk menampung data yang bisa diedit (agar tampilan terupdate real-time)
  late double _displayTotalAmount;
  late double _displayWeight;

  bool _isLoading = false;

  final List<String> _statusOptions = ['Diproses', 'Siap Ambil', 'Selesai'];

  @override
  void initState() {
    super.initState();
    // Inisialisasi data dari widget yang dikirim
    _currentStatus = widget.data['status'] ?? 'Diterima';
    _displayTotalAmount =
        (widget.data['total_amount'] as num?)?.toDouble() ?? 0.0;
    _displayWeight = (widget.data['weight_kg'] as num?)?.toDouble() ?? 0.0;
  }

  // Helper Format Rupiah
  String _formatCurrency(double amount) {
    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  // Helper Format Tanggal
  String _formatDate(Timestamp timestamp) {
    return DateFormat('dd MMMM yyyy, HH:mm').format(timestamp.toDate());
  }

  // ==========================================
  // 1. FITUR UPDATE STATUS (YANG SUDAH ADA)
  // ==========================================
  Future<void> _updateStatus() async {
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('transaksi')
          .doc(widget.docId)
          .update({'status': _currentStatus});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Status berhasil diperbarui!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ==========================================
  // 2. FITUR HAPUS (DELETE)
  // ==========================================
  Future<void> _deleteTransaction() async {
    // Tampilkan Dialog Konfirmasi
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Hapus Transaksi?'),
            content: const Text(
              'Data ini akan dihapus permanen dan tidak bisa dikembalikan.',
            ),
            actions: [
              TextButton(
                child: const Text('Batal'),
                onPressed: () => Navigator.pop(context, false), // Return false
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text(
                  'Hapus',
                  style: TextStyle(color: Colors.white),
                ),
                onPressed: () => Navigator.pop(context, true), // Return true
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return; // Jika batal, stop di sini

    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('transaksi')
          .doc(widget.docId)
          .delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaksi berhasil dihapus.'),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.pop(context); // Kembali ke List Screen
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  // ==========================================
  // 3. FITUR EDIT DATA (UPDATE)
  // ==========================================
  Future<void> _showEditDialog() async {
    final weightController = TextEditingController(
      text: _displayWeight.toString(),
    );
    final amountController = TextEditingController(
      text: _displayTotalAmount.toStringAsFixed(0),
    );

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Data Transaksi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: weightController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Berat (Kg)',
                suffixText: 'Kg',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Total Harga (Rp)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            child: const Text('Batal'),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            child: const Text('Simpan'),
            onPressed: () async {
              // Validasi input sederhana
              final newWeight =
                  double.tryParse(weightController.text) ?? _displayWeight;
              final newAmount =
                  double.tryParse(amountController.text) ?? _displayTotalAmount;

              try {
                // Update ke Firebase
                await FirebaseFirestore.instance
                    .collection('transaksi')
                    .doc(widget.docId)
                    .update({
                      'weight_kg': newWeight,
                      'total_amount': newAmount,
                    });

                // Update tampilan lokal agar langsung berubah tanpa refresh
                setState(() {
                  _displayWeight = newWeight;
                  _displayTotalAmount = newAmount;
                });

                if (mounted) Navigator.pop(context); // Tutup dialog

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Data berhasil diubah!'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Gagal update: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data; // Data asli (statis)

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          // TOMBOL EDIT
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Data',
            onPressed: _isLoading ? null : _showEditDialog,
          ),
          // TOMBOL HAPUS
          IconButton(
            icon: const Icon(Icons.delete),
            tooltip: 'Hapus Transaksi',
            onPressed: _isLoading ? null : _deleteTransaction,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- KARTU INFORMASI UTAMA ---
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Icon(
                      Icons.local_laundry_service,
                      size: 50,
                      color: Colors.blue,
                    ),
                    const SizedBox(height: 10),
                    // Menampilkan data lokal (_displayTotalAmount) agar berubah saat diedit
                    Text(
                      _formatCurrency(_displayTotalAmount),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${data['service_name'] ?? '-'} | $_displayWeight Kg', // Pakai _displayWeight
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // --- DATA PELANGGAN ---
            const Text(
              "Informasi Pelanggan",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person),
              title: const Text("Nama"),
              subtitle: Text(data['customer_name'] ?? '-'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.phone),
              title: const Text("No. HP"),
              subtitle: Text(data['customer_phone'] ?? '-'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.access_time),
              title: const Text("Tanggal Masuk"),
              subtitle: Text(_formatDate(data['transaction_date'])),
            ),

            const SizedBox(height: 20),

            // --- UBAH STATUS ---
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Update Status Cucian",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _currentStatus,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    items: _statusOptions.map((String status) {
                      return DropdownMenuItem<String>(
                        value: status,
                        child: Text(status),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        setState(() {
                          _currentStatus = newValue;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 15),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _updateStatus,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text("SIMPAN STATUS"),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
