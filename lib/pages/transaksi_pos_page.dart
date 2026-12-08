import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/database_helper.dart';
import '../helpers/pdf_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/produk.dart';
import '../models/pelanggan.dart';
import '../models/cart_item.dart';
import '../models/transaksi.dart';

class TransaksiPosPage extends StatefulWidget {
  const TransaksiPosPage({super.key});

  @override
  State<TransaksiPosPage> createState() => _TransaksiPosPageState();
}

class _TransaksiPosPageState extends State<TransaksiPosPage> {
  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static const navy = Color(0xFF1E3A8A);

  int _activeCashierId = 1;
  String _activeCashierName = 'Ahmad Kasir';

  List<Pelanggan> _daftarPelanggan = [];
  Pelanggan? _pelangganTerpilih;

  int _kategoriTerpilih = 0;

  final List<String> _kategoriList = ['Semua', 'Makanan', 'Minuman', 'Snack'];

  final _searchController = TextEditingController();
  String _keywordPencarian = '';

  late Future<List<Produk>> _produkFuture;

  final Map<int, CartItem> _cart = {};

  bool _sedangMenyimpan = false;

  int get _totalItemCart =>
      _cart.values.fold(0, (sum, item) => sum + item.kuantiti);

  double get _subtotalCart =>
      _cart.values.fold(0.0, (sum, item) => sum + item.subtotal);

  double get _diskonMember =>
      _pelangganTerpilih == null ? 0.0 : (_subtotalCart * 0.05).roundToDouble();

  double get _totalBelanjaCart => _subtotalCart - _diskonMember;

  @override
  void initState() {
    super.initState();
    _produkFuture = DatabaseHelper.instance.getAllProduk();
    _muatSesiKasirDanPelanggan();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _muatSesiKasirDanPelanggan() async {
    final prefs = await SharedPreferences.getInstance();

    final pelangganList = await DatabaseHelper.instance.getAllPelanggan();

    if (!mounted) return;

    setState(() {
      _activeCashierId = prefs.getInt('id_kasir_aktif') ?? 1;

      _activeCashierName = prefs.getString('nama_kasir_aktif') ?? 'Ahmad Kasir';

      _daftarPelanggan = pelangganList;
    });
  }

  void _muatKatalogProduk() {
    setState(() {
      if (_keywordPencarian.isNotEmpty) {
        _produkFuture = DatabaseHelper.instance.searchProduk(_keywordPencarian);
      } else {
        _produkFuture = DatabaseHelper.instance.getProdukByKategori(
          _kategoriList[_kategoriTerpilih],
        );
      }
    });
  }

  void _pesan(String pesan, Color warna) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        backgroundColor: warna,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _tambahKeCart(Produk produk) {
    if (_sedangMenyimpan) return;

    if (produk.stok <= 0) {
      _pesan('Stok ${produk.nama} habis!', Colors.red.shade700);
      return;
    }

    setState(() {
      if (_cart.containsKey(produk.id)) {
        final item = _cart[produk.id]!;

        if (!item.tambahKuantiti()) {
          _pesan(
            'Maksimal kuantiti ${produk.nama} '
            'mencapai sisa stok (${produk.stok})',
            Colors.orange.shade800,
          );
        }
      } else {
        _cart[produk.id!] = CartItem(produk: produk, kuantiti: 1);
      }
    });
  }

  void _kurangiDariCart(int idProduk) {
    setState(() {
      final item = _cart[idProduk];

      if (item == null) return;

      if (item.kuantiti > 1) {
        item.kurangiKuantiti();
      } else {
        _cart.remove(idProduk);
      }
    });
  }

  void _hapusItemCart(int idProduk) {
    setState(() {
      _cart.remove(idProduk);
    });
  }

  void _resetCart() {
    setState(() {
      _cart.clear();
      _pelangganTerpilih = null;
    });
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

  Widget _infoDiskonMember() {
    return _barisNominal(
      'Diskon member 5%',
      -_diskonMember,
      warna: Colors.green.shade700,
    );
  }

  // LIVE TWEAK 2: Indikator stok normal, menipis, dan habis.
  Widget _buildBadgeStok(Produk produk) {
    final bool stokHabis = produk.stok <= 0;

    final bool stokMenipis = produk.stok > 0 && produk.stok < 5;

    final Color warnaTeks = stokHabis
        ? Colors.red.shade700
        : stokMenipis
        ? Colors.orange.shade900
        : Colors.green.shade700;

    final Color warnaLatar = stokHabis
        ? Colors.red.shade50
        : stokMenipis
        ? Colors.orange.shade100
        : Colors.green.shade50;

    final IconData ikon = stokHabis
        ? Icons.cancel_outlined
        : stokMenipis
        ? Icons.warning_amber_rounded
        : Icons.inventory_2_outlined;

    final String label = stokHabis
        ? 'Stok Habis'
        : stokMenipis
        ? 'Stok Menipis: ${produk.stok}'
        : 'Stok: ${produk.stok}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: warnaLatar,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 12, color: warnaTeks),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: warnaTeks,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _konfirmasiReset() async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kosongkan Keranjang?'),
        content: const Text('Seluruh barang belanjaan akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );

    if (hasil == true && mounted) {
      _resetCart();
    }
  }

  Widget _buildInfoKasir() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.white,
      child: Row(
        children: [
          const CircleAvatar(child: Icon(Icons.badge_outlined)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kasir Bertugas:',
                  style: TextStyle(fontSize: 10, color: Colors.grey),
                ),
                Text(
                  _activeCashierName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<Pelanggan?>(
                  value: _pelangganTerpilih,
                  isExpanded: true,
                  hint: const Text(
                    'Pelanggan Umum',
                    style: TextStyle(fontSize: 12),
                  ),
                  items: [
                    const DropdownMenuItem<Pelanggan?>(
                      value: null,
                      child: Text(
                        'Pelanggan Umum',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    ..._daftarPelanggan.map(
                      (p) => DropdownMenuItem<Pelanggan?>(
                        value: p,
                        child: Text(
                          '${p.namaPelanggan} (Diskon 5%)',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                  onChanged: _sedangMenyimpan
                      ? null
                      : (val) {
                          setState(() {
                            _pelangganTerpilih = val;
                          });
                        },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPencarian() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Cari barang atau scan SKU...',
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          suffixIcon: _keywordPencarian.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _keywordPencarian = '';
                    _muatKatalogProduk();
                  },
                ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onChanged: (value) {
          _keywordPencarian = value;
          _muatKatalogProduk();
        },
      ),
    );
  }

  Widget _buildKategori() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: List.generate(_kategoriList.length, (index) {
          final selected = index == _kategoriTerpilih;

          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(
                _kategoriList[index],
                style: TextStyle(
                  color: selected ? Colors.white : Colors.black87,
                  fontSize: 12,
                ),
              ),
              selected: selected,
              selectedColor: navy,
              onSelected: (_) {
                _kategoriTerpilih = index;
                _muatKatalogProduk();
              },
            ),
          );
        }),
      ),
    );
  }

  Widget _buildProduk(Produk produk) {
    final qty = _cart[produk.id]?.kuantiti ?? 0;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _tambahKeCart(produk),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: qty > 0 ? navy : Colors.grey.shade200,
            width: qty > 0 ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 3,
                    ),
                    color: Colors.blue.shade50,
                    child: Text(
                      produk.kategori,
                      style: const TextStyle(color: navy, fontSize: 10),
                    ),
                  ),
                ),
                if (qty > 0)
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: navy,
                    child: Text(
                      '$qty',
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              produk.nama,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            Text(
              _currency.format(produk.hargaJual),
              style: const TextStyle(color: navy, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),

            // Badge peringatan stok Live Tweak 2.
            _buildBadgeStok(produk),
          ],
        ),
      ),
    );
  }

  Widget _buildKatalog() {
    return Expanded(
      child: FutureBuilder<List<Produk>>(
        future: _produkFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final produk = snapshot.data ?? [];

          if (produk.isEmpty) {
            return const Center(child: Text('Produk tidak ditemukan'));
          }

          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.3,
            ),
            itemCount: produk.length,
            itemBuilder: (context, index) {
              return _buildProduk(produk[index]);
            },
          );
        },
      ),
    );
  }

  Widget _buildRingkasanCart() {
    if (_cart.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.white,
      child: Column(
        children: [
          if (_diskonMember > 0) ...[
            _barisNominal('Subtotal', _subtotalCart),
            _infoDiskonMember(),
            const Divider(),
          ],
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _tampilkanKeranjang,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$_totalItemCart item dipilih',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        _currency.format(_totalBelanjaCart),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                ),
                onPressed: _sedangMenyimpan ? null : _tampilkanPembayaran,
                icon: const Icon(Icons.shopping_cart_checkout),
                label: const Text('Bayar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _tampilkanKeranjang() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final items = _cart.values.toList();

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Keranjang Belanja',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: ListView(
                        shrinkWrap: true,
                        children: items.map((item) {
                          final id = item.produk.id!;

                          return ListTile(
                            title: Text(item.produk.nama),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_currency.format(item.subtotal)),
                                Row(
                                  children: [
                                    IconButton(
                                      onPressed: () {
                                        _kurangiDariCart(id);
                                        setModalState(() {});
                                      },
                                      icon: const Icon(
                                        Icons.remove_circle_outline,
                                      ),
                                    ),
                                    Text('${item.kuantiti}'),
                                    IconButton(
                                      onPressed: () {
                                        _tambahKeCart(item.produk);
                                        setModalState(() {});
                                      },
                                      icon: const Icon(
                                        Icons.add_circle_outline,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () {
                                _hapusItemCart(id);
                                setModalState(() {});
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const Divider(),
                    _barisNominal('Subtotal', _subtotalCart),
                    if (_diskonMember > 0) _infoDiskonMember(),
                    _barisNominal(
                      'Total Belanja',
                      _totalBelanjaCart,
                      tebal: true,
                      warna: navy,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: items.isEmpty
                            ? null
                            : () {
                                Navigator.pop(ctx);
                                _tampilkanPembayaran();
                              },
                        child: const Text('Lanjut Pembayaran'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _tampilkanPembayaran() async {
    if (_cart.isEmpty || _sedangMenyimpan) return;

    String metodePembayaran = 'TUNAI';

    double nominalBayar = 0;

    final bayarController = TextEditingController();

    final hasil = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final kembali = nominalBayar - _totalBelanjaCart;

            final isLunas = nominalBayar.isFinite && kembali >= 0;

            return AlertDialog(
              title: const Text('Pembayaran Transaksi'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _barisNominal('Subtotal', _subtotalCart),
                          if (_diskonMember > 0) _infoDiskonMember(),
                          const Divider(),
                          const Text('Total Pembayaran:'),
                          Text(
                            _currency.format(_totalBelanjaCart),
                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          Text(
                            'Pelanggan: '
                            '${_pelangganTerpilih?.namaPelanggan ?? "Pelanggan Umum"}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 5,
                      children: ['TUNAI', 'QRIS', 'TRANSFER'].map((metode) {
                        return ChoiceChip(
                          label: Text(
                            metode,
                            style: const TextStyle(fontSize: 11),
                          ),
                          selected: metodePembayaran == metode,
                          onSelected: (selected) {
                            if (!selected) return;

                            setDialogState(() {
                              metodePembayaran = metode;

                              if (metode != 'TUNAI') {
                                nominalBayar = _totalBelanjaCart;

                                bayarController.text = nominalBayar
                                    .toStringAsFixed(0);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: bayarController,
                      keyboardType: TextInputType.number,
                      readOnly: metodePembayaran != 'TUNAI',
                      decoration: const InputDecoration(
                        labelText: 'Nominal Uang Diterima',
                        prefixText: 'Rp ',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) {
                        setDialogState(() {
                          nominalBayar = double.tryParse(val) ?? 0;
                        });
                      },
                    ),
                    if (metodePembayaran == 'TUNAI') ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 5,
                        children: [
                          ActionChip(
                            label: const Text('Uang Pas'),
                            onPressed: () {
                              setDialogState(() {
                                nominalBayar = _totalBelanjaCart;

                                bayarController.text = nominalBayar
                                    .toStringAsFixed(0);
                              });
                            },
                          ),
                          ...[
                            20000,
                            50000,
                            100000,
                          ].where((n) => n >= _totalBelanjaCart).map((nom) {
                            return ActionChip(
                              label: Text(_currency.format(nom)),
                              onPressed: () {
                                setDialogState(() {
                                  nominalBayar = nom.toDouble();

                                  bayarController.text = nom.toString();
                                });
                              },
                            );
                          }),
                        ],
                      ),
                    ],
                    const Divider(height: 24),
                    _barisNominal(
                      isLunas ? 'Uang Kembalian' : 'Kekurangan',
                      kembali.abs(),
                      tebal: true,
                      warna: isLunas ? Colors.green : Colors.red,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isLunas ? () => Navigator.pop(ctx, true) : null,
                  child: const Text('Selesaikan Transaksi'),
                ),
              ],
            );
          },
        );
      },
    );

    bayarController.dispose();

    if (hasil == true && mounted) {
      await _eksekusiSimpanTransaksi(
        nominalBayar,
        nominalBayar - _totalBelanjaCart,
        metodePembayaran,
      );
    }
  }

  Future<void> _eksekusiSimpanTransaksi(
    double nominalBayar,
    double kembali,
    String metode,
  ) async {
    if (_sedangMenyimpan || _cart.isEmpty) return;

    setState(() {
      _sedangMenyimpan = true;
    });

    try {
      final nomorFaktur = await DatabaseHelper.instance.generateNomorFaktur();

      final now = DateTime.now();

      final subtotal = _subtotalCart;
      final diskon = _diskonMember;
      final total = _totalBelanjaCart;

      final namaPelanggan =
          _pelangganTerpilih?.namaPelanggan ?? 'Pelanggan Umum';

      final trx = Transaksi(
        nomorFaktur: nomorFaktur,
        tanggalTransaksi: now.toIso8601String(),
        idKaryawan: _activeCashierId,
        idPelanggan: _pelangganTerpilih?.id,
        totalItem: _totalItemCart,
        totalBelanja: total,
        nominalBayar: nominalBayar,
        nominalKembali: kembali,
        metodePembayaran: metode,
        statusTransaksi: 'SELESAI',
        namaKaryawan: _activeCashierName,
        namaPelanggan: namaPelanggan,
      );

      final details = _cart.values.map((item) {
        return DetailTransaksi(
          idTransaksi: 0,
          idProduk: item.produk.id!,
          namaProduk: item.produk.nama,
          hargaSatuan: item.produk.hargaJual,
          jumlahQty: item.kuantiti,
          subtotal: item.subtotal,
        );
      }).toList();

      await DatabaseHelper.instance.simpanTransaksi(trx, details);

      if (!mounted) return;

      _resetCart();
      _muatKatalogProduk();

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 28),
              SizedBox(width: 8),
              Expanded(child: Text('Transaksi Berhasil!')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No Faktur: $nomorFaktur',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'Waktu: '
                  '${DateFormat('dd/MM/yyyy HH:mm').format(now)}',
                ),
                Text('Kasir: $_activeCashierName'),
                Text('Pelanggan: $namaPelanggan'),
                Text('Metode: $metode'),
                const Divider(),
                _barisNominal('Subtotal', subtotal),
                if (diskon > 0)
                  _barisNominal(
                    'Diskon Member 5%',
                    -diskon,
                    warna: Colors.green,
                  ),
                _barisNominal('Total Belanja', total, tebal: true, warna: navy),
                _barisNominal('Uang Bayar', nominalBayar),
                _barisNominal(
                  'Uang Kembali',
                  kembali,
                  tebal: true,
                  warna: Colors.green,
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton.icon(
              icon: const Icon(Icons.receipt_long),
              label: const Text('Struk Thermal 58mm'),
              onPressed: () async {
                try {
                  await ThermalReceiptHelper.showThermalPreviewDialog(
                    ctx,
                    transaksi: trx,
                    details: details,
                  );
                } catch (e) {
                  if (!ctx.mounted) return;
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text('Gagal membuka struk thermal: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.print_outlined),
              label: const Text('Cetak Struk PDF'),
              onPressed: () async {
                try {
                  await PdfHelper.cetakStruk(transaksi: trx, details: details);
                } catch (e) {
                  if (!ctx.mounted) return;
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text('Gagal mencetak PDF: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: navy,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Transaksi Baru'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        _pesan('Gagal menyimpan transaksi: $e', Colors.red);
      }
    } finally {
      if (mounted) {
        setState(() {
          _sedangMenyimpan = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Transaksi Kasir POS'),
        centerTitle: true,
        backgroundColor: navy,
        foregroundColor: Colors.white,
        actions: [
          if (_cart.isNotEmpty && !_sedangMenyimpan)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Kosongkan Keranjang',
              onPressed: _konfirmasiReset,
            ),
        ],
      ),
      body: Column(
        children: [
          _buildInfoKasir(),
          if (_pelangganTerpilih != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              color: Colors.green.shade50,
              child: const Text(
                'Member CRM - Diskon otomatis 5%',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          _buildPencarian(),
          _buildKategori(),
          _buildKatalog(),
          if (_sedangMenyimpan) const LinearProgressIndicator(),
          _buildRingkasanCart(),
        ],
      ),
    );
  }
}
