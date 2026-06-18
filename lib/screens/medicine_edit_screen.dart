import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../constants.dart';
import '../models/models.dart';
import '../monetize/ad_service.dart';
import '../providers/app_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';

class MedicineEditScreen extends StatefulWidget {
  final MedicineWithTimes? existing;
  const MedicineEditScreen({super.key, this.existing});

  @override
  State<MedicineEditScreen> createState() => _MedicineEditScreenState();
}

class _MedicineEditScreenState extends State<MedicineEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _dosage;
  late final TextEditingController _memo;
  late final TextEditingController _stock;
  late final TextEditingController _threshold;

  String? _photoPath;
  String _unit = '錠';
  int _color = AppTheme.palette.first;
  bool _notifyLow = true;
  final List<String> _times = [];

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final m = widget.existing?.medicine;
    _name = TextEditingController(text: m?.name ?? '');
    _dosage = TextEditingController(text: m?.dosageText ?? '');
    _memo = TextEditingController(text: m?.memo ?? '');
    _stock = TextEditingController(
        text: m != null ? _fmt(m.stock) : '');
    _threshold = TextEditingController(
        text: m != null ? _fmt(m.lowThreshold) : '5');
    _photoPath = m?.photoPath;
    _unit = m?.unit ?? '錠';
    _color = m?.color ?? AppTheme.palette.first;
    _notifyLow = m?.notifyLow ?? true;
    if (widget.existing != null) {
      _times.addAll(widget.existing!.times.map((t) => t.time));
    } else {
      _times.add('08:00');
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _dosage.dispose();
    _memo.dispose();
    _stock.dispose();
    _threshold.dispose();
    super.dispose();
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final x = await picker.pickImage(
          source: source, maxWidth: 1024, imageQuality: 80);
      if (x == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final fileName = 'med_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final saved = await File(x.path).copy(p.join(dir.path, fileName));
      setState(() => _photoPath = saved.path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('写真を取得できませんでした: $e')));
      }
    }
  }

  void _showPhotoSheet() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('カメラで撮影'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('写真から選ぶ'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            if (_photoPath != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('写真を削除',
                    style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _photoPath = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _addTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    final t =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    if (!_times.contains(t)) {
      setState(() {
        _times.add(t);
        _times.sort();
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_times.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('飲む時刻を1つ以上設定してください')));
      return;
    }
    final provider = context.read<AppProvider>();
    final existing = widget.existing?.medicine;
    final m = Medicine(
      id: existing?.id ?? provider.newId(),
      name: _name.text.trim(),
      dosageText: _dosage.text.trim(),
      memo: _memo.text.trim(),
      photoPath: _photoPath,
      stock: double.tryParse(_stock.text.trim()) ?? 0,
      unit: _unit,
      lowThreshold: double.tryParse(_threshold.text.trim()) ?? 0,
      notifyLow: _notifyLow,
      color: _color,
      createdAt:
          existing?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
      sortOrder: existing?.sortOrder ?? 0,
    );
    await provider.saveMedicine(m, _times);
    AdService.instance.maybeShowInterstitial();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'お薬を編集' : 'お薬を登録'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // 写真
            Center(
              child: GestureDetector(
                onTap: _showPhotoSheet,
                child: Column(
                  children: [
                    MedicineAvatar(
                        photoPath: _photoPath, color: _color, size: 96),
                    const SizedBox(height: 8),
                    Text(_photoPath == null ? '写真を追加' : '写真を変更',
                        style: const TextStyle(
                            color: AppTheme.seed,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const SectionLabel('お薬の名前'),
            TextFormField(
              key: const Key('nameField'),
              controller: _name,
              decoration: const InputDecoration(hintText: '例: ロキソニン錠60mg'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? '名前を入力してください' : null,
            ),
            const SectionLabel('用法・用量メモ'),
            TextFormField(
              controller: _dosage,
              decoration: const InputDecoration(hintText: '例: 1回1錠 食後'),
            ),
            const SectionLabel('飲む時刻'),
            _buildTimes(),
            const SectionLabel('残量'),
            _buildStockRow(),
            const SizedBox(height: 12),
            _buildLowStockRow(),
            const SectionLabel('カードの色'),
            _buildColorRow(),
            const SectionLabel('メモ（任意）'),
            TextFormField(
              controller: _memo,
              maxLines: 3,
              decoration:
                  const InputDecoration(hintText: '飲み方の注意・処方医など'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('saveMedicineButton'),
              onPressed: _save,
              child: Text(_isEdit ? '保存する' : '登録する'),
            ),
            if (_isEdit) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _confirmDelete,
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                label: const Text('このお薬を削除',
                    style: TextStyle(color: Colors.red)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTimes() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in _times)
              Chip(
                label: Text(t, style: const TextStyle(fontSize: 15)),
                onDeleted: () => setState(() => _times.remove(t)),
                backgroundColor: AppTheme.seed.withValues(alpha: 0.1),
                deleteIconColor: Colors.black45,
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('時刻を追加'),
              onPressed: _addTime,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            for (final preset in kPresetTimes)
              if (!_times.contains(preset))
                OutlinedButton(
                  onPressed: () => setState(() {
                    _times.add(preset);
                    _times.sort();
                  }),
                  style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      visualDensity: VisualDensity.compact),
                  child: Text('+ $preset'),
                ),
          ],
        ),
      ],
    );
  }

  Widget _buildStockRow() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: TextFormField(
            key: const Key('stockField'),
            controller: _stock,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            decoration: const InputDecoration(hintText: '残量'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 1,
          child: DropdownButtonFormField<String>(
            initialValue: _unit,
            isExpanded: true,
            items: [
              for (final u in kUnits)
                DropdownMenuItem(value: u, child: Text(u)),
            ],
            onChanged: (v) => setState(() => _unit = v ?? '錠'),
          ),
        ),
      ],
    );
  }

  Widget _buildLowStockRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('残りが少なくなったら通知'),
          value: _notifyLow,
          activeThumbColor: AppTheme.seed,
          onChanged: (v) => setState(() => _notifyLow = v),
        ),
        if (_notifyLow)
          Row(
            children: [
              const Text('残り '),
              SizedBox(
                width: 70,
                child: TextFormField(
                  controller: _threshold,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(isDense: true),
                ),
              ),
              Text(' $_unit 以下で通知'),
            ],
          ),
      ],
    );
  }

  Widget _buildColorRow() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final c in AppTheme.palette)
          GestureDetector(
            onTap: () => setState(() => _color = c),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Color(c),
                shape: BoxShape.circle,
                border: _color == c
                    ? Border.all(color: Colors.black87, width: 3)
                    : null,
              ),
              child: _color == c
                  ? const Icon(Icons.check, color: Colors.white, size: 18)
                  : null,
            ),
          ),
      ],
    );
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('お薬を削除'),
        content: Text(
            '「${widget.existing!.medicine.name}」と、その服用記録もすべて削除されます。よろしいですか？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('キャンセル')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('削除'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      final navigator = Navigator.of(context);
      await context.read<AppProvider>().deleteMedicine(widget.existing!.medicine.id);
      navigator.pop();
    }
  }
}
