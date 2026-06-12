import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focused = DateTime.now();
  DateTime _selected = DateTime.now();
  Map<DateTime, List<IntakeLog>> _monthLogs = {};
  List<IntakeLog> _dayLogs = [];

  AppProvider? _provider;

  @override
  void initState() {
    super.initState();
    _loadMonth();
    _loadDay();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 服薬記録が追加・取消されたらカレンダーを再読み込みする
    // （IndexedStack で生存し続けるため、変更通知を購読して反映する）。
    final provider = context.read<AppProvider>();
    if (!identical(provider, _provider)) {
      _provider?.removeListener(_onProviderChanged);
      _provider = provider;
      _provider!.addListener(_onProviderChanged);
    }
  }

  @override
  void dispose() {
    _provider?.removeListener(_onProviderChanged);
    super.dispose();
  }

  void _onProviderChanged() {
    _loadMonth();
    _loadDay();
  }

  DateTime _norm(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _loadMonth() async {
    final logs = await context.read<AppProvider>().logsForMonth(_focused);
    if (mounted) setState(() => _monthLogs = logs);
  }

  Future<void> _loadDay() async {
    final logs = await context.read<AppProvider>().logsForDate(_selected);
    if (mounted) setState(() => _dayLogs = logs);
  }

  List<IntakeLog> _eventsFor(DateTime day) => _monthLogs[_norm(day)] ?? [];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final scheduledPerDay = provider.scheduledCountForDate(_selected);

    return Scaffold(
      appBar: AppBar(title: const Text('記録カレンダー')),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Card(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: TableCalendar<IntakeLog>(
                  locale: 'ja_JP',
                  firstDay: DateTime(2020),
                  lastDay: DateTime(2100),
                  focusedDay: _focused,
                  currentDay: DateTime.now(),
                  selectedDayPredicate: (d) => isSameDay(d, _selected),
                  eventLoader: _eventsFor,
                  startingDayOfWeek: StartingDayOfWeek.sunday,
                  availableCalendarFormats: const {
                    CalendarFormat.month: '月'
                  },
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                  ),
                  calendarStyle: CalendarStyle(
                    todayDecoration: BoxDecoration(
                      color: AppTheme.seed.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    selectedDecoration: const BoxDecoration(
                      color: AppTheme.seed,
                      shape: BoxShape.circle,
                    ),
                    markerDecoration: const BoxDecoration(
                      color: AppTheme.accent,
                      shape: BoxShape.circle,
                    ),
                    markersMaxCount: 4,
                  ),
                  onDaySelected: (sel, foc) {
                    setState(() {
                      _selected = sel;
                      _focused = foc;
                    });
                    _loadDay();
                  },
                  onPageChanged: (foc) {
                    _focused = foc;
                    _loadMonth();
                  },
                ),
              ),
            ),
            Expanded(child: _buildDayDetail(provider, scheduledPerDay)),
          ],
        ),
      ),
    );
  }

  Widget _buildDayDetail(AppProvider provider, int scheduled) {
    final taken = _dayLogs.where((l) => l.isTaken).length;
    final dateStr = DateFormat('M月d日(E)', 'ja').format(_selected);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Row(
            children: [
              Text(dateStr,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
              const Spacer(),
              if (scheduled > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: taken >= scheduled
                        ? AppTheme.seed.withValues(alpha: 0.15)
                        : Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('服用 $taken 回',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: taken >= scheduled
                              ? AppTheme.seed
                              : Colors.black54)),
                ),
            ],
          ),
        ),
        Expanded(
          child: _dayLogs.isEmpty
              ? const EmptyState(
                  icon: Icons.event_busy_outlined,
                  title: 'この日の服用記録はありません',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: _dayLogs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final log = _dayLogs[i];
                    final mwt = provider.byId(log.medicineId);
                    final name = mwt?.medicine.name ?? '(削除されたお薬)';
                    final color = mwt?.medicine.color ?? 0xFF999999;
                    final takenStr = DateFormat('HH:mm').format(
                        DateTime.fromMillisecondsSinceEpoch(log.takenAt));
                    return Card(
                      child: ListTile(
                        leading: MedicineAvatar(
                            photoPath: mwt?.medicine.photoPath,
                            color: color,
                            size: 42),
                        title: Text(name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600)),
                        subtitle: Text(log.scheduledTime != null
                            ? '予定 ${log.scheduledTime} ／ $takenStr に服用'
                            : '$takenStr に服用'),
                        trailing: const Icon(Icons.check_circle,
                            color: AppTheme.seed),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
