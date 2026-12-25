import 'package:flutter/material.dart';

const portalInk = Color(0xFF292522);
const portalAccent = Color(0xFFB7471D);
const portalBackground = Color(0xFFF7F4F0);

class PortalStatCard extends StatelessWidget {
  const PortalStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.detail,
  });

  final String title;
  final String value;
  final IconData icon;
  final String? detail;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 128),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFEAE5DF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, color: portalAccent),
                const Spacer(),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                color: portalInk,
                fontSize: 25,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (detail != null)
              Text(
                detail!,
                style: const TextStyle(color: Colors.black45, fontSize: 11),
              ),
          ],
        ),
      );
}

class PortalSectionTitle extends StatelessWidget {
  const PortalSectionTitle(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: portalInk,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(subtitle!, style: const TextStyle(color: Colors.black54)),
            ],
          ],
        ),
      );
}

class PortalEmptyState extends StatelessWidget {
  const PortalEmptyState({
    super.key,
    required this.title,
    this.detail,
  });

  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEAE5DF)),
        ),
        child: Column(
          children: [
            const Icon(Icons.inbox_outlined, color: Colors.black38, size: 30),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (detail != null) ...[
              const SizedBox(height: 5),
              Text(
                detail!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ],
        ),
      );
}

String portalMoney(Object? value) {
  final amount = value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  return amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.');
}

String portalDate(Object? value) {
  final date = DateTime.tryParse(value?.toString() ?? '');
  if (date == null) return '-';
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

List<Map<String, dynamic>> portalRecords(
  Map<String, dynamic> response, [
  String key = 'items',
]) {
  final value = response[key];
  if (value is! List) {
    throw FormatException('Format daftar "$key" dari backend tidak valid.');
  }
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

String portalText(Object? value, [String fallback = '-']) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

void portalMessage(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: error ? Colors.red.shade700 : portalInk,
    ),
  );
}
