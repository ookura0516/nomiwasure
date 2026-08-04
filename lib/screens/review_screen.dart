import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ookura_charts/ookura_charts.dart';

import '../data/intake_chart_data.dart';
import '../db/database_helper.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';

/// 振り返り — 服薬記録のグラフ（②ookura_charts）。
/// 月別の飲んだ回数（BarChart）と、飲んだ日のヒートマップを表示する。
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  List<IntakeLog> _logs = [];
  bool _loaded = false;
  AppProvider? _provider;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 服薬記録が追加・取消されたら再読み込みする（IndexedStack で生存し続けるため）。
    final provider = context.read<AppProvider>();
    if (!identical(provider, _provider)) {
      _provider?.removeListener(_load);
      _provider = provider;
      _provider!.addListener(_load);
    }
  }

  @override
  void dispose() {
    _provider?.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final logs = await DatabaseHelper.instance.getAllLogs();
    if (mounted) {
      setState(() {
        _logs = logs;
        _loaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();

    if (!_loaded) {
      return const Center(child: CircularProgressIndicator());
    }

    final taken = _logs.where((l) => l.isTaken).toList();
    if (taken.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📊', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 14),
              Text('振り返りはこれから',
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('お薬を記録すると、続けたあとが見えてきます。',
                  textAlign: TextAlign.center,
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
            ],
          ),
        ),
      );
    }

    final intensity = takenDayIntensity(_logs);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text('振り返り',
            style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('飲んだ回数の積み重ねを見てみましょう。',
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 20),
        _ChartSection(
          title: '月別のペース',
          caption: 'ここ6か月に飲んだ回数',
          height: 150,
          child: BarChart(bars: monthlyTakenBars(_logs, now, 6)),
        ),
        const SizedBox(height: 20),
        _ChartSection(
          title: '飲んだ日',
          caption: '濃いほどたくさん飲んだ日',
          child: Heatmap(
            days: intensity.keys.toSet(),
            intensity: intensity,
          ),
        ),
      ],
    );
  }
}

/// グラフ1枚分の見出し＋余白の共通枠（振り返り内で統一）。
class _ChartSection extends StatelessWidget {
  const _ChartSection({
    required this.title,
    required this.caption,
    required this.child,
    this.height,
  });
  final String title;
  final String caption;
  final Widget child;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(caption,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 10),
        height != null ? SizedBox(height: height, child: child) : child,
      ],
    );
  }
}
