import 'package:universal_io/universal_io.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../main.dart';
import '../../data/services/app_data.dart';

class WardrobePage extends StatefulWidget {
  const WardrobePage({super.key});
  @override
  State<WardrobePage> createState() => _WardrobePageState();
}

class _WardrobePageState extends State<WardrobePage> {
  final data = AppData.I;
  final ImagePicker _picker = ImagePicker();

  Future<void> _openClothingForm({int? editIndex}) async {
    final existing = editIndex != null ? data.clothes[editIndex] : null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final colorCtrl = TextEditingController(text: existing?.color ?? '');
    String category = existing?.category ?? 'Atasan';
    File? pickedPhoto;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(
              existing == null ? 'Tambah Pakaian ke Lemari' : 'Edit Pakaian'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () async {
                    try {
                      final XFile? x =
                          await _picker.pickImage(source: ImageSource.gallery);
                      if (x != null) {
                        setD(() => pickedPhoto = File(x.path));
                      }
                    } catch (_) {}
                  },
                  child: Container(
                    height: 110,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: peach.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: orange.withValues(alpha: 0.4)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: pickedPhoto != null
                        ? Image.file(pickedPhoto!, fit: BoxFit.cover)
                        : existing?.imageBytes != null
                            ? Image.memory(existing!.imageBytes!,
                                fit: BoxFit.cover)
                            : (existing?.imagePath != null
                                ? (existing!.isLocalFile
                                    ? Image.file(File(existing.imagePath!),
                                        fit: BoxFit.cover)
                                    : Image.network(existing.imagePath!,
                                        fit: BoxFit.cover))
                                : const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_a_photo_outlined,
                                          color: orange),
                                      SizedBox(height: 6),
                                      Text('Tambah Foto Pakaian (Opsional)',
                                          style: TextStyle(fontSize: 12)),
                                    ],
                                  )),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Nama pakaian *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: colorCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Warna (misal: Putih, Hitam, Sage)'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: {
                    'Atasan',
                    'Bawahan',
                    'Outerwear',
                    'Sepatu',
                    'Aksesori',
                    'Casual',
                    'Formal',
                    'Streetwear',
                    'Minimalist'
                  }
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setD(() => category = v ?? 'Atasan'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: orange),
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Nama pakaian wajib diisi!')),
                  );
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      final item = Clothing(
        nameCtrl.text.trim(),
        category,
        colorCtrl.text.trim().isEmpty ? 'Netral' : colorCtrl.text.trim(),
        imagePath: pickedPhoto?.path ?? existing?.imagePath,
        imageBytes: pickedPhoto != null ? null : existing?.imageBytes,
        isLocalFile:
            pickedPhoto != null ? true : (existing?.isLocalFile ?? false),
      );

      if (editIndex != null) {
        data.updateClothing(editIndex, item);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Item lemari diperbarui!')),
          );
        }
      } else {
        data.add(item);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Pakaian berhasil ditambahkan ke lemari!')),
          );
        }
      }
    }

    nameCtrl.dispose();
    colorCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: data,
      builder: (_, __) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openClothingForm(),
          backgroundColor: orange,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('Tambah Pakaian'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 90),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Lemari Virtual',
                        style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                            color: ink)),
                    Text('Kelola koleksi pakaian yang kamu miliki.',
                        style: TextStyle(color: Colors.black54)),
                  ],
                ),
                FilledButton.icon(
                  onPressed: () => _openClothingForm(),
                  style: FilledButton.styleFrom(backgroundColor: ink),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: peach, borderRadius: BorderRadius.circular(18)),
              child: Row(
                children: [
                  const Icon(Icons.checkroom, size: 36, color: orange),
                  const SizedBox(width: 12),
                  Text('${data.clothes.length} item tersimpan',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (data.clothes.isEmpty)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(
                    child: Text(
                        'Lemari masih kosong. Klik "+ Tambah Pakaian" untuk mulai!')),
              ),
            ...List.generate(data.clothes.length, (i) {
              final c = data.clothes[i];
              return Card(
                color: Colors.white,
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  leading: c.imageBytes != null || c.imagePath != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: c.imageBytes != null
                                ? Image.memory(c.imageBytes!, fit: BoxFit.cover)
                                : c.isLocalFile
                                    ? Image.file(File(c.imagePath!),
                                        fit: BoxFit.cover)
                                    : Image.network(c.imagePath!,
                                        fit: BoxFit.cover),
                          ),
                        )
                      : const CircleAvatar(
                          backgroundColor: sage,
                          child: Icon(Icons.checkroom, color: ink)),
                  title: Text(c.name,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${c.category} • ${c.color}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(Icons.edit_outlined, color: ink),
                        onPressed: () => _openClothingForm(editIndex: i),
                      ),
                      IconButton(
                        tooltip: 'Hapus',
                        icon:
                            const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => data.remove(i),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
