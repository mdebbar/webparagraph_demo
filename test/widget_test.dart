import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:webparagraph_demo/main.dart';

void main() {
  testWidgets('WebParagraph Demo renders all sections on desktop and mobile',
      (WidgetTester tester) async {
    const sections = [
      'Polyglot Text',
      'Native Emojis',
      'Metrics X-Ray',
      'Asset Fonts',
      'The Benefits',
    ];

    // 1. Desktop / compact viewport (default 800x600)
    await tester.pumpWidget(const WebParagraphDemoApp());
    expect(find.text('WEB\nPARAGRAPH'), findsOneWidget);

    for (final section in sections) {
      final item = find.text(section).first;
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pump();
    }

    // 2. Mobile viewport (390x844)
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const WebParagraphDemoApp());
    await tester.pump();

    for (final section in sections) {
      final tab = find.text(section).first;
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pump();
    }
  });
}
