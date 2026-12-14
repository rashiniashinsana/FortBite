import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/widgets/custom_status_banner.dart';
import '../providers/food_directory_provider.dart';
import '../widgets/cafe_card.dart';

class CafeDirectoryScreen extends ConsumerStatefulWidget {
  const CafeDirectoryScreen({super.key});

  @override
  ConsumerState<CafeDirectoryScreen> createState() =>
      _CafeDirectoryScreenState();
}

class _CafeDirectoryScreenState extends ConsumerState<CafeDirectoryScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(searchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cafesAsync = ref.watch(filteredCafesProvider);
    final query = ref.watch(searchQueryProvider);
    final veganOnly = ref.watch(veganOnlyProvider);
    final halalOnly = ref.watch(halalOnlyProvider);

    return Column(
      children: [
        const CustomStatusBanner(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                onChanged: (value) =>
                    ref.read(searchQueryProvider.notifier).setQuery(value),
                decoration: InputDecoration(
                  hintText: 'Search Galle Fort cafes, streets, brews...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primaryEspresso,
                  ),
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchController.clear();
                            ref.read(searchQueryProvider.notifier).clear();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.creamSurface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.warmSandBorder,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.warmSandBorder,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.primaryEspresso,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('Vegan'),
                    selected: veganOnly,
                    onSelected: (_) =>
                        ref.read(veganOnlyProvider.notifier).toggle(),
                    selectedColor: AppColors.primaryEspresso.withValues(
                      alpha: 0.16,
                    ),
                    checkmarkColor: AppColors.primaryEspresso,
                    backgroundColor: AppColors.creamSurface,
                    side: BorderSide(
                      color: veganOnly
                          ? AppColors.primaryEspresso
                          : AppColors.warmSandBorder,
                    ),
                  ),
                  FilterChip(
                    label: const Text('Halal'),
                    selected: halalOnly,
                    onSelected: (_) =>
                        ref.read(halalOnlyProvider.notifier).toggle(),
                    selectedColor: AppColors.accentGold.withValues(alpha: 0.24),
                    checkmarkColor: AppColors.espressoDark,
                    backgroundColor: AppColors.creamSurface,
                    side: BorderSide(
                      color: halalOnly
                          ? AppColors.accentGold
                          : AppColors.warmSandBorder,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: cafesAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryEspresso,
              ),
            ),
            error: (error, _) => _ErrorState(
              message: error is Failure ? error.message : error.toString(),
              onRetry: () => ref
                  .read(foodDirectoryProvider.notifier)
                  .refresh(forceRefresh: true),
            ),
            data: (cafes) {
              if (cafes.isEmpty) {
                final hasActiveFilters =
                    query.isNotEmpty || veganOnly || halalOnly;
                return _EmptyState(
                  hasActiveFilters: hasActiveFilters,
                  onClearFilters: () {
                    _searchController.clear();
                    ref.read(searchQueryProvider.notifier).clear();
                    if (veganOnly) {
                      ref.read(veganOnlyProvider.notifier).toggle();
                    }
                    if (halalOnly) {
                      ref.read(halalOnlyProvider.notifier).toggle();
                    }
                  },
                  onRefresh: () => ref
                      .read(foodDirectoryProvider.notifier)
                      .refresh(forceRefresh: true),
                );
              }

              return RefreshIndicator(
                color: AppColors.primaryEspresso,
                backgroundColor: AppColors.creamSurface,
                onRefresh: () => ref
                    .read(foodDirectoryProvider.notifier)
                    .refresh(forceRefresh: true),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: cafes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => CafeCard(cafe: cafes[index]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: AppColors.terracotta,
            ),
            const SizedBox(height: 12),
            Text(
              'Unable to load Galle Fort cafes',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.espressoDark,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.mutedUmber),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.hasActiveFilters,
    required this.onClearFilters,
    required this.onRefresh,
  });

  final bool hasActiveFilters;
  final VoidCallback onClearFilters;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.local_cafe_outlined,
              size: 48,
              color: AppColors.mutedUmber,
            ),
            const SizedBox(height: 12),
            Text(
              hasActiveFilters
                  ? 'No cafes match your filters'
                  : 'No cafes available yet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.espressoDark,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              hasActiveFilters
                  ? 'Try adjusting your search or dietary filters.'
                  : 'Pull down or tap refresh to sync Galle Fort spots.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.mutedUmber),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (hasActiveFilters)
              OutlinedButton(
                onPressed: onClearFilters,
                child: const Text('Clear Filters'),
              )
            else
              FilledButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh'),
              ),
          ],
        ),
      ),
    );
  }
}
