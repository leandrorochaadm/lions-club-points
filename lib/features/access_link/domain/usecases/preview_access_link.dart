import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_preview_repository.dart';

/// Tells whether the link of a token still asks for WhatsApp and password.
class PreviewAccessLink {
  const PreviewAccessLink(this._repository);

  final AccessLinkPreviewRepository _repository;

  // REQ-017
  Future<Result<bool>> call(String token) async {
    if (token.isEmpty) return const Result.success(false);
    return switch (await _repository.preview(token)) {
      Success(:final value) => Result.success(value?.acceptsAccess ?? false),
      Failed(:final failure) => Result.failure(failure),
    };
  }
}
