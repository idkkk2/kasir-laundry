import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

// --- IMPORT SERVICE PDF ---
// Pastikan path ini sesuai dengan struktur folder Anda
import '../../ui/master_admin/services/pdf_service.dart';

class TransactionInputScreen extends StatefulWidget {
  const TransactionInputScreen({super.key});

  @override
  State<TransactionInputScreen> createState() => _TransactionInputScreenState();
}

class _TransactionInputScreenState extends State<TransactionInputScreen> {
  // --- STATE VARIABLES ---
  Map<String, dynamic>? _selectedCustomer;
  List<Map<String, dynamic>> _cart = [];

  // --- HELPER FUNCTIONS ---
  String formatRupiah(num number) {
    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(number);
  }

  IconData _getIconForUnit(String unit) {
    String u = unit.toLowerCase();
    if (u == 'kg') return Icons.scale;
    if (u == 'mtr') return Icons.straighten;
    return Icons.checkroom;
  }

  int get _grandTotal {
    int total = 0;
    for (var item in _cart) {
      total += (item['price'] as int) * (item['qty'] as int);
    }
    return total;
  }

  String _getCurrentUserEmailName() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.email != null) {
      String name = user.email!.split('@')[0];
      if (name.isNotEmpty) {
        return name[0].toUpperCase() + name.substring(1);
      }
      return name;
    }
    return "Kasir";
  }

  // ==========================================
  // FITUR 1: TAMBAH PELANGGAN BARU
  // ==========================================
  Future<void> _showAddCustomerDialog() async {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController phoneController = TextEditingController();
    final TextEditingController addressController = TextEditingController();
    bool isLoading = false;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              title: const Text("Pelanggan Baru"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: "Nama Lengkap",
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: "Nomor HP/WA",
                        prefixIcon: Icon(Icons.phone),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: addressController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: "Alamat",
                        prefixIcon: Icon(Icons.location_on),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Batal"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                  ),
                  onPressed: isLoading
                      ? null
                      : () async {
                          if (nameController.text.isEmpty) return;
                          setState(() => isLoading = true);
                          try {
                            String code =
                                "PLG-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}";
                            DocumentReference ref = await FirebaseFirestore
                                .instance
                                .collection('customers')
                                .add({
                                  'name': nameController.text,
                                  'phone': phoneController.text,
                                  'address': addressController.text.isEmpty
                                      ? '-'
                                      : addressController.text,
                                  'code': code,
                                  'search_key': nameController.text
                                      .toLowerCase(),
                                  'transaction_count': 0,
                                  'created_at': Timestamp.now(),
                                });

                            if (mounted) {
                              this.setState(() {
                                _selectedCustomer = {
                                  'id': ref.id,
                                  'name': nameController.text,
                                  'phone': phoneController.text,
                                  'address': addressController.text.isEmpty
                                      ? '-'
                                      : addressController.text,
                                  'code': code,
                                  'transaction_count': 0,
                                };
                              });
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    "Pelanggan berhasil ditambahkan!",
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          } catch (e) {
                            setState(() => isLoading = false);
                          }
                        },
                  child: const Text(
                    "Simpan & Pilih",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==========================================
  // FITUR 2: CARI PELANGGAN
  // ==========================================
  void _showCustomerSearch() {
    String searchQuery = "";
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateSearch) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              title: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Pilih Pelanggan"),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _showAddCustomerDialog();
                        },
                        icon: const Icon(Icons.person_add, size: 18),
                        label: const Text("Baru"),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: "Cari nama...",
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (val) =>
                        setStateSearch(() => searchQuery = val.toLowerCase()),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 300,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('customers')
                      .orderBy('name')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData)
                      return const Center(child: CircularProgressIndicator());

                    final allDocs = snapshot.data!.docs;
                    final filteredDocs = allDocs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return (data['name'] ?? '')
                          .toString()
                          .toLowerCase()
                          .contains(searchQuery);
                    }).toList();

                    if (filteredDocs.isEmpty)
                      return const Center(child: Text("Tidak ditemukan"));

                    return ListView.separated(
                      separatorBuilder: (c, i) => const Divider(),
                      itemCount: filteredDocs.length,
                      itemBuilder: (context, index) {
                        final data =
                            filteredDocs[index].data() as Map<String, dynamic>;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(
                              0xFF1E3A8A,
                            ).withOpacity(0.1),
                            child: Text(
                              (data['name'] ?? '?')[0].toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E3A8A),
                              ),
                            ),
                          ),
                          title: Text(
                            data['name'] ?? '-',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(data['phone'] ?? '-'),
                          onTap: () {
                            this.setState(() {
                              _selectedCustomer = data;
                              _selectedCustomer!['id'] = filteredDocs[index].id;
                            });
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ==========================================
  // FITUR 3: INPUT ITEM KE KERANJANG
  // ==========================================
  void _addToCart(Map<String, dynamic> serviceData) {
    TextEditingController qtyController = TextEditingController();
    int price = (serviceData['price'] as num).toInt();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          top: 25,
          left: 25,
          right: 25,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _getIconForUnit(serviceData['unit'] ?? ''),
                  color: const Color(0xFF1E3A8A),
                ),
                const SizedBox(width: 10),
                Text(
                  "Input ${serviceData['name']}",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: qtyController,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                labelText: "Jumlah / Berat",
                suffixText: serviceData['unit'],
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                ),
                onPressed: () {
                  if (qtyController.text.isNotEmpty) {
                    setState(() {
                      _cart.add({
                        'name': serviceData['name'],
                        'price': price,
                        'unit': serviceData['unit'],
                        'qty': int.parse(qtyController.text),
                      });
                    });
                    Navigator.pop(ctx);
                  }
                },
                child: const Text(
                  "TAMBAH",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // FITUR 4: PEMBAYARAN DIALOG
  // ==========================================
  void _showPaymentDialog() {
    if (_selectedCustomer == null || _cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Data belum lengkap!"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    TextEditingController payController = TextEditingController();
    int change = 0 - _grandTotal;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Pembayaran"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Total Tagihan",
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  Text(
                    formatRupiah(_grandTotal),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: payController,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: "Uang Diterima (Rp)",
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (val) {
                      int pay = int.tryParse(val.replaceAll('.', '')) ?? 0;
                      setDialogState(() => change = pay - _grandTotal);
                    },
                  ),
                  const SizedBox(height: 15),
                  Text(
                    "Kembali: ${formatRupiah(change)}",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: change < 0 ? Colors.red : Colors.green,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Batal"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                  ),
                  onPressed: change >= 0
                      ? () {
                          Navigator.pop(context);
                          int payAmount =
                              int.tryParse(
                                payController.text.replaceAll('.', ''),
                              ) ??
                              0;
                          // PANGGIL FUNGSI SIMPAN
                          _saveTransaction(payAmount, change);
                        }
                      : null,
                  child: const Text(
                    "BAYAR",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ==========================================
  // FITUR 5: FUNGSI SIMPAN TRANSAKSI (YANG HILANG SEBELUMNYA)
  // ==========================================
  Future<void> _saveTransaction(int payAmount, int changeAmount) async {
    try {
      String cashierName = _getCurrentUserEmailName();

      DocumentReference ref = await FirebaseFirestore.instance
          .collection('transaksi')
          .add({
            'customer_id': _selectedCustomer!['id'],
            'customer_name': _selectedCustomer!['name'],

            // --- PENTING: SIMPAN DETAIL PELANGGAN ---
            // Ini agar di Log Aktivitas muncul data lengkap
            'customer_phone': _selectedCustomer!['phone'] ?? '-',
            'customer_address': _selectedCustomer!['address'] ?? '-',

            // ----------------------------------------
            'items': _cart,
            'total_price': _grandTotal,
            'pay_amount': payAmount,
            'change_amount': changeAmount,
            'status': 'Proses',
            'payment_status': 'Lunas',
            'cashier_name': cashierName,
            'created_at': Timestamp.now(),
            'is_deleted': false, // Status awal tidak terhapus
          });

      // Update counter transaksi pelanggan
      final customerRef = FirebaseFirestore.instance
          .collection('customers')
          .doc(_selectedCustomer!['id']);

      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snapshot = await tx.get(customerRef);
        if (snapshot.exists) {
          int current =
              (snapshot.data() as Map<String, dynamic>)['transaction_count'] ??
              0;
          tx.update(customerRef, {'transaction_count': current + 1});
        }
      });

      // Tampilkan Dialog Sukses / Cetak Struk
      if (mounted) _showReceiptDialog(ref.id, payAmount, changeAmount);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Gagal menyimpan transaksi: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // DIALOG STRUK SETELAH BAYAR
  void _showReceiptDialog(String trxId, int pay, int change) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 60),
              const SizedBox(height: 10),
              const Text(
                "Transaksi Berhasil!",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const Divider(thickness: 2),

              // TOMBOL CETAK PDF
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    String cashierName = _getCurrentUserEmailName();
                    await PdfService.generateStruk(
                      transactionId: trxId,
                      customerName: _selectedCustomer!['name'],
                      items: _cart,
                      total: _grandTotal,
                      pay: pay,
                      change: change,
                      cashierName: cashierName,
                    );
                  },
                  icon: const Icon(Icons.print),
                  label: const Text("CETAK / SHARE PDF"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // TOMBOL SELESAI
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    // Reset cart dan customer setelah transaksi selesai
                    setState(() {
                      _cart.clear();
                      _selectedCustomer = null;
                    });
                    Navigator.pop(ctx); // Tutup dialog
                    Navigator.pop(context); // Kembali ke dashboard
                  },
                  child: const Text("SELESAI"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Input Transaksi"),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // HEADER & PILIH PELANGGAN
          Padding(
            padding: const EdgeInsets.all(20),
            child: InkWell(
              onTap: _showCustomerSearch,
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person, color: Color(0xFF1E3A8A)),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedCustomer == null
                                ? "Pilih Pelanggan"
                                : _selectedCustomer!['name'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          if (_selectedCustomer != null)
                            Text(
                              "${_selectedCustomer!['code']} • ${_selectedCustomer!['phone']}",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, color: Colors.grey),
                  ],
                ),
              ),
            ),
          ),

          // GRID LAYANAN (SERVICES)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('services')
                  .orderBy('name')
                  .snapshots(),
              builder: (ctx, snap) {
                if (!snap.hasData)
                  return const Center(child: CircularProgressIndicator());
                final services = snap.data!.docs;
                return GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: services.length,
                  itemBuilder: (ctx, i) {
                    final item = services[i].data() as Map<String, dynamic>;
                    return Card(
                      child: InkWell(
                        onTap: () => _addToCart(item),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E3A8A).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _getIconForUnit(item['unit'] ?? ''),
                                color: const Color(0xFF1E3A8A),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              item['name'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(formatRupiah(item['price'] ?? 0)),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // FOOTER TOTAL & TOMBOL BAYAR
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Total Tagihan"),
                    Text(
                      formatRupiah(_grandTotal),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                  ],
                ),
                ElevatedButton(
                  onPressed: _showPaymentDialog,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E3A8A),
                  ),
                  child: const Text(
                    "BAYAR",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
