import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  // Privacy-safe invite text. Never includes any medicine name or dose record.
  // Tone fits a family/friend referral for a medication reminder app.
  static const String _inviteMessage =
      'お薬の飲み忘れを防ぐアプリ「のみわすれゼロ」を使っています。\n'
      '飲む時刻を通知でお知らせ、飲んだ記録もカレンダーで振り返れて、'
      'ご家族の服薬の見守りにも便利です。\n'
      '完全に端末内で完結するので安心。よかったら一緒に使ってみませんか？\n\n'
      '#のみわすれゼロ #服薬管理 #お薬手帳 #服薬リマインダー';

  void _shareInvite() {
    // User picks LINE/mail/etc. via the OS share sheet; the app never
    // transmits anything on its own and shares no personal medical data.
    Share.share(_inviteMessage, subject: 'のみわすれゼロ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('アプリ情報')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('のみわすれゼロ',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('バージョン 1.0.0', style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _shareInvite,
            icon: const Icon(Icons.favorite_outline_rounded, size: 18),
            label: const Text('家族・友人にこのアプリを紹介'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              minimumSize: const Size.fromHeight(0),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '薬名や服用記録などの個人情報は一切含まれません。',
            style: TextStyle(fontSize: 12, color: Colors.black45),
          ),
          const SizedBox(height: 20),
          const _Para(
            'のみわすれゼロは、服薬リマインダーとお薬手帳を兼ねたアプリです。'
            '飲む時刻を登録すると毎日通知でお知らせし、「飲んだ」を記録すると'
            'カレンダーで服用状況を振り返れます。残量管理や、ご家族への服薬報告にも対応しています。',
          ),
          const _Heading('データの取り扱い'),
          const _Para(
            '登録したお薬の情報・写真・服用記録は、すべてお使いの端末内にのみ保存されます。'
            '外部サーバーへ送信したり、第三者と共有したりすることは一切ありません。'
            'アプリを削除するとデータも削除されます。',
          ),
          const _Heading('家族への報告について'),
          const _Para(
            '「家族への報告」機能は、服薬状況を記したメッセージを、'
            'お使いのLINE・メール・メッセージアプリ等を通じてご自身で送信する仕組みです。'
            'アプリが自動的に通信・送信することはありません。',
          ),
          const _Heading('写真の利用について'),
          const _Para(
            'お薬の写真登録のためにカメラ・写真ライブラリへのアクセスを利用します。'
            '選択・撮影した写真は端末内にのみ保存されます。',
          ),
          const _Heading('免責事項'),
          const _Para(
            '本アプリは服薬の管理を補助するものであり、医療行為・医学的助言を行うものではありません。'
            'お薬の用法・用量、飲み合わせ等については、必ず医師・薬剤師の指示に従ってください。'
            '本アプリの利用により生じたいかなる損害についても、開発者は責任を負いません。',
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text('© 2026 のみわすれゼロ',
                style: TextStyle(fontSize: 12, color: Colors.black38)),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 22, 0, 8),
        child: Text(text,
            style:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      );
}

class _Para extends StatelessWidget {
  final String text;
  const _Para(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontSize: 14, height: 1.7, color: Colors.black87));
}
