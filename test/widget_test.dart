import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:fortbite/core/errors/failures.dart';
import 'package:fortbite/core/network/network_info.dart';
import 'package:fortbite/features/food_directory/domain/entities/cafe.dart';
import 'package:fortbite/features/food_directory/domain/entities/menu_item.dart';
import 'package:fortbite/features/food_directory/domain/repositories/food_directory_repository.dart';
import 'package:fortbite/features/food_directory/domain/usecases/get_cafes_usecase.dart';
import 'package:fortbite/features/food_directory/presentation/providers/food_directory_provider.dart';
import 'package:fortbite/main.dart';

class _FakeFoodDirectoryRepository implements FoodDirectoryRepository {
  _FakeFoodDirectoryRepository(this._cafes);

  final List<Cafe> _cafes;

  @override
  Future<Either<Failure, List<Cafe>>> getCafes() async => Right(_cafes);

  @override
  Future<Either<Failure, Cafe>> getCafeById(int id) async =>
      Right(_cafes.first);

  @override
  Future<Either<Failure, List<Cafe>>> searchCafes({
    String? query,
    bool? isVegan,
  }) async => Right(_cafes);
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const sampleCafes = [
    Cafe(
      id: 1,
      name: 'Pedlar Street Roasters',
      description: 'Single-origin Ceylon espresso & cardamom pastries',
      address: '92 Pedlar Street, Galle Fort',
      latitude: 6.0267,
      longitude: 80.2170,
      imageUrl: '',
      hasWifi: true,
      hasAc: true,
      hasOutdoorSeating: false,
      dietaryBadges: DietaryBadges(isVegan: true, isHalal: true),
    ),
    Cafe(
      id: 2,
      name: 'Rampart Courtyard Cafe',
      description: 'Dutch-period verandah dining & cold brew tonics',
      address: '14 Rampart Street, Galle Fort',
      latitude: 6.0255,
      longitude: 80.2161,
      imageUrl: '',
      hasWifi: false,
      hasAc: false,
      hasOutdoorSeating: true,
      dietaryBadges: DietaryBadges(isVegan: false, isHalal: true),
    ),
  ];

  testWidgets(
    'FortBiteApp renders CafeDirectoryScreen with online status banner',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectivityStatusProvider.overrideWith(
              (ref) => Stream.value(true),
            ),
            getCafesUseCaseProvider.overrideWithValue(
              GetCafesUseCase(_FakeFoodDirectoryRepository(sampleCafes)),
            ),
          ],
          child: const FortBiteApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('FortBite • Galle Fort'), findsOneWidget);
      expect(find.text('Online - Rampart Sync Active'), findsOneWidget);
      expect(find.text('Pedlar Street Roasters'), findsOneWidget);
      expect(find.text('Rampart Courtyard Cafe'), findsOneWidget);
      expect(find.text('Wi-Fi'), findsOneWidget);
      expect(find.text('Outdoor Seating'), findsOneWidget);
    },
  );

  testWidgets(
    'CustomStatusBanner switches to offline mode and Vegan chip filters list',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectivityStatusProvider.overrideWith(
              (ref) => Stream.value(false),
            ),
            getCafesUseCaseProvider.overrideWithValue(
              GetCafesUseCase(_FakeFoodDirectoryRepository(sampleCafes)),
            ),
          ],
          child: const FortBiteApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Deep Indoors: Switch to Rampart Offline Mode'),
        findsOneWidget,
      );

      await tester.tap(find.text('Vegan'));
      await tester.pumpAndSettle();

      expect(find.text('Pedlar Street Roasters'), findsOneWidget);
      expect(find.text('Rampart Courtyard Cafe'), findsNothing);
    },
  );
}
