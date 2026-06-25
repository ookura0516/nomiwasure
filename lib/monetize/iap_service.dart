import 'package:flutter/foundation.dart';

/// 課金は廃止。すべて無料のため Pro 状態は常に true を返す no-op スタブ。
///
/// 公開 API は従来のまま維持しているので、UI 側の呼び出しは変更不要。
class IapService {
  IapService._();
  static final IapService instance = IapService._();

  /// 旧 App Store / Play Console の商品 ID（参照用に維持）。
  static const String proProductId = 'nomiwasure_pro';

  /// 常に Pro（広告非表示ロジックは別途無効化済み）。
  final ValueNotifier<bool> isPro = ValueNotifier<bool>(true);

  /// 商品情報は存在しない。
  Object? get product => null;

  /// ストアは利用しない。
  bool get available => false;

  Future<void> initialize() async {}

  /// 価格表示は不要。
  String get price => '---';

  /// 購入ステータスは存在しない。
  Object? get status => null;

  Future<bool> buyPro() async => false;

  Future<void> restore() async {}

  void dispose() {}
}
