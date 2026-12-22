import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/icons/fortiq_icons.dart';
import '../../../core/widgets/state_scope.dart';

/// Live search suggestions + recent searches under the Explore search field.
class SearchSuggestions extends StatelessWidget {
  const SearchSuggestions({
    super.key,
    required this.query,
    required this.maxHeight,
  });

  final String query;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final state = StateScope.of(context);
    final showingRecent = query.trim().isEmpty;
    final items =
        showingRecent ? state.recentSearches : state.searchSuggestions;
    if (items.isEmpty) return const SizedBox.shrink();

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Material(
        color: context.palette.surface,
        elevation: 12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: context.palette.borderStrong),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showingRecent)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: Row(
                  children: [
                    Text(
                      'RECENT SEARCHES',
                      style: context.typography.filterGroup.copyWith(
                        fontSize: 10,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: state.clearRecentSearches,
                      child: Text(
                        'Clear',
                        style: context.typography.countBadge.copyWith(
                          fontSize: 11,
                          color: context.palette.gold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.all(4),
                physics: const ClampingScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 2),
                itemBuilder: (context, i) {
                  final suggestion = items[i];
                  return Semantics(
                    button: true,
                    label: suggestion,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => state.setSearch(suggestion),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 42),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          children: [
                            FortiqIcon(
                              showingRecent
                                  ? FortiqIcons.clock
                                  : FortiqIcons.search,
                              size: 14,
                              color: context.palette.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                suggestion,
                                style: context.typography.resultName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
