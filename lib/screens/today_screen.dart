import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../rewards/badge_share.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'medicine_edit_screen.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  final _today = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final streak = provider.streak;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('今日のお薬'),
        actions: [
          if (streak.current > 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Tooltip(
                  message:
                      '連続記録 ${streak.current}日（最長 ${streak.best}日）',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.local_fire_department,
                            color: Colors.orangeAccent, size: 16),
                        const SizedBox(width: 2),
                        Text('${streak.current}',
                            style: TextStyle(
                                color: cs.onPrimaryContainer,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<List<DoseSlot>>(
          future: provider.dosesForDate(_today),
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final slots = snap.data!;
            if (slots.isEmpty) {
              return EmptyState(
                icon: Icons.medication_outlined,
                title: 'お薬がまだありません',
                subtitle: '「おくすり」タブからお薬を登録すると、\nここに今日飲む分が表示されます。',
                action: FilledButton.icon(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const MedicineEditScreen())),
                  icon: const Icon(Icons.add),
                  label: const Text('お薬を登録'),
                ),
              );
            }
            return _buildList(context, provider, slots);
          },
        ),
      ),
    );
  }

  Widget _buildList(
      BuildContext context, AppProvider provider, List<DoseSlot> slots) {
    final takenCount = slots.where((s) => s.taken).length;
    final total = slots.length;
    final allDone = takenCount == total;

    // 時刻でグルーピング
    final byTime = <String, List<DoseSlot>>{};
    for (final s in slots) {
      byTime.putIfAbsent(s.reminder.time, () => []).add(s);
    }
    final times = byTime.keys.toList()..sort();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _ProgressCard(taken: takenCount, total: total),
        const SizedBox(height: 16),
        for (final t in times) ...[
          _TimeHeader(time: t, done: byTime[t]!.every((s) => s.taken)),
          const SizedBox(height: 8),
          for (final slot in byTime[t]!) ...[
            _DoseTile(
              slot: slot,
              onTake: () async {
                await provider.recordTaken(slot, _today);
                setState(() {});
                // ④ celebrate any newly unlocked badges.
                final unlocked = provider.takePendingUnlocks();
                if (unlocked.isNotEmpty && context.mounted) {
                  await showBadgeUnlockDialog(context, unlocked);
                }
              },
              onUndo: () async {
                await provider.undoTaken(slot);
                setState(() {});
              },
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
        ],
        if (provider.familyName.isNotEmpty) ...[
          const SizedBox(height: 8),
          _FamilyReportButton(
            allDone: allDone,
            takenCount: takenCount,
            total: total,
            familyName: provider.familyName,
          ),
        ],
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final int taken;
  final int total;
  const _ProgressCard({required this.taken, required this.total});

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : taken / total;
    final allDone = taken == total && total > 0;
    final dateStr = DateFormat('M月d日(E)', 'ja').format(DateTime.now());
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            SizedBox(
              width: 60,
              height: 60,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 60,
                    height: 60,
                    child: CircularProgressIndicator(
                      value: ratio,
                      strokeWidth: 6,
                      backgroundColor: Colors.black12,
                      valueColor: AlwaysStoppedAnimation(
                          allDone ? AppTheme.seed : AppTheme.accent),
                    ),
                  ),
                  allDone
                      ? const Icon(Icons.check, color: AppTheme.seed)
                      : Text('$taken/$total',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dateStr,
                      style: const TextStyle(
                          fontSize: 13, color: Colors.black54)),
                  const SizedBox(height: 4),
                  Text(
                    allDone
                        ? 'すべて飲み終えました！'
                        : total == 0
                            ? '今日の予定はありません'
                            : 'あと ${total - taken} 回',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeHeader extends StatelessWidget {
  final String time;
  final bool done;
  const _TimeHeader({required this.time, required this.done});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.schedule,
            size: 18, color: done ? AppTheme.seed : Colors.black54),
        const SizedBox(width: 6),
        Text(time,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: done ? AppTheme.seed : Colors.black87)),
        if (done) ...[
          const SizedBox(width: 6),
          const Icon(Icons.check_circle, size: 16, color: AppTheme.seed),
        ],
      ],
    );
  }
}

class _DoseTile extends StatelessWidget {
  final DoseSlot slot;
  final VoidCallback onTake;
  final VoidCallback onUndo;
  const _DoseTile(
      {required this.slot, required this.onTake, required this.onUndo});

  @override
  Widget build(BuildContext context) {
    final m = slot.medicine;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            MedicineAvatar(photoPath: m.photoPath, color: m.color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        decoration: slot.taken
                            ? TextDecoration.lineThrough
                            : null,
                        color: slot.taken ? Colors.black38 : Colors.black87,
                      )),
                  if (m.dosageText.isNotEmpty)
                    Text(m.dosageText,
                        style: const TextStyle(
                            fontSize: 13, color: Colors.black54)),
                  if (m.isLow)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text('残り ${_fmt(m.stock)}${m.unit}・少なめ',
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.accent,
                              fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            slot.taken
                ? TextButton.icon(
                    onPressed: onUndo,
                    icon: const Icon(Icons.undo, size: 16),
                    label: const Text('取消'),
                    style: TextButton.styleFrom(
                        foregroundColor: Colors.black45),
                  )
                : FilledButton(
                    onPressed: onTake,
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10)),
                    child: const Text('飲んだ'),
                  ),
          ],
        ),
      ),
    );
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

class _FamilyReportButton extends StatelessWidget {
  final bool allDone;
  final int takenCount;
  final int total;
  final String familyName;
  const _FamilyReportButton({
    required this.allDone,
    required this.takenCount,
    required this.total,
    required this.familyName,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () {
        final dateStr = DateFormat('M月d日').format(DateTime.now());
        final status = allDone
            ? '本日のお薬をすべて飲みました'
            : '本日のお薬を $takenCount/$total 回飲みました';
        final msg = '【のみわすれゼロ】$familyName は$dateStr、$status。';
        Share.share(msg);
      },
      icon: const Icon(Icons.send_rounded, size: 18),
      label: Text('$familyName の服薬を家族に報告'),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        foregroundColor: AppTheme.seed,
        side: const BorderSide(color: AppTheme.seed),
      ),
    );
  }
}
