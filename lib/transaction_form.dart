import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'services.dart';

class TransactionFormPage extends StatefulWidget {
  final String? docId; // Jika null = Mode Tambah, Jika ada = Mode Edit
  final Map<String, dynamic>? initialData; // Data awal jika edit

  const TransactionFormPage({super.key, this.docId, this.initialData});

  @override
  State<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends State<TransactionFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _customerCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final TransactionService _service = TransactionService();

  String? _selectedService;
  String? _selectedStatus;
  double _totalPrice = 0;
  bool _isLoading = false;

  final List<Map<String, dynamic>> _serviceList = [
    {"name": "Cuci Kering", "price": 7000},
    {"name": "Cuci Setrika", "price": 10000},
    {"name": "Setrika Saja", "price": 6000},
    {"name": "Express (6 Jam)", "price": 15000},
  ];

  final List<String> _statusList = ["Proses", "Selesai", "Diambil"];

  @override
  void initState() {
    super.initState();
    // Jika Mode Edit, isi form dengan data lama
    if (widget.docId != null && widget.initialData != null) {
      _customerCtrl.text = widget.initialData!['customerName'];
      _weightCtrl.text = widget.initialData!['weight'].toString();
      _selectedService = widget.initialData!['serviceName'];
      _selectedStatus = widget.initialData!['status'];
      _totalPrice = (widget.initialData!['totalPrice'] as num).toDouble();
    } else {
      _selectedStatus = "Proses"; // Default status baru
    }

    _weightCtrl.addListener(_calculateTotal);
  }

  void _calculateTotal() {
    if (_selectedService == null || _weightCtrl.text.isEmpty) return;

    final service = _serviceList.firstWhere(
      (item) => item["name"] == _selectedService,
      orElse: () => {"price": 0},
    );

    double pricePerKg = (service["price"] as num).toDouble();
    double weight = double.tryParse(_weightCtrl.text.replaceAll(',', '.')) ?? 0;

    setState(() {
      _totalPrice = pricePerKg * weight;
    });
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate() || _selectedService == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Lengkapi semua data!")));
      return;
    }

    setState(() => _isLoading = true);
    try {
      double weight = double.parse(_weightCtrl.text.replaceAll(',', '.'));

      if (widget.docId == null) {
        // --- MODE TAMBAH BARU ---
        await _service.addTransaction(
          customerName: _customerCtrl.text,
          serviceName: _selectedService!,
          weight: weight,
          totalPrice: _totalPrice,
        );
      } else {
        // --- MODE EDIT ---
        await _service.updateTransaction(
          docId: widget.docId!,
          customerName: _customerCtrl.text,
          serviceName: _selectedService!,
          weight: weight,
          totalPrice: _totalPrice,
          status: _selectedStatus!,
        );
      }

      if (mounted) {
        Navigator.pop(context); // Kembali ke dashboard
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Data berhasil disimpan!")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final isEditMode = widget.docId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditMode ? "Edit Transaksi" : "Tambah Transaksi"),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _customerCtrl,
                decoration: const InputDecoration(
                  labelText: "Nama Pelanggan",
                  border: OutlineInputBorder(),
                ),
                validator: (val) => val!.isEmpty ? "Wajib diisi" : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedService,
                decoration: const InputDecoration(
                  labelText: "Layanan",
                  border: OutlineInputBorder(),
                ),
                items: _serviceList.map((item) {
                  return DropdownMenuItem<String>(
                    value: item["name"],
                    child: Text(
                      "${item["name"]} (${currencyFormatter.format(item["price"])})",
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() => _selectedService = val);
                  _calculateTotal();
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _weightCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: "Berat (Kg)",
                  border: OutlineInputBorder(),
                ),
                validator: (val) => val!.isEmpty ? "Wajib diisi" : null,
              ),
              const SizedBox(height: 16),

              // Status Dropdown (Hanya muncul saat Edit)
              if (isEditMode) ...[
                DropdownButtonFormField<String>(
                  value: _selectedStatus,
                  decoration: const InputDecoration(
                    labelText: "Status Laundry",
                    border: OutlineInputBorder(),
                  ),
                  items: _statusList
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedStatus = val),
                ),
                const SizedBox(height: 16),
              ],

              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Total Estimasi:",
                        style: TextStyle(fontSize: 16),
                      ),
                      Text(
                        currencyFormatter.format(_totalPrice),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveTransaction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    isEditMode ? "UPDATE TRANSAKSI" : "SIMPAN TRANSAKSI",
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
