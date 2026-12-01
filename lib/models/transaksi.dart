// Model entitas Transaksi Induk dan Rincian Detail Transaksi SmartKasir

// 1. MODEL TRANSAKSI INDUK
class Transaksi {
  final int? id;
  final String nomorFaktur;
  final String tanggalTransaksi;
  final int idKaryawan;
  final int? idPelanggan;
  final int totalItem;
  final double totalBelanja;
  final double nominalBayar;
  final double nominalKembali;
  final String metodePembayaran;
  final String statusTransaksi;

  final String? namaKaryawan;
  final String? namaPelanggan;

  const Transaksi({
    this.id,
    required this.nomorFaktur,
    required this.tanggalTransaksi,
    required this.idKaryawan,
    this.idPelanggan,
    required this.totalItem,
    required this.totalBelanja,
    required this.nominalBayar,
    required this.nominalKembali,
    required this.metodePembayaran,
    this.statusTransaksi = 'SELESAI',
    this.namaKaryawan,
    this.namaPelanggan,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nomor_faktur': nomorFaktur,
      'tanggal_transaksi': tanggalTransaksi,
      'id_karyawan': idKaryawan,
      'id_pelanggan': idPelanggan,
      'total_item': totalItem,
      'total_belanja': totalBelanja,
      'nominal_bayar': nominalBayar,
      'nominal_kembali': nominalKembali,
      'metode_pembayaran': metodePembayaran,
      'status_transaksi': statusTransaksi,
    };
  }

  factory Transaksi.fromMap(Map<String, dynamic> map) {
    return Transaksi(
      id: map['id'] as int?,
      nomorFaktur: map['nomor_faktur'] as String,
      tanggalTransaksi: map['tanggal_transaksi'] as String,
      idKaryawan: map['id_karyawan'] as int,
      idPelanggan: map['id_pelanggan'] as int?,
      totalItem: map['total_item'] as int,
      totalBelanja: (map['total_belanja'] as num).toDouble(),
      nominalBayar: (map['nominal_bayar'] as num).toDouble(),
      nominalKembali: (map['nominal_kembali'] as num).toDouble(),
      metodePembayaran: map['metode_pembayaran'] as String,
      statusTransaksi: map['status_transaksi'] as String? ?? 'SELESAI',
      namaKaryawan: map['nama_karyawan'] as String?,
      namaPelanggan: map['nama_pelanggan'] as String?,
    );
  }
}

// 2. MODEL DETAIL TRANSAKSI
class DetailTransaksi {
  final int? id;
  final int idTransaksi;
  final int idProduk;
  final String namaProduk;
  final double hargaSatuan;
  final int jumlahQty;
  final double subtotal;

  const DetailTransaksi({
    this.id,
    required this.idTransaksi,
    required this.idProduk,
    required this.namaProduk,
    required this.hargaSatuan,
    required this.jumlahQty,
    required this.subtotal,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'id_transaksi': idTransaksi,
      'id_produk': idProduk,
      'nama_produk': namaProduk,
      'harga_satuan': hargaSatuan,
      'jumlah_qty': jumlahQty,
      'subtotal': subtotal,
    };
  }

  factory DetailTransaksi.fromMap(Map<String, dynamic> map) {
    return DetailTransaksi(
      id: map['id'] as int?,
      idTransaksi: map['id_transaksi'] as int,
      idProduk: map['id_produk'] as int,
      namaProduk: map['nama_produk'] as String,
      hargaSatuan: (map['harga_satuan'] as num).toDouble(),
      jumlahQty: map['jumlah_qty'] as int,
      subtotal: (map['subtotal'] as num).toDouble(),
    );
  }
}
