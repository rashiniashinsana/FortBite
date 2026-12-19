import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:fortbite/core/errors/failures.dart';
import 'package:fortbite/core/network/network_info.dart';
import 'package:fortbite/core/widgets/custom_status_banner.dart';
import 'package:fortbite/features/auth/domain/entities/auth_user.dart';
import 'package:fortbite/features/auth/presentation/providers/auth_provider.dart';
import 'package:fortbite/features/auth/presentation/screens/login_screen.dart';
import 'package:fortbite/features/food_directory/domain/entities/cafe.dart';
import 'package:fortbite/features/food_directory/domain/entities/menu_item.dart';
import 'package:fortbite/features/food_directory/domain/repositories/food_directory_repository.dart';
import 'package:fortbite/features/food_directory/domain/usecases/get_cafes_usecase.dart';
import 'package:fortbite/features/food_directory/presentation/providers/food_directory_provider.dart';
import 'package:fortbite/features/food_directory/presentation/screens/cafe_directory_screen.dart';

class _FakeFoodDirectoryRepository implements FoodDirectoryRepository {
  _FakeFoodDirectoryRepository(this._cafes);

  final List<Cafe> _cafes;

  @override
  Future<Either<Failure, List<Cafe>>> getCafes() async => Right(_cafes);

  @override
  Future<Either<Failure, Cafe>> getCafeById(int id) async => Right(_cafes.first);

  @override
  Future<Either<Failure, List<Cafe>>> searchCafes({String? query, bool? isVegan}) async =>
      Right(_cafes);
}

const _sampleCafes = [
  Cafe(
    id: 1,
    name: 'Pedlar Street Roasters',
    description: 'Single-origin Ceylon espresso & cardamom pastries',
    address: '92 Pedlar Street, Galle Fort',
    latitude: 6.0267,
    longitude: 80.2170,
    imageUrl: '',
    hasWifi: true,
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
    hasOutdoorSeating: true,
    dietaryBadges: DietaryBadges(isHalal: true),
  ),
];

Widget _host(Widget child, {bool online = true}) {
  return ProviderScope(
    overrides: [
      connectivityStatusProvider.overrideWith((ref) => Stream.value(online)),
      currentUserProvider.overrideWithValue(const AuthUser.guest()),
      getCafesUseCaseProvider.overrideWithValue(
        GetCafesUseCase(_FakeFoodDirectoryRepository(_sampleCafes)),
      ),
    ],
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('directory lists cafes with amenities', (tester) async {
    await tester.pumpWidget(_host(const CafeDirectoryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Discover Galle Fort'), findsOneWidget);
    expect(find.text('Pedlar Street Roasters'), findsOneWidget);
    expect(find.text('Rampart Courtyard Cafe'), findsOneWidget);
    expect(find.text('Wi-Fi'), findsOneWidget);
    expect(find.text('Outdoor Seating'), findsOneWidget);
  });

  testWidgets('vegan filter narrows the directory', (tester) async {
    await tester.pumpWidget(_host(const CafeDirectoryScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilterChip, 'Vegan'));
    await tester.pumpAndSettle();

    expect(find.text('Pedlar Street Roasters'), findsOneWidget);
    expect(find.text('Rampart Courtyard Cafe'), findsNothing);
  });

  testWidgets('status banner switches to offline mode', (tester) async {
    await tester.pumpWidget(_host(const CustomStatusBanner(), online: false));
    await tester.pumpAndSettle();

    expect(find.text('Deep Indoors: Switch to Rampart Offline Mode'), findsOneWidget);
  });

  testWidgets('sign-in validates the form before calling the API', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(const LoginScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Continue in Offline Guest Mode'), findsOneWidget);

    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
  });

  testWidgets('sign-in Sign Up link navigates to RegisterScreen and back', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(const LoginScreen()));
    await tester.pumpAndSettle();

    final signUpButton = find.widgetWithText(TextButton, 'Sign Up');
    expect(signUpButton, findsOneWidget);

    await tester.ensureVisible(signUpButton);
    await tester.tap(signUpButton);
    await tester.pumpAndSettle();

    expect(find.text('Join FortBite'), findsOneWidget);

    final signInLink = find.widgetWithText(TextButton, 'Sign In');
    expect(signInLink, findsOneWidget);
    await tester.ensureVisible(signInLink);
    await tester.tap(signInLink);
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
