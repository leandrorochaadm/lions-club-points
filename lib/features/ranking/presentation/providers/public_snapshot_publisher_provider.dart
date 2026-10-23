import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'public_snapshot_publisher_provider.g.dart';

/// Porta de publicação do snapshot público, nula por padrão.
///
/// Nula nos testes e no demo: o demo monta a página pública na hora. O `main()`
/// liga a publicação real com override, porque este arquivo não pode importar
/// `ranking_providers.dart` sem fechar o ciclo ranking → activities → members.
@riverpod
PublicSnapshotPublisher? publicSnapshotPublisher(Ref ref) => null;

/// Porta do `ensure` do snapshot público, nula por padrão como a de publicar.
///
/// Nula nos testes e no demo; o `main()` liga a publicação real com override.
@riverpod
PublicSnapshotEnsurer? publicSnapshotEnsurer(Ref ref) => null;
