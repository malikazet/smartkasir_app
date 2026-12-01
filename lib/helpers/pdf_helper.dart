import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/transaksi.dart';

class PdfHelper {
  static final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String _formatTanggal(String tanggal) {
    try {
      return DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(tanggal));
    } catch (_) {
      return tanggal;
    }
  }

  static pw.Widget _barisNominal(
    String label,
    double nominal, {
    bool tebal = false,
  }) {
    final style = pw.TextStyle(
      fontSize: 9,
      fontWeight: tebal ? pw.FontWeight.bold : pw.FontWeight.normal,
    );

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: style),
          pw.Text(_currency.format(nominal), style: style),
        ],
      ),
    );
  }

  // LIVE TWEAK 3: Ekspor struk thermal ke PDF.
  static Future<void> cetakStruk({
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
  }) async {
    final pdf = pw.Document();

    final subtotal = details.fold<double>(
      0.0,
      (sum, item) => sum + item.subtotal,
    );

    final diskon = subtotal - transaksi.totalBelanja;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat(
          80 * PdfPageFormat.mm,
          200 * PdfPageFormat.mm,
        ),
        margin: const pw.EdgeInsets.all(10),
        build: (context) => [
          pw.Center(
            child: pw.Text(
              'SMARTKASIR',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Center(
            child: pw.Text(
              'Struk Pembayaran',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Divider(),
          pw.Text(
            'Faktur: ${transaksi.nomorFaktur}',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.Text(
            'Tanggal: ${_formatTanggal(transaksi.tanggalTransaksi)}',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.Text(
            'Kasir: ${transaksi.namaKaryawan ?? "Kasir"}',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.Text(
            'Pelanggan: ${transaksi.namaPelanggan ?? "Pelanggan Umum"}',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.Text(
            'Metode: ${transaksi.metodePembayaran}',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.Divider(),
          ...details.map(
            (item) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 4),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    item.namaProduk,
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        '${item.jumlahQty} x '
                        '${_currency.format(item.hargaSatuan)}',
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                      pw.Text(
                        _currency.format(item.subtotal),
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          pw.Divider(),
          _barisNominal('Subtotal', subtotal),
          if (diskon > 0.01) _barisNominal('Diskon Member 5%', -diskon),
          _barisNominal('Total Tagihan', transaksi.totalBelanja, tebal: true),
          _barisNominal('Uang Bayar', transaksi.nominalBayar),
          _barisNominal('Kembalian', transaksi.nominalKembali),
          pw.Divider(),
          pw.SizedBox(height: 8),
          pw.Center(
            child: pw.Text(
              'TERIMA KASIH',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Center(
            child: pw.Text(
              'Selamat berbelanja kembali!',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Center(
            child: pw.Text(
              'SmartKasir - D4 Bisnis Digital Poliban',
              style: const pw.TextStyle(fontSize: 7),
            ),
          ),
        ],
      ),
    );

    final bytes = await pdf.save();

    await Printing.layoutPdf(
      name: 'Struk-${transaksi.nomorFaktur}.pdf',
      format: PdfPageFormat(80 * PdfPageFormat.mm, 200 * PdfPageFormat.mm),
      onLayout: (_) async => bytes,
    );
  }

  // LIVE TWEAK 3: Ekspor laporan omzet harian.
  static Future<void> cetakLaporan({
    required Map<String, dynamic> ringkasan,
    required List<Transaksi> daftarTransaksi,
  }) async {
    final pdf = pw.Document();

    final sekarang = DateTime.now();

    final tanggal = DateFormat('dd/MM/yyyy').format(sekarang);

    final prefix = DateFormat('yyyy-MM-dd').format(sekarang);

    final transaksiHariIni = daftarTransaksi
        .where((trx) => trx.tanggalTransaksi.startsWith(prefix))
        .toList();

    final omzet = (ringkasan['total_omzet'] as num? ?? 0).toDouble();

    final totalTransaksi = (ringkasan['total_transaksi'] as num? ?? 0).toInt();

    final totalItem = (ringkasan['total_item_terjual'] as num? ?? 0).toInt();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(20),
            color: PdfColor.fromHex('#1E3A8A'),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'SMARTKASIR',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'Laporan Penjualan Harian',
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 14,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Tanggal: $tanggal',
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'RINGKASAN PENJUALAN',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          _barisNominal('Total Omzet', omzet, tebal: true),
          pw.Text('Jumlah Transaksi: $totalTransaksi faktur'),
          pw.SizedBox(height: 5),
          pw.Text('Produk Terjual: $totalItem pcs'),
          pw.SizedBox(height: 20),
          pw.Text(
            'DAFTAR TRANSAKSI',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: ['No', 'No Faktur', 'Pelanggan', 'Metode', 'Total'],
            data: List.generate(transaksiHariIni.length, (index) {
              final trx = transaksiHariIni[index];

              return [
                '${index + 1}',
                trx.nomorFaktur,
                trx.namaPelanggan ?? 'Umum',
                trx.metodePembayaran,
                _currency.format(trx.totalBelanja),
              ];
            }),
            headerDecoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#1E3A8A'),
            ),
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellPadding: const pw.EdgeInsets.all(7),
            cellAlignments: {
              0: pw.Alignment.center,
              4: pw.Alignment.centerRight,
            },
            oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
          ),
          pw.SizedBox(height: 20),
          pw.Divider(),
          _barisNominal('TOTAL PENJUALAN', omzet, tebal: true),
          pw.SizedBox(height: 30),
          pw.Center(
            child: pw.Text(
              'Dokumen dihasilkan otomatis oleh SmartKasir',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
          pw.Center(
            child: pw.Text(
              'Praktikum Minggu 14 - Pemrograman Mobile',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
          pw.Center(
            child: pw.Text(
              'D4 Bisnis Digital - Politeknik Negeri Banjarmasin',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
        ],
      ),
    );

    final bytes = await pdf.save();

    await Printing.layoutPdf(
      name: 'Laporan-Penjualan-$prefix.pdf',
      format: PdfPageFormat.a4,
      onLayout: (_) async => bytes,
    );
  }
}
