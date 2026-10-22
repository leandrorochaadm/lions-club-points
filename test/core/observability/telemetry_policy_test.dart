import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/observability/event_props.dart';
import 'package:lions_club_points/core/observability/sentry_policy.dart';
import 'package:pocketbase/pocketbase.dart' show ClientException;
import 'package:sentry_flutter/sentry_flutter.dart';

void main() {
  group('failureReasonOf', () {
    test('the unexpected failure is the one that counts as a defect', () {
      expect(failureReasonOf(const UnexpectedFailure()), 'unexpected');
    });

    test('no network is the secretary out on the street, not our defect', () {
      expect(failureReasonOf(const NetworkFailure()), 'network');
    });

    test('business rules working carry the expected prefix', () {
      // A spike here signals usability, not a bug — and the prefix is what lets
      // the dashboard add them all up with one filter.
      expect(failureReasonOf(const YearClosed('2026-2027')), 'expected:year_closed');
      expect(failureReasonOf(const PermissionDenied()), 'expected:permission_denied');
      expect(failureReasonOf(const ClubBlocked()), 'expected:club_blocked');
      expect(failureReasonOf(const NotFound()), 'expected:not_found');
      expect(failureReasonOf(const InvalidInvite()), 'expected:invalid_invite');
      expect(failureReasonOf(const ActivityTypeLimitReached()), 'expected:type_limit');
      expect(failureReasonOf(const Duplicate('cnpj')), 'expected:duplicate');
      expect(failureReasonOf(const AccountTaken()), 'expected:number_taken');
      expect(failureReasonOf(const AccountHasClub()), 'expected:account_has_club');
      expect(failureReasonOf(const NoClubForAccount()), 'expected:no_club');
      expect(failureReasonOf(const ValidationFailure('x')), 'expected:invalid');
    });

    test('a wrong password is its own thing, and the login screen emits it', () {
      expect(failureReasonOf(const AuthFailure()), 'login_failed');
    });

    test('no reason carries the failure message — it is Portuguese, and it '
        'carries the year and the field name', () {
      for (final failure in <Failure>[
        const UnexpectedFailure(),
        const YearClosed('2026-2027'),
        const Duplicate('cnpj'),
        const NetworkFailure(),
      ]) {
        final reason = failureReasonOf(failure);
        expect(reason, isNot(contains(' ')));
        expect(reason, matches(RegExp(r'^[a-z_:]+$')));
        expect(failure.message, isNot(contains(reason)));
      }
    });
  });

  group('filterEvent — the safety net for what does not go through run()', () {
    SentryEvent eventOf(Object? throwable) => SentryEvent(throwable: throwable);

    test('the unexpected failure becomes an issue', () {
      expect(filterEvent(eventOf(const UnexpectedFailure()), screen: '/clube'), isNotNull);
      expect(filterEvent(eventOf(const UnexpectedException()), screen: '/clube'), isNotNull);
    });

    test('an expected failure coming through the zone is dropped', () {
      // Without this the table holds for half the paths only: `unwrap()` throws
      // `Failure`, and whatever escapes an unobserved async callback lands on
      // the dashboard with nobody having asked for it.
      expect(filterEvent(eventOf(const PermissionDenied()), screen: '/clube'), isNull);
      expect(filterEvent(eventOf(const YearClosed('2026-2027')), screen: '/clube'), isNull);
      expect(filterEvent(eventOf(const NetworkFailure()), screen: '/clube'), isNull);
      expect(filterEvent(eventOf(const PermissionDeniedException()), screen: '/clube'), isNull);
    });

    test('an error that is not ours goes out — it is a defect by definition', () {
      expect(filterEvent(eventOf(StateError('boom')), screen: '/clube'), isNotNull);
      expect(filterEvent(eventOf(null), screen: '/clube'), isNotNull);
    });

    test('the request url becomes the route pattern and the headers are wiped', () {
      final event = SentryEvent(
        throwable: const UnexpectedFailure(),
        request: SentryRequest(
          url: 'https://lions.app/c/modelo-7k2m/2026-2027/associado/uuid-1',
          queryString: 'convite=LIONS-7K2MPX',
          cookies: 'sb-access-token=eyJ',
          headers: {'Authorization': 'Bearer eyJ'},
        ),
      );

      final filtered = filterEvent(event, screen: '/c/:slug/:ano/associado/:id');

      final request = filtered!.request!;
      expect(request.url, endsWith('/c/:slug/:ano/associado/:id'));
      expect(request.url, isNot(contains('modelo-7k2m')));
      expect(request.queryString, isEmpty);
      expect(request.cookies, isEmpty);
      expect(request.headers, isEmpty);
    });
  });

  group('filterBreadcrumb — secondary net; the real one is the init', () {
    Breadcrumb crumbOf(String category) => Breadcrumb(category: category, message: 'Maria da Silva');

    test('console, http, xhr, fetch and interaction crumbs are dropped whole', () {
      // A Supabase URL carries `?id=eq.<uuid>`; a click crumb carries the label
      // of the widget touched — on an attendance list, the member's name.
      for (final category in ['console', 'http', 'xhr', 'fetch', 'ui.click', 'ui.input']) {
        expect(filterBreadcrumb(crumbOf(category), screen: '/clube'), isNull, reason: category);
      }
    });

    test('the navigation crumb is rewritten to the pattern', () {
      final crumb = Breadcrumb(
        category: 'navigation',
        message: 'https://lions.app/c/modelo-7k2m/2026-2027',
      );

      final filtered = filterBreadcrumb(crumb, screen: '/c/:slug/:ano')!;

      expect(filtered.message, 'screen changed');
      expect(filtered.data, {'screen': '/c/:slug/:ano'});
    });
  });

  group('filterEvent — PocketBase', () {
    const recordUrl = 'https://pb.lions.app/api/collections/club_invite/records/ab23cd';

    test('request URL, query and body are scrubbed', () {
      final event = SentryEvent(
        throwable: const UnexpectedFailure(),
        request: SentryRequest(
          url: recordUrl,
          queryString: "filter=club.slug%3D'modelo-7k2m'",
          data: {'claimed_by': 'u1'},
        ),
      );

      final filtered = filterEvent(event, screen: '/clube')!;

      expect(filtered.request!.url, isNot(contains('ab23cd')));
      expect(filtered.request!.url, endsWith('/clube'));
      expect(filtered.request!.queryString, isEmpty);
      expect(filtered.request!.data, isNull);
    });

    test('the ClientException text loses URL and body', () {
      final error = ClientException(
        url: Uri.parse("$recordUrl?filter=club.slug='modelo-7k2m'"),
        statusCode: 500,
        response: {'message': 'ab23cd modelo-7k2m'},
      );
      final event = SentryEvent(
        throwable: error,
        exceptions: [SentryException(type: 'ClientException', value: error.toString())],
      );

      final filtered = filterEvent(event, screen: '/clube')!;

      for (final e in filtered.exceptions!) {
        expect(e.value, isNot(contains('ab23cd')));
        expect(e.value, isNot(contains('modelo-7k2m')));
        expect(e.value, contains('500'));
      }
    });

    test('an expected ClientException is dropped', () {
      for (final status in [404, 429]) {
        final event = SentryEvent(throwable: ClientException(statusCode: status));
        expect(filterEvent(event, screen: '/clube'), isNull);
      }
    });
  });
}
