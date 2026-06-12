import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'medicine_edit_screen.dart';

class MedicinesScreen extends StatelessWidget {
  const MedicinesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final meds = provider.medicines;
    return Scaffold(
      appBar: AppBar(title: const Text('おくすり')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const MedicineEditScreen())),
        icon: const Icon(Icons.add),
        label: const Text('追加'),
      ),
      body: SafeArea(
        bottom: false,
        child: meds.isEmpty
            ? EmptyState(
                icon: Icons.medication_outlined,
                title: 'お薬が登録されていません',
                subtitle: '右下の「追加」から、飲んでいるお薬を\n登録しましょう。',
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: meds.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) =>
                    _MedicineCard(mwt: meds[i]),
              ),
      ),
    );
  }
}

class _MedicineCard extends StatelessWidget {
  final MedicineWithTimes mwt;
  const _MedicineCard({required this.mwt});

  @override
  Widget build(BuildContext context) {
    final m = mwt.medicine;
    final times = mwt.times.map((t) => t.time).join('・');
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => MedicineEditScreen(existing: mwt))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              MedicineAvatar(photoPath: m.photoPath, color: m.color, size: 54),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.name,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    if (m.dosageText.isNotEmpty)
                      Text(m.dosageText,
                          style: const TextStyle(
                              fontSize: 13, color: Colors.black54)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.schedule,
                            size: 14, color: Colors.black38),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                              times.isEmpty ? '時刻未設定' : times,
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black54)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _StockBadge(m: m, onRefill: () => _refill(context, m)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _refill(BuildContext context, Medicine m) async {
    final controller = TextEditingController();
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${m.name} を補充'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('現在の残量：${_fmt(m.stock)}${m.unit}'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                  labelText: '追加する量', suffixText: m.unit),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('キャンセル')),
          FilledButton(
            onPressed: () => Navigator.pop(
                context, double.tryParse(controller.text.trim())),
            child: const Text('補充'),
          ),
        ],
      ),
    );
    if (amount != null && amount > 0 && context.mounted) {
      await context.read<AppProvider>().refill(m.id, amount);
    }
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

class _StockBadge extends StatelessWidget {
  final Medicine m;
  final VoidCallback onRefill;
  const _StockBadge({required this.m, required this.onRefill});

  @override
  Widget build(BuildContext context) {
    final low = m.isLow;
    return GestureDetector(
      onTap: onRefill,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: low
              ? AppTheme.accent.withValues(alpha: 0.15)
              : Colors.black.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('残り',
                style: TextStyle(
                    fontSize: 10,
                    color: low ? AppTheme.accent : Colors.black45)),
            Text(_MedicineCard._fmt(m.stock),
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: low ? AppTheme.accent : Colors.black87)),
            Text(m.unit,
                style: TextStyle(
                    fontSize: 10,
                    color: low ? AppTheme.accent : Colors.black45)),
          ],
        ),
      ),
    );
  }
}
