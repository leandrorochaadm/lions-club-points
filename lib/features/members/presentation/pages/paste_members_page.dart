import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result_x.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/usecases/parse_member_list.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Colar a lista de nomes — o primeiro uso do sistema.
///
/// De 21 a 50 nomes, um por linha, cadastrados de uma vez. O contador de nomes
/// reconhecidos vem do domínio, que também é quem recusa a linha sem sobrenome.
class PasteMembersPage extends ConsumerStatefulWidget {
  const PasteMembersPage({super.key});

  @override
  ConsumerState<PasteMembersPage> createState() => _PasteMembersPageState();
}

class _PasteMembersPageState extends ConsumerState<PasteMembersPage> {
  final _controller = TextEditingController();

  ParsedMemberList _parsed = const ParsedMemberList(names: [], rejected: []);
  AsyncValue<void> _submitting = const AsyncData(null);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// `true` depois do primeiro `members_pasted`: a etapa é ter colado a lista,
  /// não cada tecla digitada depois dela.
  bool _pasteReported = false;

  void _reparse(String raw) {
    setState(() => _parsed = ref.read(parseMemberListProvider)(raw));
    if (_pasteReported || _parsed.names.isEmpty) return;
    _pasteReported = true;
    // Quantos nomes, nunca os nomes.
    ref
        .read(telemetryProvider)
        .track(
          AppEvent.membersPasted,
          props: {EventProps.count: _parsed.names.length},
        );
  }

  Future<void> _submit(Club club) async {
    setState(() => _submitting = const AsyncLoading());

    final state = await AsyncValue.guard(() async {
      await ref.read(manageMembersProvider).addMany(club, _parsed.names).unwrap();
      ref.invalidate(clubMembersProvider);
      ref.invalidate(clubRankingProvider);
    });

    // `mounted` antes do `ref`: a tela pode ter sido descartada durante o envio
    // (aba fechada, rota removida), e o `ref` de um `ConsumerState` morto lança.
    // Perder um evento é o preço certo — telemetria nunca derruba a tela.
    if (mounted && !state.hasError) {
      // A etapa que mais deve perder gente no funil de ativação — e saber isso
      // é o objetivo.
      ref
          .read(telemetryProvider)
          .track(
            AppEvent.membersImported,
            props: {EventProps.count: _parsed.names.length},
          );
    }

    if (mounted) setState(() => _submitting = state);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final club = ref.watch(currentClubProvider);

    return AppScaffold(
      title: S.pasteNameList,
      body: AsyncView(
        key: PasteMembersKeys.clubAsyncView,
        value: club,
        onRetry: () => ref.invalidate(currentClubProvider),
        data: (club) => ListView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          children: [
            Text(S.pasteNameListHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppTheme.space12),
            TextField(
              key: PasteMembersKeys.namesField,
              controller: _controller,
              onChanged: _reparse,
              minLines: 8,
              maxLines: 16,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'Ana Costa\nCarlos Souza\nJoão Pereira',
              ),
            ),
            const SizedBox(height: AppTheme.space12),
            Text(
              S.namesRecognized(_parsed.recognized),
              key: PasteMembersKeys.recognizedCount,
              style: theme.textTheme.bodySmall,
            ),
            // As linhas recusadas ficam visíveis, para o secretário corrigir
            // sem recomeçar a colagem.
            if (_parsed.rejected.isNotEmpty) ...[
              const SizedBox(height: AppTheme.space8),
              Text(
                'Sem sobrenome, não cadastradas: '
                '${_parsed.rejected.join(', ')}',
                key: PasteMembersKeys.rejectedNames,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      bottomBar: SubmitBar(
        key: PasteMembersKeys.submitBar,
        label: S.registerAll,
        state: _submitting,
        enabled: !_parsed.isEmpty,
        onSubmit: () async {
          // Sem clube carregado não há o que enviar — e o botão volta a
          // aceitar toque assim que ele chegar.
          final loaded = club.value;
          if (loaded == null) return false;
          await _submit(loaded);
          return true;
        },
        onSuccess: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}
