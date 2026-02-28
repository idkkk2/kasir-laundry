import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class PdfService {
  static String formatRupiah(num number) {
    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(number);
  }

  static String formatDate(DateTime date) {
    return DateFormat('dd/MM/yy HH:mm').format(date);
  }

  static Future<void> generateStruk({
    required String transactionId,
    required String customerName,
    required List<Map<String, dynamic>> items,
    required int total,
    required int pay,
    required int change,
    String cashierName = "Kasir", // TAMBAHAN: Default "Kasir" jika kosong
  }) async {
    final pdf = pw.Document();

    // Ukuran Kertas 58mm (Thermal Printer)
    final PdfPageFormat roll58 = PdfPageFormat(
      58 * PdfPageFormat.mm,
      double.infinity,
      marginAll: 2 * PdfPageFormat.mm,
    );

    // Font Styles
    final pw.TextStyle fontBold = pw.TextStyle(
      fontSize: 8,
      fontWeight: pw.FontWeight.bold,
    );
    final pw.TextStyle fontRegular = pw.TextStyle(fontSize: 8);
    final pw.TextStyle fontSmall = pw.TextStyle(fontSize: 6);

    pdf.addPage(
      pw.Page(
        pageFormat: roll58,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              // ==========================================
              // 1. HEADER TOKO
              // ==========================================
              pw.Text("LAUNDRY KITA", style: fontBold.copyWith(fontSize: 10)),
              pw.Text("Jl. Mawar No. 123, Jakarta", style: fontSmall),
              pw.Text("WA: 0812-3456-7890", style: fontSmall),
              pw.SizedBox(height: 5),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),

              // ==========================================
              // 2. INFO TRANSAKSI (No, Tgl, Kasir)
              // ==========================================
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    "No: ${transactionId.substring(0, 6)}",
                    style: fontRegular,
                  ),
                  pw.Text(formatDate(DateTime.now()), style: fontRegular),
                ],
              ),
              pw.SizedBox(height: 2),

              // BARIS PENTING: Menampilkan Nama Kasir
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    "Kasir: $cashierName",
                    style: fontRegular,
                  ), // <--- INI DIA
                  pw.Text("Plg: $customerName", style: fontRegular),
                ],
              ),

              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),

              // ==========================================
              // 3. ITEM BELANJA
              // ==========================================
              ...items.map((item) {
                return pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 1),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          "${item['qty']}${item['unit']} x ${item['name']}",
                          style: fontRegular,
                        ),
                      ),
                      pw.Text(
                        formatRupiah(item['price'] * item['qty']),
                        style: fontRegular,
                      ),
                    ],
                  ),
                );
              }).toList(),

              pw.SizedBox(height: 5),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),

              // ==========================================
              // 4. TOTAL & PEMBAYARAN
              // ==========================================
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("TOTAL", style: fontBold),
                  pw.Text(formatRupiah(total), style: fontBold),
                ],
              ),
              pw.SizedBox(height: 2),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("Tunai", style: fontRegular),
                  pw.Text(formatRupiah(pay), style: fontRegular),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("Kembali", style: fontRegular),
                  pw.Text(formatRupiah(change), style: fontRegular),
                ],
              ),

              pw.SizedBox(height: 10),
              pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: 0.5),

              // ==========================================
              // 5. FOOTER
              // ==========================================
              pw.Text("TERIMA KASIH", style: fontBold),
              pw.Text("Barang >30 hari tidak diambil", style: fontSmall),
              pw.Text("bukan tanggung jawab kami.", style: fontSmall),
              pw.SizedBox(height: 10),
            ],
          );
        },
      ),
    );

    // Cetak / Preview PDF
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Struk_${transactionId.substring(0, 5)}',
    );
  }
}
