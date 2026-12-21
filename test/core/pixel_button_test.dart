import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';

void main() {
  testWidgets('buttons hug their label when loose, fill when tight, and stay tappable', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                children: [PixelButton(key: const Key('loose'), label: 'A', onPressed: () {})],
              ),
              PixelButton(key: const Key('tight'), label: 'B', onPressed: () {}),
            ],
          ),
        ),
      ),
    );
    final loose = tester.getSize(find.byKey(const Key('loose')));
    expect(loose.width, lessThan(100));
    expect(loose.width, greaterThanOrEqualTo(44));
    expect(loose.height, greaterThanOrEqualTo(44));
    expect(tester.getSize(find.byKey(const Key('tight'))).width, 800);
  });
}
