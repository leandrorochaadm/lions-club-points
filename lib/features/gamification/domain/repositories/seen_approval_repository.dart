/// Keeps on the device, apart by member, the approved attendances already seen.
// REQ-080
abstract interface class SeenApprovalRepository {
  /// The attendance ids already seen by [memberId] on the device; null when the member never signed in on it.
  Set<String>? seenOf(String memberId);

  /// Replaces the attendance ids seen by [memberId] on the device with [ids].
  void save(String memberId, Set<String> ids);
}
