import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../helpers/pdf_helper.dart';
import '../models/transaksi.dart';

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() => _RiwayatTransaksiPageState();
}

class _RiwayatTransaksiPageState extends State<RiwayatTransaksiPage> {
  static const navy = Color(0xFF1E3A8A);

  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  late Future<List<Transaksi>> _transaksiFuture;

  late Future<Map<String, dynamic>> _omzetFuture;

  @override
  void initState() {
    super.initState();
    _muatDataRiwayat();
  }

  void _muatDataRiwayat() {
    setState(() {
      _transaksiFuture = DatabaseHelper.instance.getAllTransaksi();

      _omzetFuture = DatabaseHelper.instance.getRingkasanOmzetHariIni();
    });
  }

  Future<void> _refreshData() async {
    _muatDataRiwayat();

    await Future.wait([_transaksiFuture, _omzetFuture]);
  }

  String _formatTanggal(String tanggal) {
    try {
      return DateFormat('dd MMM yyyy, HH:mm').format(DateTime.parse(tanggal));
    } catch (_) {
      return tanggal;
    }
  }

  Widget _barisNominal(
    String label,
    double nominal, {
    bool tebal = false,
    Color? warna,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            _currency.format(nominal),
            style: TextStyle(
              color: warna,
              fontWeight: tebal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _tampilkanDetailTransaksi(Transaksi trx) async {
    try {
      final details = await DatabaseHelper.instance.getDetailTransaksi(trx.id!);

      if (!mounted) return;

      final subtotal = details.fold<double>(
        0.0,
        (sum, item) => sum + item.subtotal,
      );

      final diskon = subtotal - trx.totalBelanja;

      await showDialog<void>(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                const Icon(Icons.receipt_long, color: navy),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    trx.nomorFaktur,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Waktu: ${_formatTanggal(trx.tanggalTransaksi)}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  Text(
                    'Kasir: ${trx.namaKaryawan ?? "Kasir"}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    'Pelanggan: '
                    '${trx.namaPelanggan ?? "Pelanggan Umum"}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    'Metode: ${trx.metodePembayaran}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(height: 20),
                  const Text(
                    'Rincian Belanja:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  ...details.map((d) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.namaProduk,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  '${_currency.format(d.hargaSatuan)}'
                                  ' x ${d.jumlahQty}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _currency.format(d.subtotal),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const Divider(height: 20),

                  // Ringkasan pembayaran dan diskon member
                  _barisNominal('Subtotal', subtotal),

                  if (diskon > 0.01)
                    _barisNominal(
                      'Diskon Member 5%',
                      -diskon,
                      warna: Colors.green,
                    ),

                  _barisNominal(
                    'Total Tagihan',
                    trx.totalBelanja,
                    tebal: true,
                    warna: navy,
                  ),
                  _barisNominal('Nominal Bayar', trx.nominalBayar),
                  _barisNominal(
                    'Kembalian',
                    trx.nominalKembali,
                    warna: Colors.green,
                  ),
                ],
              ),
            ),
            actions: [
              OutlinedButton.icon(
                icon: const Icon(Icons.print_outlined),
                label: const Text('Cetak Struk PDF'),
                onPressed: () async {
                  try {
                    await PdfHelper.cetakStruk(
                      transaksi: trx,
                      details: details,
                    );
                  } catch (e) {
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                        content: Text('Gagal mencetak struk: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat detail transaksi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // LIVE TWEAK 3: Ekspor laporan omzet harian ke PDF.
  Future<void> _cetakLaporanPdf() async {
    try {
      final ringkasan = await DatabaseHelper.instance
          .getRingkasanOmzetHariIni();

      final daftarTransaksi = await DatabaseHelper.instance.getAllTransaksi();

      if (!mounted) return;

      await PdfHelper.cetakLaporan(
        ringkasan: ringkasan,
        daftarTransaksi: daftarTransaksi,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengekspor laporan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildRingkasanOmzet() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _omzetFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Text('Error: ${snapshot.error}');
        }

        final data = snapshot.data ?? {};

        final omzet = (data['total_omzet'] as num? ?? 0).toDouble();

        final transaksi = (data['total_transaksi'] as num? ?? 0).toInt();

        final item = (data['total_item_terjual'] as num? ?? 0).toInt();

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: navy,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: navy.withValues(alpha: 0.15),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Omzet Penjualan Hari Ini',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      DateFormat('dd MMMM yyyy').format(DateTime.now()),
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _currency.format(omzet),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 28,
                ),
              ),
              const Divider(color: Colors.white24, height: 28),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Transaksi',
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                        Text(
                          '$transaksi Faktur',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Produk Terjual',
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                        Text(
                          '$item Pcs',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKartuTransaksi(Transaksi trx) {
    final metode = trx.metodePembayaran;

    Color warnaMetode;

    switch (metode) {
      case 'QRIS':
        warnaMetode = Colors.blue;
        break;
      case 'TRANSFER':
        warnaMetode = Colors.orange;
        break;
      default:
        warnaMetode = Colors.green;
    }

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _tampilkanDetailTransaksi(trx),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: navy.withValues(alpha: 0.08),
                child: const Icon(Icons.point_of_sale, color: navy),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trx.nomorFaktur,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_formatTanggal(trx.tanggalTransaksi)}'
                      ' · ${trx.totalItem} Item',
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                    Text(
                      'Kasir: ${trx.namaKaryawan ?? "Kasir"}'
                      ' | Member: ${trx.namaPelanggan ?? "Umum"}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: warnaMetode.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      metode,
                      style: TextStyle(
                        color: warnaMetode,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _currency.format(trx.totalBelanja),
                    style: const TextStyle(
                      color: navy,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const Text(
                    'Lihat Detail >',
                    style: TextStyle(fontSize: 10, color: Colors.blue),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDaftarTransaksi() {
    return FutureBuilder<List<Transaksi>>(
      future: _transaksiFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Text('Error: ${snapshot.error}');
        }

        final transaksi = snapshot.data ?? [];

        if (transaksi.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(30),
            child: Center(
              child: Text(
                'Belum ada transaksi',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          );
        }

        return Column(
          children: transaksi.map((trx) {
            return _buildKartuTransaksi(trx);
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Riwayat Penjualan & Laporan'),
        centerTitle: true,
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _muatDataRiwayat,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildRingkasanOmzet(),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _cetakLaporanPdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Ekspor Laporan PDF'),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Daftar Faktur Transaksi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 12),
              _buildDaftarTransaksi(),
            ],
          ),
        ),
      ),
    );
  }
}
