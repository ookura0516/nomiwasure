# のみわすれゼロ

**飲み忘れを、ゼロに。** 服薬リマインダー＆お薬手帳アプリ（Flutter製）

慢性疾患で複数のお薬を飲む方や、離れて暮らすご家族（高齢の親など）の見守りのための、
シンプルで使いやすい服薬管理アプリです。**データはすべて端末内にのみ保存**され、
サーバーへの送信は一切ありません。

<p align="center">
  <img src="assets/icon/icon.png" width="120" alt="のみわすれゼロ アイコン">
</p>

## 主な機能

- **服薬リマインダー** — お薬ごとに飲む時刻を登録すると、毎日その時間に通知でお知らせ。
- **服用記録カレンダー** — 「飲んだ」を記録すると、カレンダーで服用状況を一目で振り返れます。
- **お薬の写真登録** — カメラ撮影／写真選択でお薬の見た目を登録（端末内保存）。
- **残量管理** — 飲むたびに残量を自動で減らし、残りが少なくなったら通知。受診・購入のタイミングを逃しません。
- **家族への服薬報告** — 服用状況をLINE・メール・メッセージアプリ等でご家族に共有（手動送信。自動通信なし）。
- **用法・用量メモ／色分け** — お薬ごとにメモや色を設定して見分けやすく。

## 画面構成

| タブ | 内容 |
| --- | --- |
| 今日 | 今日飲む分を時刻順に表示。「飲んだ」記録・進捗・家族報告 |
| カレンダー | 月カレンダーに服用記録をマーカー表示。日別の詳細 |
| おくすり | 登録済みのお薬一覧・残量・補充・編集 |
| 設定 | 見守り設定・通知許可・アプリ情報・プライバシー |

## 技術構成

- **Flutter** (Material 3, 日本語ローカライズ)
- 状態管理: `provider`
- ローカル保存: `sqflite`（3テーブル: medicines / reminder_times / intake_logs）
- 通知: `flutter_local_notifications` + `timezone`（毎日繰り返しのローカル通知）
- カレンダー: `table_calendar`
- 写真: `image_picker` / `path_provider`
- 共有: `share_plus`

完全ローカル・サーバーレス設計。アカウント登録不要。

## ビルド

```sh
flutter pub get
flutter test                      # 単体テスト
flutter build apk --release       # Android APK
flutter build appbundle --release # Android AAB (Play Store)
```

### リリース署名（Android）

リリースビルドには `android/key.properties` と署名鍵 `android/app/nomiwasure-release.jks`
が必要です（いずれも `.gitignore` 済み。リポジトリには含まれません）。

### アプリアイコン

`tool/make_icon.py`（Pillow）で生成し、`flutter_launcher_icons` で各プラットフォームに展開します。

```sh
python3 tool/make_icon.py
dart run flutter_launcher_icons
```

## 動作確認

- iOS（iPhone 17 シミュレータ / iOS 26.5）で `integration_test/app_test.dart` により
  「お薬登録 → 今日の服薬記録 → カレンダー反映」の一連の流れを end-to-end で自動検証済み。
- `flutter analyze` クリーン、単体テスト・統合テストともにパス。

## 免責事項

本アプリは服薬の管理を補助するものであり、医療行為・医学的助言を行うものではありません。
お薬の用法・用量、飲み合わせ等については、必ず医師・薬剤師の指示に従ってください。
本アプリの利用により生じたいかなる損害についても、開発者は責任を負いません。

## プライバシー

[PRIVACY.md](PRIVACY.md) を参照してください。すべてのデータは端末内にのみ保存されます。

## ライセンス

© 2026 のみわすれゼロ. All rights reserved.
