import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/produk.dart';
import '../helpers/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';

class FormProdukPage extends StatefulWidget {
  final Produk? produk;

  const FormProdukPage({super.key, this.produk});

  @override
  State<FormProdukPage> createState() => _FormProdukPageState();
}

class _FormProdukPageState extends State<FormProdukPage> {
  final _formKey = GlobalKey<FormState>();

  static const navy = Color(0xFF1E3A8A);

  final _kodeController = TextEditingController();
  final _namaController = TextEditingController();
  final _hargaBeliController = TextEditingController();
  final _hargaJualController = TextEditingController();
  final _stokController = TextEditingController();
  final _diskonController = TextEditingController(text: '0');

  String _kategoriTerpilih = 'Makanan';

  final List<String> _kategoriList = [
    'Makanan',
    'Minuman',
    'Snack',
    'Lainnya',
    'Dessert',
  ];

  bool _sedangMenyimpan = false;
  bool _sedangMemilihFoto = false;

  // MINGGU 15: Kamera dan galeri foto produk
  final ImagePicker _imagePicker = ImagePicker();

  String _gambarUrl = '';

  bool get _isEditMode => widget.produk != null;

  @override
  void initState() {
    super.initState();

    if (_isEditMode) {
      final p = widget.produk!;

      _kodeController.text = p.kodeProduk;
      _namaController.text = p.nama;

      _kategoriTerpilih = _kategoriList.contains(p.kategori)
          ? p.kategori
          : 'Makanan';

      _hargaBeliController.text = p.hargaBeli.toInt().toString();

      _hargaJualController.text = p.hargaJual.toInt().toString();

      _stokController.text = p.stok.toString();

      _diskonController.text = p.diskonPersen.toString();

      // Memuat foto lama ketika mengedit produk
      _gambarUrl = p.gambarUrl;
    } else {
      _kodeController.text =
          'PRD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    }
  }

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _hargaBeliController.dispose();
    _hargaJualController.dispose();
    _stokController.dispose();
    _diskonController.dispose();

    super.dispose();
  }

  // MINGGU 15: Mengambil gambar dari kamera atau galeri
  Future<void> _pilihFotoProduk(ImageSource source) async {
    if (_sedangMemilihFoto || _sedangMenyimpan) {
      return;
    }

    setState(() {
      _sedangMemilihFoto = true;
    });

    try {
      final XFile? foto = await _imagePicker.pickImage(
        source: source,
        maxWidth: 480,
        maxHeight: 480,
        imageQuality: 75,
      );

      if (foto == null) return;

      final bytes = await foto.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('File gambar kosong.');
      }

      final String base64Image = base64Encode(bytes);

      final namaFile = foto.name.toLowerCase();

      String mimeType = foto.mimeType ?? 'image/jpeg';

      if (namaFile.endsWith('.png')) {
        mimeType = 'image/png';
      } else if (namaFile.endsWith('.webp')) {
        mimeType = 'image/webp';
      } else if (namaFile.endsWith('.gif')) {
        mimeType = 'image/gif';
      }

      if (!mounted) return;

      setState(() {
        _gambarUrl = 'data:$mimeType;base64,$base64Image';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto produk berhasil dipilih!'),
          backgroundColor: navy,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sedangMemilihFoto = false;
        });
      }
    }
  }

  // MINGGU 15: Menghapus foto produk
  void _hapusFotoProduk() {
    setState(() {
      _gambarUrl = '';
    });
  }

  // MINGGU 15: Tampilan preview kamera dan galeri
  Widget _buildFotoProduk() {
    final bool adaFoto = _gambarUrl.isNotEmpty;

    final bool tombolAktif = !_sedangMemilihFoto && !_sedangMenyimpan;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.image_outlined, color: navy, size: 22),
              SizedBox(width: 8),
              Text(
                'Foto Produk',
                style: TextStyle(
                  color: navy,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          const Text(
            'Ambil foto menggunakan kamera atau pilih dari galeri.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),

          const SizedBox(height: 14),

          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: _sedangMemilihFoto
                      ? const Center(
                          child: CircularProgressIndicator(color: navy),
                        )
                      : adaFoto
                      ? ThermalReceiptHelper.buildProductImage(
                          _gambarUrl,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.contain,
                        )
                      : const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 54,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Belum ada foto produk',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),

              if (adaFoto && tombolAktif)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Colors.red,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Hapus Foto',
                      onPressed: _hapusFotoProduk,
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: tombolAktif
                      ? () => _pilihFotoProduk(ImageSource.camera)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: const Text('Kamera'),
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: OutlinedButton.icon(
                  onPressed: tombolAktif
                      ? () => _pilihFotoProduk(ImageSource.gallery)
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: navy,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: navy),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Galeri'),
                ),
              ),
            ],
          ),

          if (adaFoto) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green.shade700,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _gambarUrl.startsWith('data:image')
                        ? 'Foto lokal siap disimpan ke SQLite (Base64).'
                        : 'Foto produk dari URL internet.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.green.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // Menyimpan data produk ke SQLite
  Future<void> _simpanKeDatabase() async {
    if (_sedangMenyimpan || _sedangMemilihFoto) {
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _sedangMenyimpan = true;
    });

    try {
      final double beli = double.parse(_hargaBeliController.text.trim());

      final double jual = double.parse(_hargaJualController.text.trim());

      final int stok = int.parse(_stokController.text.trim());

      final int diskon = int.tryParse(_diskonController.text.trim()) ?? 0;

      final produkData = Produk(
        id: _isEditMode ? widget.produk!.id : null,
        kodeProduk: _kodeController.text.trim(),
        nama: _namaController.text.trim(),
        kategori: _kategoriTerpilih,
        hargaBeli: beli,
        hargaJual: jual,
        stok: stok,

        // MINGGU 15: Menyimpan foto URL atau Base64
        gambarUrl: _gambarUrl,

        diskonPersen: diskon,
      );

      if (_isEditMode) {
        await DatabaseHelper.instance.updateProduk(produkData);
      } else {
        await DatabaseHelper.instance.insertProduk(produkData);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? 'Data produk "${produkData.nama}" berhasil diperbarui!'
                : 'Produk "${produkData.nama}" berhasil disimpan ke SQLite!',
          ),
          backgroundColor: navy,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sedangMenyimpan = false;
        });
      }
    }
  }

  InputDecoration _dekorasiInput(
    String label,
    IconData icon, {
    Color? fillColor,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      filled: true,
      fillColor: fillColor ?? Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),

      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Data Produk' : 'Tambah Produk Baru'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isEditMode ? Icons.edit_note : Icons.playlist_add_check,
                      color: navy,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isEditMode
                            ? 'Anda sedang mengedit produk: ${widget.produk!.nama}'
                            : 'Pastikan harga jual kasir lebih besar dari harga beli modal toko.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: navy,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // MINGGU 15: Integrasi foto produk
              _buildFotoProduk(),

              const SizedBox(height: 20),

              TextFormField(
                controller: _kodeController,
                readOnly: _isEditMode,
                decoration: _dekorasiInput(
                  'Kode SKU Produk',
                  Icons.qr_code,
                  fillColor: _isEditMode ? Colors.grey.shade100 : Colors.white,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Kode wajib diisi';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _namaController,
                decoration: _dekorasiInput(
                  'Nama Produk Barang',
                  Icons.shopping_bag_outlined,
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Nama barang tidak boleh kosong';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _kategoriTerpilih,
                decoration: _dekorasiInput(
                  'Kelompok Kategori',
                  Icons.category_outlined,
                ),
                items: _kategoriList.map((kat) {
                  return DropdownMenuItem(value: kat, child: Text(kat));
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _kategoriTerpilih = val;
                    });
                  }
                },
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _hargaBeliController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _dekorasiInput(
                        'Harga Modal (Rp)',
                        Icons.monetization_on_outlined,
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return 'Wajib diisi';
                        }

                        final beli = double.tryParse(val);

                        if (beli == null || beli <= 0) {
                          return 'Harus > 0';
                        }

                        return null;
                      },
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: TextFormField(
                      controller: _hargaJualController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _dekorasiInput(
                        'Harga Jual (Rp)',
                        Icons.price_check,
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return 'Wajib diisi';
                        }

                        final jual = double.tryParse(val) ?? 0;

                        final beli =
                            double.tryParse(_hargaBeliController.text) ?? 0;

                        if (jual <= 0) {
                          return 'Harus > 0';
                        }

                        if (jual <= beli) {
                          return 'Harus > Modal';
                        }

                        return null;
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stokController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _dekorasiInput(
                        'Stok Fisik',
                        Icons.inventory_2_outlined,
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return 'Stok wajib diisi';
                        }

                        final stok = int.tryParse(val);

                        if (stok == null || stok < 0) {
                          return 'Stok tidak valid';
                        }

                        return null;
                      },
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: TextFormField(
                      controller: _diskonController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _dekorasiInput(
                        'Diskon (%)',
                        Icons.discount_outlined,
                      ),
                      validator: (val) {
                        final d = int.tryParse(val ?? '0') ?? 0;

                        // Mempertahankan Live Tweak sebelumnya
                        if (d < 0 || d > 50) {
                          return 'Diskon maksimal 50%';
                        }

                        return null;
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _sedangMenyimpan || _sedangMemilihFoto
                      ? null
                      : _simpanKeDatabase,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _sedangMenyimpan
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(
                          _isEditMode
                              ? Icons.check_circle_outline
                              : Icons.save_outlined,
                        ),
                  label: Text(
                    _isEditMode
                        ? 'PERBARUI DATA PRODUK'
                        : 'SIMPAN PRODUK KE DATABASE',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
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
