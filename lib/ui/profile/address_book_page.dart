import 'package:flutter/material.dart';

import '../../data/services/app_data.dart';
import '../../main.dart';

class AddressBookPage extends StatefulWidget {
  const AddressBookPage({super.key});

  @override
  State<AddressBookPage> createState() => _AddressBookPageState();
}

class _AddressBookPageState extends State<AddressBookPage> {
  final _data = AppData.I;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _data,
        builder: (context, _) => Scaffold(
          backgroundColor: cream,
          appBar: AppBar(
            title: const Text('Alamat Saya'),
          ),
          body: _data.shippingAddresses.isEmpty
              ? _emptyState()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    const Text(
                      'ALAMAT PENGIRIMAN',
                      style: TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final address in _data.shippingAddresses) ...[
                      _AddressCard(
                        address: address,
                        onEdit: () => _openAddressForm(address: address),
                        onDelete: () => _confirmDelete(address),
                        onSetDefault: () {
                          _data.setDefaultShippingAddress(address.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Alamat utama berhasil diubah.'),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: () => _openAddressForm(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Alamat Baru'),
                style: FilledButton.styleFrom(
                  backgroundColor: orange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _emptyState() => ListView(
        padding: const EdgeInsets.fromLTRB(28, 72, 28, 24),
        children: const [
          Icon(Icons.location_on_outlined, size: 64, color: orange),
          SizedBox(height: 14),
          Text(
            'Belum ada alamat tersimpan',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: ink,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Tambahkan alamat pengiriman agar pesananmu sampai dengan tepat.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, height: 1.4),
          ),
        ],
      );

  Future<void> _openAddressForm({ShippingAddress? address}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddressFormPage(address: address),
      ),
    );
  }

  Future<void> _confirmDelete(ShippingAddress address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus alamat?'),
        content:
            Text('Alamat ${address.label.toLowerCase()} ini akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: orange),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    _data.removeShippingAddress(address.id);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Alamat berhasil dihapus.')),
    );
  }
}

class _AddressCard extends StatelessWidget {
  final ShippingAddress address;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSetDefault;

  const _AddressCard({
    required this.address,
    required this.onEdit,
    required this.onDelete,
    required this.onSetDefault,
  });

  @override
  Widget build(BuildContext context) => Card(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      address.recipientName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    address.phone,
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                address.region,
                style: const TextStyle(
                  color: ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${address.fullAddress}, ${address.postalCode}',
                style: const TextStyle(color: Colors.black54, height: 1.35),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _AddressBadge(
                    label: address.label,
                    filled: false,
                  ),
                  if (address.isDefault)
                    const _AddressBadge(label: 'Utama', filled: true),
                ],
              ),
              const Divider(height: 20),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 4,
                runSpacing: 0,
                children: [
                  if (!address.isDefault)
                    TextButton(
                      onPressed: onSetDefault,
                      child: const Text('Jadikan Utama'),
                    ),
                  TextButton(
                    onPressed: onEdit,
                    child: const Text('Ubah'),
                  ),
                  TextButton(
                    onPressed: onDelete,
                    style: TextButton.styleFrom(foregroundColor: orange),
                    child: const Text('Hapus'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

class _AddressBadge extends StatelessWidget {
  final String label;
  final bool filled;

  const _AddressBadge({required this.label, required this.filled});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: filled ? peach : Colors.white,
          border: Border.all(color: orange.withValues(alpha: 0.55)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: orange,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}

class AddressFormPage extends StatefulWidget {
  final ShippingAddress? address;

  const AddressFormPage({super.key, this.address});

  @override
  State<AddressFormPage> createState() => _AddressFormPageState();
}

class _AddressFormPageState extends State<AddressFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _regionController;
  late final TextEditingController _addressController;
  late final TextEditingController _postalCodeController;

  late String _label;
  late bool _isDefault;

  bool get _isEditing => widget.address != null;

  @override
  void initState() {
    super.initState();
    final address = widget.address;
    _nameController = TextEditingController(text: address?.recipientName);
    _phoneController = TextEditingController(text: address?.phone);
    _regionController = TextEditingController(text: address?.region);
    _addressController = TextEditingController(text: address?.fullAddress);
    _postalCodeController = TextEditingController(text: address?.postalCode);
    _label = address?.label ?? 'Rumah';
    _isDefault = address?.isDefault ?? AppData.I.shippingAddresses.isEmpty;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _regionController.dispose();
    _addressController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: cream,
        appBar: AppBar(
          title: Text(_isEditing ? 'Ubah Alamat' : 'Tambah Alamat'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            children: [
              _field(
                key: const Key('address-recipient'),
                controller: _nameController,
                label: 'Nama Penerima',
                icon: Icons.person_outline,
                validator: _requiredValidator,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 14),
              _field(
                key: const Key('address-phone'),
                controller: _phoneController,
                label: 'Nomor Telepon',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  final digits =
                      (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                  if (digits.length < 8 || digits.length > 15) {
                    return 'Masukkan nomor telepon yang valid';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              _field(
                key: const Key('address-region'),
                controller: _regionController,
                label: 'Kecamatan, Kota, Provinsi',
                icon: Icons.map_outlined,
                validator: _requiredValidator,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 14),
              _field(
                key: const Key('address-details'),
                controller: _addressController,
                label: 'Alamat Lengkap',
                hint: 'Nama jalan, gedung, nomor rumah, dan patokan',
                icon: Icons.location_on_outlined,
                validator: _requiredValidator,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 14),
              _field(
                key: const Key('address-postal-code'),
                controller: _postalCodeController,
                label: 'Kode Pos',
                icon: Icons.markunread_mailbox_outlined,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (!RegExp(r'^\d{5}$').hasMatch((value ?? '').trim())) {
                    return 'Masukkan kode pos 5 digit';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              const Text(
                'Tandai sebagai',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final label in ['Rumah', 'Kantor', 'Lainnya'])
                    ChoiceChip(
                      label: Text(label),
                      selected: _label == label,
                      selectedColor: peach,
                      onSelected: (_) => setState(() => _label = label),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: orange,
                value: _isDefault,
                title: const Text('Jadikan alamat utama'),
                onChanged: (value) =>
                    setState(() => _isDefault = value ?? false),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _saveAddress,
              style: FilledButton.styleFrom(
                backgroundColor: orange,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Simpan Alamat'),
            ),
          ),
        ),
      );

  Widget _field({
    required Key key,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? Function(String?) validator,
    String? hint,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    int maxLines = 1,
  }) =>
      TextFormField(
        key: key,
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, size: 19),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.12)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.12)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: orange),
          ),
        ),
      );

  String? _requiredValidator(String? value) =>
      value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi' : null;

  void _saveAddress() {
    if (!_formKey.currentState!.validate()) return;

    final address = widget.address;
    AppData.I.saveShippingAddress(
      ShippingAddress(
        id: address?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        recipientName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        region: _regionController.text.trim(),
        fullAddress: _addressController.text.trim(),
        postalCode: _postalCodeController.text.trim(),
        label: _label,
        isDefault: _isDefault,
      ),
    );
    Navigator.of(context).pop(true);
  }
}
