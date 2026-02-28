// File: lib/transaction_page.dart

import 'package:flutter/material.dart';
import '../mock_data.dart'; // Import data model dan list global

class TransactionPage extends StatefulWidget {
  const TransactionPage({super.key});

  @override
  State<TransactionPage> createState() => _TransactionPageState();
}

class _TransactionPageState extends State<TransactionPage> {
  final TextEditingController _customerCtrl = TextEditingController();
  final TextEditingController _weightCtrl = TextEditingController();

  String? _selectedService;
  double totalPrice = 0;

  final List<Map<String, dynamic>> _serviceList = [
    {"name": "Cuci Kering", "price": 7000},
    {"name": "Cuci Setrika", "price": 10000},
    {"name": "Setrika Saja", "price": 6000},
    {"name": "Express (6 Jam)", "price": 15000},
  ];

  final Color primaryColor = Colors.blue.shade700;

  @override
  void initState() {
    super.initState();
    // Listener untuk menghitung total setiap kali input berat berubah
    _weightCtrl.addListener(calculateTotal);
  }

  @override
  void dispose() {
    // Penting: Dispose controller
    _customerCtrl.dispose();
    _weightCtrl.removeListener(calculateTotal);
    _weightCtrl.dispose();
    super.dispose();
  }

  // Helper untuk memformat rupiah
  String formatRupiah(double amount) {
    final String fixedString = amount.toStringAsFixed(0);
    final String formatted = fixedString.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
    return "Rp $formatted";
  }

  // --- HITUNG TOTAL ---
  void calculateTotal() {
    if (_selectedService == null || _weightCtrl.text.isEmpty) {
      if (totalPrice != 0) {
        setState(() {
          totalPrice = 0;
        });
      }
      return;
    }

    final service = _serviceList.firstWhere(
      (item) => item["name"] == _selectedService,
      orElse: () => {"price": 0.0},
    );

    double servicePrice = (service["price"] as num).toDouble();

    // Mengganti koma dengan titik dan mencoba parse input berat
    double weight =
        double.tryParse(_weightCtrl.text.replaceAll(',', '.')) ?? 0.0;

    if (weight > 0) {
      double newTotal = servicePrice * weight;
      if (totalPrice != newTotal) {
        setState(() {
          totalPrice = newTotal;
        });
      }
    } else {
      if (totalPrice != 0) {
        setState(() {
          totalPrice = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Input Transaksi Laundry"),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nama Pelanggan
            const Text(
              "Nama Pelanggan",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _customerCtrl,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: "Contoh: Budi Setiawan",
              ),
            ),

            const SizedBox(height: 20),

            // Pilih Layanan
            const Text(
              "Pilih Layanan",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(border: OutlineInputBorder()),

              initialValue: _selectedService,

              items: _serviceList.map((item) {
                // Casting eksplisit untuk mencegah error tipe
                final String serviceName = item["name"] as String;
                final double price = (item["price"] as num).toDouble();

                return DropdownMenuItem<String>(
                  value: serviceName,
                  child: Text("$serviceName - ${formatRupiah(price)}/kg"),
                );
              }).toList(),

              onChanged: (String? value) {
                setState(() {
                  _selectedService = value;
                });
                calculateTotal();
              },
            ),

            const SizedBox(height: 20),

            // Berat Cucian (kg)
            const Text(
              "Berat Cucian (kg)",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _weightCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: "Masukkan berat contoh: 3.5",
                suffixText: "kg",
              ),
            ),

            const SizedBox(height: 20),

            // Total Harga
            const Text(
              "Total Harga",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: primaryColor),
                color: primaryColor.withOpacity(0.05),
              ),
              child: Text(
                formatRupiah(totalPrice),
                style: TextStyle(
                  fontSize: 22,
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Tombol Simpan
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  final double? weight = double.tryParse(
                    _weightCtrl.text.replaceAll(',', '.'),
                  );

                  // Validasi Input
                  if (_customerCtrl.text.trim().isEmpty ||
                      _selectedService == null ||
                      weight == null ||
                      weight <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          "Semua field harus diisi dan Berat harus lebih dari 0!",
                        ),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  // --- LOGIKA SIMPAN DATA SIMULASI KE LIST GLOBAL ---
                  final newTransaction = TransactionModel(
                    customerName: _customerCtrl.text.trim(),
                    serviceName: _selectedService!,
                    weight: weight,
                    total: totalPrice,
                    date: DateTime.now(),
                  );

                  transactionpage.add(newTransaction);
                  //   mockTransactions.add(newTransaction);
                  // ----------------------------------------------------

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Transaksi berhasil disimpan!"),
                      backgroundColor: Colors.green,
                    ),
                  );

                  // Kembali ke halaman sebelumnya
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.save),
                label: const Text(
                  "Simpan Transaksi",
                  style: TextStyle(fontSize: 18),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
