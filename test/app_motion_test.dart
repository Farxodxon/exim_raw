// ignore_for_file: deprecated_member_use

import 'package:exim_raw/widgets/app_motion.dart';
import 'package:exim_raw/widgets/app_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(Widget child, {bool disableAnimations = false}) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(body: child),
      ),
    );
  }

  testWidgets('SkeletonList qatorlarni bitta shimmer bilan chizadi',
      (tester) async {
    await tester.pumpWidget(host(const SkeletonList(count: 3, itemHeight: 72)));
    await tester.pump();

    expect(find.byType(SkeletonBox), findsNWidgets(12));
    expect(
      find.descendant(
        of: find.byType(SkeletonList),
        matching: find.byType(ShaderMask),
      ),
      findsNWidgets(12),
    );
    final animations = tester
        .widgetList<SkeletonBox>(find.byType(SkeletonBox))
        .map((box) => box.animation)
        .toSet();
    expect(animations.length, 1);
    expect(animations.single, isNotNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('SkeletonList disableAnimations da statik', (tester) async {
    await tester.pumpWidget(
      host(const SkeletonList(count: 2), disableAnimations: true),
    );
    await tester.pump();

    expect(find.byType(SkeletonBox), findsNWidgets(8));
    expect(
      find.descendant(
        of: find.byType(SkeletonList),
        matching: find.byType(ShaderMask),
      ),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('FadeSlideIn fade va slide bilan kiradi', (tester) async {
    await tester.pumpWidget(
      host(const FadeSlideIn(index: 0, child: Text('element'))),
    );
    await tester.pump();

    final opacityFinder = find.descendant(
      of: find.byType(FadeSlideIn),
      matching: find.byType(Opacity),
    );
    expect(opacityFinder, findsOneWidget);
    expect(tester.widget<Opacity>(opacityFinder).opacity, lessThan(1));

    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(opacityFinder).opacity, 1);

    final transform = tester.widget<Transform>(
      find.descendant(
        of: find.byType(FadeSlideIn),
        matching: find.byType(Transform),
      ),
    );
    expect(transform.transform.getTranslation().y, 0);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('FadeSlideIn disableAnimations va index >= 8 da animatsiyasiz',
      (tester) async {
    await tester.pumpWidget(
      host(
        const Column(children: [
          FadeSlideIn(index: 8, child: Text('sakkiz')),
          FadeSlideIn(index: 0, child: Text('nol')),
        ]),
        disableAnimations: true,
      ),
    );
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(FadeSlideIn),
        matching: find.byType(Opacity),
      ),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
