import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const WarungJihuRatnaApp());
}

class WarungJihuRatnaApp extends StatelessWidget {
  const WarungJihuRatnaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Warung Jihu Ratna',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

// ==========================================
// 1. MODEL DATA MENU
// ==========================================
class MenuWarung {
  final String id;
  final String namaMenu;
  final String kategori;
  final int harga;
  final int stok;
  final String imageUrl;

  MenuWarung({
    required this.id,
    required this.namaMenu,
    required this.kategori,
    required this.harga,
    required this.stok,
    required this.imageUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_menu': namaMenu,
      'kategori': kategori,
      'harga': harga,
      'stok': stok,
      'image_url': imageUrl,
    };
  }

  factory MenuWarung.fromMap(Map<String, dynamic> map) {
    return MenuWarung(
      id: map['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      namaMenu: map['nama_menu'] ?? '',
      kategori: map['kategori'] ?? 'Makanan',
      harga: map['harga'] ?? 0,
      stok: map['stok'] ?? 0,
      imageUrl: map['image_url'] ?? '',
    );
  }
}

// ==========================================
// 2. STORAGE HELPER (PERMANEN)
// ==========================================
class StorageHelper {
  static const String _keyMenu = 'daftar_menu_warung_jihu_v4';

  static Future<List<MenuWarung>> getMenuList() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(_keyMenu);

    if (jsonString == null || jsonString.isEmpty) {
      final List<MenuWarung> defaultMenu = [
        MenuWarung(
          id: '1',
          namaMenu: 'Tahu Walik / Jihu Original',
          kategori: 'Makanan',
          harga: 10000,
          stok: 25,
          imageUrl: 'https://images.unsplash.com/photo-1551024709-8f23befc6f87?w=500',
        ),
        MenuWarung(
          id: '2',
          namaMenu: 'Jihu Pedas Gila',
          kategori: 'Makanan',
          harga: 12000,
          stok: 20,
          imageUrl: 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=500',
        ),
        MenuWarung(
          id: '3',
          namaMenu: 'Es Teh Jumbo',
          kategori: 'Minuman',
          harga: 4000,
          stok: 50,
          imageUrl: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?w=500',
        ),
      ];
      await saveMenuList(defaultMenu);
      return defaultMenu;
    }

    List<dynamic> decodedData = jsonDecode(jsonString);
    return decodedData.map((item) => MenuWarung.fromMap(item)).toList();
  }

  static Future<void> saveMenuList(List<MenuWarung> menus) async {
    final prefs = await SharedPreferences.getInstance();
    final String jsonString = jsonEncode(menus.map((e) => e.toMap()).toList());
    await prefs.setString(_keyMenu, jsonString);
  }
}

// ==========================================
// 3. HALAMAN UTAMA (TAB MENU & PESANAN)
// ==========================================
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<MenuWarung> _daftarMenu = [];
  final Map<String, int> _keranjangPesanan = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final data = await StorageHelper.getMenuList();
    setState(() {
      _daftarMenu = data;
      _isLoading = false;
    });
  }

  String _formatRupiah(int angka) {
    String str = angka.toString();
    String hasil = '';
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      hasil = str[i] + hasil;
      count++;
      if (count % 3 == 0 && i != 0) {
        hasil = '.$hasil';
      }
    }
    return 'Rp $hasil';
  }

  void _ubahPesanan(String idMenu, int delta, int stokTersedia) {
    setState(() {
      int currentQty = _keranjangPesanan[idMenu] ?? 0;
      int newQty = currentQty + delta;
      
      if (newQty < 0) newQty = 0;
      if (newQty > stokTersedia) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stok tidak mencukupi!'), backgroundColor: Colors.red),
        );
        return;
      }

      if (newQty == 0) {
        _keranjangPesanan.remove(idMenu);
      } else {
        _keranjangPesanan[idMenu] = newQty;
      }
    });
  }

  void _tampilkanFormDialog({MenuWarung? menuEdit}) {
    final nameController = TextEditingController(text: menuEdit?.namaMenu ?? '');
    final priceController = TextEditingController(text: menuEdit?.harga.toString() ?? '');
    final stockController = TextEditingController(text: menuEdit?.stok.toString() ?? '');
    final imageController = TextEditingController(text: menuEdit?.imageUrl ?? '');
    String selectedKategori = menuEdit?.kategori ?? 'Makanan';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      menuEdit == null ? 'Tambah Menu Baru' : 'Edit Menu Warung',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Nama Menu', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      // Menggunakan initialValue untuk menghindari deprecation warning
                      initialValue: selectedKategori,
                      decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
                      items: ['Makanan', 'Minuman', 'Camilan'].map((kat) {
                        return DropdownMenuItem(value: kat, child: Text(kat));
                      }).toList(),
                      onChanged: (val) => setModalState(() => selectedKategori = val!),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: priceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Harga (Rp)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: stockController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Stok Porsi', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: imageController,
                      decoration: const InputDecoration(
                        labelText: 'Link URL Gambar (Opsional)',
                        hintText: 'https://...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade700, foregroundColor: Colors.white),
                        onPressed: () async {
                          if (nameController.text.isEmpty || priceController.text.isEmpty || stockController.text.isEmpty) return;

                          List<MenuWarung> currentList = List.from(_daftarMenu);
                          if (menuEdit == null) {
                            currentList.insert(0, MenuWarung(
                              id: DateTime.now().millisecondsSinceEpoch.toString(),
                              namaMenu: nameController.text.trim(),
                              kategori: selectedKategori,
                              harga: int.parse(priceController.text),
                              stok: int.parse(stockController.text),
                              imageUrl: imageController.text.trim(),
                            ));
                          } else {
                            int index = currentList.indexWhere((m) => m.id == menuEdit.id);
                            if (index != -1) {
                              currentList[index] = MenuWarung(
                                id: menuEdit.id,
                                namaMenu: nameController.text.trim(),
                                kategori: selectedKategori,
                                harga: int.parse(priceController.text),
                                stok: int.parse(stockController.text),
                                imageUrl: imageController.text.trim(),
                              );
                            }
                          }

                          await StorageHelper.saveMenuList(currentList);
                          if (!context.mounted) return;
                          Navigator.pop(context);
                          _loadData();

                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Menu berhasil disimpan permanen!'), backgroundColor: Colors.green),
                          );
                        },
                        child: Text(menuEdit == null ? 'Simpan Menu' : 'Perbarui Menu', style: const TextStyle(fontSize: 16)),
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

  void _hapusMenu(String id) async {
    List<MenuWarung> currentList = List.from(_daftarMenu);
    currentList.removeWhere((m) => m.id == id);
    await StorageHelper.saveMenuList(currentList);
    _loadData();
    
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Menu berhasil dihapus!'), backgroundColor: Colors.red),
    );
  }

  void _prosesCheckout() {
    int totalHarga = 0;
    _keranjangPesanan.forEach((id, qty) {
      final menu = _daftarMenu.firstWhere((m) => m.id == id);
      totalHarga += menu.harga * qty;
    });

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Pesanan'),
        content: Text('Total Pembayaran: ${_formatRupiah(totalHarga)}\nLanjutkan pesanan?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            onPressed: () async {
              for (var entry in _keranjangPesanan.entries) {
                int index = _daftarMenu.indexWhere((m) => m.id == entry.key);
                if (index != -1) {
                  var m = _daftarMenu[index];
                  _daftarMenu[index] = MenuWarung(
                    id: m.id,
                    namaMenu: m.namaMenu,
                    kategori: m.kategori,
                    harga: m.harga,
                    stok: m.stok - entry.value,
                    imageUrl: m.imageUrl,
                  );
                }
              }
              await StorageHelper.saveMenuList(_daftarMenu);
              setState(() {
                _keranjangPesanan.clear();
              });

              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);

              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Pesanan berhasil dibuat! Stok diperbarui.'), backgroundColor: Colors.green),
              );
              _loadData();
            },
            child: const Text('Bayar / Pesan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    int totalItemDipesan = _keranjangPesanan.values.fold(0, (a, b) => a + b);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Warung Jihu Ratna', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.orange.shade600,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle, size: 28),
            tooltip: 'Tambah Menu',
            onPressed: () => _tampilkanFormDialog(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _daftarMenu.length,
                    itemBuilder: (context, index) {
                      final item = _daftarMenu[index];
                      final qtyDipesan = _keranjangPesanan[item.id] ?? 0;

                      return Card(
                        elevation: 3,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: item.imageUrl.isNotEmpty
                                    ? Image.network(
                                        item.imageUrl,
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => Container(
                                          width: 80,
                                          height: 80,
                                          color: Colors.orange.shade100,
                                          child: const Icon(Icons.fastfood, color: Colors.orange),
                                        ),
                                      )
                                    : Container(
                                        width: 80,
                                        height: 80,
                                        color: Colors.orange.shade100,
                                        child: const Icon(Icons.fastfood, color: Colors.orange),
                                      ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.namaMenu, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                    const SizedBox(height: 4),
                                    Text(_formatRupiah(item.harga), style: TextStyle(color: Colors.orange.shade800, fontWeight: FontWeight.bold)),
                                    Text('Stok: ${item.stok} porsi', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        InkWell(
                                          onTap: () => _ubahPesanan(item.id, -1, item.stok),
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(4)),
                                            child: const Icon(Icons.remove, size: 16),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                          child: Text('$qtyDipesan', style: const TextStyle(fontWeight: FontWeight.bold)),
                                        ),
                                        InkWell(
                                          onTap: () => _ubahPesanan(item.id, 1, item.stok),
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: BoxDecoration(color: Colors.orange.shade100, borderRadius: BorderRadius.circular(4)),
                                            child: const Icon(Icons.add, size: 16, color: Colors.orange),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                                    onPressed: () => _tampilkanFormDialog(menuEdit: item),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                                    onPressed: () => _hapusMenu(item.id),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (totalItemDipesan > 0)
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.orange.shade50,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total Pesanan: $totalItemDipesan Item', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade700, foregroundColor: Colors.white),
                          icon: const Icon(Icons.shopping_cart_checkout),
                          label: const Text('Pesan Sekarang'),
                          onPressed: _prosesCheckout,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}