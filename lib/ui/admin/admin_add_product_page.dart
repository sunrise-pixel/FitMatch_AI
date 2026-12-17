import 'package:universal_io/universal_io.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../main.dart';
import '../../data/services/app_data.dart';

class AdminAddProductPage extends StatefulWidget {
  final ProductItem? existingProduct;
  const AdminAddProductPage({super.key, this.existingProduct});

  @override
  State<AdminAddProductPage> createState() => _AdminAddProductPageState();
}

class _AdminAddProductPageState extends State<AdminAddProductPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _subtitleCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _stockCtrl;

  String _category = 'Casual';
  String _occasion = 'Kuliah';

  File? _primaryPhoto;
  File? _secondaryPhoto;
  final ImagePicker _picker = ImagePicker();

  bool get _isEdit => widget.existingProduct != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProduct;
    _titleCtrl = TextEditingController(text: p?.title ?? '');
    _subtitleCtrl = TextEditingController(text: p?.subtitle ?? '');
    _priceCtrl = TextEditingController(text: p != null ? '${p.price}' : '');
    _stockCtrl = TextEditingController(text: p != null ? '${p.stock}' : '10');
    if (p != null) {
      if (['Casual', 'Streetwear', 'Formal', 'Minimalist']
          .contains(p.category)) {
        _category = p.category;
      }
      if (['Kuliah', 'Nongkrong', 'Kerja', 'Formal'].contains(p.occasion)) {
        _occasion = p.occasion;
      }
    }
  }

  Future<void> _pickPhoto(bool isPrimary) async {
    try {
      final XFile? picked =
          await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        setState(() {
          if (isPrimary) {
            _primaryPhoto = File(picked.path);
          } else {
            _secondaryPhoto = File(picked.path);
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Gagal membuka galeri ($e). Gunakan foto default jika perlu.')),
      );
    }
  }

  void _saveProduct() {
    if (!_formKey.currentState!.validate()) return;

    const defaultImg1 =
        'https://images.unsplash.com/photo-1529139574466-a303027c1d8b?w=800&auto=format&fit=crop';
    const defaultImg2 =
        'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?w=800&auto=format&fit=crop';

    if (_isEdit) {
      final old = widget.existingProduct!;
      final newImg1 = _primaryPhoto?.path ?? old.primaryImage;
      final newImg2 = _secondaryPhoto?.path ?? old.secondaryImage;
      final bool isLocal = (_primaryPhoto != null || _secondaryPhoto != null)
          ? true
          : old.isLocalFile;

      AppData.I.updateProductByAdmin(
        id: old.id,
        title: _titleCtrl.text.trim(),
        subtitle: _subtitleCtrl.text.trim().isEmpty
            ? 'Koleksi pilihan admin'
            : _subtitleCtrl.text.trim(),
        category: _category,
        occasion: _occasion,
        price: int.parse(_priceCtrl.text.trim()),
        stock: int.parse(_stockCtrl.text.trim()),
        primaryImagePath: newImg1,
        secondaryImagePath: newImg2,
        isLocalFile: isLocal,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perubahan produk berhasil disimpan!')),
      );
    } else {
      final bool hasLocal = _primaryPhoto != null;
      final String img1 = _primaryPhoto?.path ?? defaultImg1;
      final String img2 =
          _secondaryPhoto?.path ?? (_primaryPhoto?.path ?? defaultImg2);

      AppData.I.addProductByAdmin(
        title: _titleCtrl.text.trim(),
        subtitle: _subtitleCtrl.text.trim().isEmpty
            ? 'Koleksi terbaru pilihan admin'
            : _subtitleCtrl.text.trim(),
        category: _category,
        occasion: _occasion,
        price: int.parse(_priceCtrl.text.trim()),
        stock: int.parse(_stockCtrl.text.trim()),
        primaryImagePath: img1,
        secondaryImagePath: img2,
        isLocalFile: hasLocal,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Produk berhasil ditambahkan ke katalog!')),
      );
    }

    Navigator.pop(context);
  }

  Widget _photoUploadCard(String label, File? newFile, String? existingUrl,
      bool existingIsLocal, VoidCallback onTap) {
    Widget preview;
    if (newFile != null) {
      preview = Image.file(newFile, fit: BoxFit.cover);
    } else if (existingUrl != null && existingUrl.isNotEmpty) {
      preview = existingIsLocal
          ? Image.file(File(existingUrl), fit: BoxFit.cover)
          : Image.network(existingUrl, fit: BoxFit.cover);
    } else {
      preview = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircleAvatar(
            backgroundColor: peach,
            child: Icon(Icons.add_a_photo, color: orange),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.bold, color: ink),
          ),
          const Text('(Opsional)',
              style: TextStyle(fontSize: 10, color: Colors.black45)),
        ],
      );
    }

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 150,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border:
                Border.all(color: orange.withValues(alpha: 0.5), width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              preview,
              if (newFile != null ||
                  (existingUrl != null && existingUrl.isNotEmpty))
                const Positioned(
                  bottom: 6,
                  right: 6,
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: ink,
                    child: Icon(Icons.edit, size: 14, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.existingProduct;
    return Scaffold(
      appBar: AppBar(
          title:
              Text(_isEdit ? 'Admin • Edit Barang' : 'Admin • Tambah Barang')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: peach, borderRadius: BorderRadius.circular(16)),
              child: const Row(
                children: [
                  Icon(Icons.admin_panel_settings, color: orange),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Upload Foto Utama & Foto Kedua (jika tidak dipilih, sistem otomatis memakai foto katalog default).',
                      style: TextStyle(fontSize: 12, color: ink),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _photoUploadCard(
                    'Foto 1 (Utama)',
                    _primaryPhoto,
                    p?.primaryImage,
                    p?.isLocalFile ?? false,
                    () => _pickPhoto(true)),
                const SizedBox(width: 12),
                _photoUploadCard(
                    'Foto 2 (Detail)',
                    _secondaryPhoto,
                    p?.secondaryImage,
                    p?.isLocalFile ?? false,
                    () => _pickPhoto(false)),
              ],
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: 'Nama Produk / Outfit',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none),
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Nama produk wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _subtitleCtrl,
              decoration: InputDecoration(
                labelText: 'Deskripsi Singkat',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: InputDecoration(
                      labelText: 'Gaya (Explore)',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none),
                    ),
                    items: ['Casual', 'Streetwear', 'Formal', 'Minimalist']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setState(() => _category = v ?? 'Casual'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _occasion,
                    decoration: InputDecoration(
                      labelText: 'Aktivitas (Beranda)',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none),
                    ),
                    items: ['Kuliah', 'Nongkrong', 'Kerja', 'Formal']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setState(() => _occasion = v ?? 'Kuliah'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Harga (Rp)',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none),
                    ),
                    validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                        ? 'Harga tidak valid'
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _stockCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Stok',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none),
                    ),
                    validator: (v) => (int.tryParse(v ?? '') ?? -1) < 0
                        ? 'Stok minimal 0'
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _saveProduct,
                style: FilledButton.styleFrom(backgroundColor: orange),
                icon: const Icon(Icons.check_circle_outline),
                label: Text(
                  _isEdit
                      ? 'Simpan Perubahan Produk'
                      : 'Simpan Produk ke Katalog',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
