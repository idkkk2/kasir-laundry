// Definisi model data transaksi
class TransactionModel {
  final String customerName;
  final String serviceName;
  final double weight;
  final double total;
  final DateTime date;

  TransactionModel({
    required this.customerName,
    required this.serviceName,
    required this.weight,
    required this.total,
    required this.date,
  });
}

// Global List untuk menyimpan semua transaksi
List<TransactionModel> transactionpage = [];
