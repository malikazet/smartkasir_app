import 'produk.dart';

class CartItem {
  // Objek produk ritel yang dipilih dari katalog
  final Produk produk;

  // Jumlah kuantiti belanjaan
  int kuantiti;

  CartItem({required this.produk, this.kuantiti = 1});

  // Menghitung subtotal harga belanja per item
  double get subtotal => produk.hargaJual * kuantiti;

  // Menambah kuantiti dengan batas stok fisik
  bool tambahKuantiti() {
    if (kuantiti < produk.stok) {
      kuantiti++;
      return true;
    }
    return false;
  }

  // Mengurangi kuantiti belanja (minimal 1)
  bool kurangiKuantiti() {
    if (kuantiti > 1) {
      kuantiti--;
      return true;
    }
    return false;
  }
}
