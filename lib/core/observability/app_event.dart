/// Closed catalog of product events.
///
/// It is an `enum` on purpose: renaming an event in PostHog breaks the funnel's
/// history, and loose strings spread across fifteen screens are exactly how
/// that happens. No screen ever spells an event name out.
///
/// What goes out is [name], written out below. Never change one of these values
/// without accepting that the old series stops adding up with the new one.
enum AppEvent {
  // ── Funnel A — club activation ───────────────────────────────────────────
  inviteOpened('invite_opened'),
  inviteValid('invite_valid'),
  inviteInvalid('invite_invalid'),
  accountCreated('account_created'),
  clubSignupStarted('club_signup_started'),
  clubCreated('club_created'),
  membersPasted('members_pasted'),
  membersImported('members_imported'),

  // ── Funnel B — logging a participation (the core one) ────────────────────
  participationStarted('participation_started'),
  participationTypeSelected('participation_type_selected'),
  participationAttendanceMarked('participation_attendance_marked'),
  participationSaved('participation_saved'),
  participationFailed('participation_failed'),
  quickMeetingCreated('quick_meeting_created'),
  participationCanceled('participation_canceled'),
  activityTypeCreated('activity_type_created'),
  activityTypeRestored('activity_type_restored'),

  // ── Funnel C — public reach ──────────────────────────────────────────────
  linkCopied('link_copied'),
  officerNoticeConfirmed('officer_notice_confirmed'),
  spreadsheetExported('spreadsheet_exported'),

  // ── Funnel D — PWA install ───────────────────────────────────────────────
  installOffered('install_offered'),
  installAccepted('install_accepted'),
  installDismissed('install_dismissed'),

  // ── Club administration ──────────────────────────────────────────────────
  yearClosed('year_closed'),
  accessCreated('access_created'),
  passwordReset('password_reset'),
  inviteGenerated('invite_generated'),
  loginSucceeded('login_succeeded'),
  loginFailed('login_failed'),
  passwordChanged('password_changed'),

  /// A failure **the user saw** — emitted by `AsyncView` and `SubmitBar`.
  ///
  /// The only shown-failure event in the catalog: what tells the cases apart is
  /// the `reason` property, not the event name. Four events measuring the same
  /// thing would force adding up four series by hand.
  errorShown('error_shown');

  const AppEvent(this.name);

  /// Name sent to PostHog.
  ///
  /// The field shadows the `name` that the `EnumName` extension would provide —
  /// on purpose: `AppEvent.participationSaved.name` returns
  /// `participation_saved`, never the Dart identifier, so the wrong name cannot
  /// be emitted by accident.
  final String name;
}
