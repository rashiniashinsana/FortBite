import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:fortbite/core/network/network_info.dart';
import 'package:fortbite/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('FortBiteApp renders MainLayoutScreen with online status banner',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
        ],
        child: const FortBiteApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('FortBite • Galle Fort'), findsOneWidget);
    expect(find.text('Online - Rampart Sync Active'), findsOneWidget);
    expect(find.text('Galle Fort Artisan Directory'), findsOneWidget);
  });

  testWidgets('CustomStatusBanner switches to offline mode message',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityStatusProvider.overrideWith((ref) => Stream.value(false)),
        ],
        child: const FortBiteApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Deep Indoors: Switch to Rampart Offline Mode'),
      findsOneWidget,
    );
  });
}
