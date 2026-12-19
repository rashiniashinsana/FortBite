import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/widgets/fort_brand.dart';
import '../../../../core/widgets/fort_feedback.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/food_directory_provider.dart';
import '../widgets/cafe_card.dart';
import 'cafe_detail_screen.dart';

class CafeDirectoryScreen extends ConsumerStatefulWidget {
  const CafeDirectoryScreen({super.key});

  @override
  ConsumerState<CafeDirectoryScreen> createState() => _CafeDirectoryScreenState();
}

class _CafeDirectoryScreenState extends ConsumerState<CafeDirectoryScreen> {
  late final TextEditingController _searchController = TextEditingController(
    text: ref.read(searchQueryProvider),
  );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    ref.read(searchQueryProvider.notifier).clear();
    if (ref.read(veganOnlyProvider)) ref.read(veganOnlyProvider.notifier).toggle();
    if (ref.read(halalOnlyProvider)) ref.read(halalOnlyProvider.notifier).toggle();
  }

  Future<void> _refresh() =>
      ref.read(foodDirectoryProvider.notifier).refresh(forceRefresh: true);

  @override
  Widget build(BuildContext context) {
    final cafesAsync = ref.watch(filteredCafesProvider);
    final query = ref.watch(searchQueryProvider);
    final veganOnly = ref.watch(veganOnlyProvider);
    final halalOnly = ref.watch(halalOnlyProvider);
    final user = ref.watch(currentUserProvider);
    final firstName = user.isGuest ? 'traveller' : user.name.split(' ').first;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FortHeading(
                title: 'Discover Galle Fort',
                subtitle: 'Ayubowan, $firstName — find artisan coffee and food inside the ramparts',
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _searchController,
                onChanged: ref.read(searchQueryProvider.notifier).setQuery,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search cafes, streets, brews...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchController.clear();
                            ref.read(searchQueryProvider.notifier).clear();
                          },
                        ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    avatar: const Icon(Icons.eco_outlined, size: 18),
                    label: const Text('Vegan'),
                    selected: veganOnly,
                    onSelected: (_) => ref.read(veganOnlyProvider.notifier).toggle(),
                  ),
                  FilterChip(
                    avatar: const Icon(Icons.verified_outlined, size: 18),
                    label: const Text('Halal'),
                    selected: halalOnly,
                    onSelected: (_) => ref.read(halalOnlyProvider.notifier).toggle(),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: cafesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => FortStateView(
              icon: Icons.cloud_off_rounded,
              title: 'Unable to load Galle Fort cafes',
              message: error is Failure ? error.message : error.toString(),
              actionLabel: 'Retry',
              onAction: _refresh,
              isError: true,
            ),
            data: (cafes) {
              if (cafes.isEmpty) {
                final filtered = query.isNotEmpty || veganOnly || halalOnly;
                return FortStateView(
                  icon: Icons.local_cafe_outlined,
                  title: filtered ? 'No cafes match your filters' : 'No cafes yet',
                  message: filtered
                      ? 'Try a different search or dietary filter.'
                      : 'Pull down to sync Galle Fort spots.',
                  actionLabel: filtered ? 'Clear filters' : 'Refresh',
                  onAction: filtered ? _clearFilters : _refresh,
                );
              }
              return RefreshIndicator(
                color: AppColors.primaryEspresso,
                onRefresh: _refresh,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  itemCount: cafes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final cafe = cafes[index];
                    return CafeCard(
                      cafe: cafe,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CafeDetailScreen(cafeId: cafe.id),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
