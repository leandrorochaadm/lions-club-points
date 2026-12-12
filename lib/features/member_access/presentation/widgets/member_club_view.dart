import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons;

/// Screen of the Ranking tab of the member that reads the public address of their club.
///
/// With the address it shows [builder]; while reading the access, loading; on failure, the retry;
/// without access, or without the address, it says the access was not found.
// REQ-088
class MemberClubView extends ConsumerWidget {
  const MemberClubView({required this.builder, this.title, this.showBack = true, super.key});

  final Widget Function(String slug) builder;
  final String? title;
  final bool showBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(myMemberAccessProvider);
    final slug = access.value?.clubSlug;
    if (slug != null) return builder(slug);

    return AppScaffold(
      title: title,
      showBack: showBack,
      body: AsyncView(
        value: access,
        onRetry: () => ref.invalidate(myMemberAccessProvider),
        data: (_) => EmptyView(
          key: MemberRankingKeys.noAccess,
          icon: AppIcons.userRemove.regular,
          title: S.memberHomeNoAccessTitle,
          hint: S.memberHomeNoAccessHint,
        ),
      ),
    );
  }
}
