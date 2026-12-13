import 'package:go_router/go_router.dart';

/// Pages that [location] stacks, in order, with the pages inside the bottom bar shells laid out flat.
List<RouteMatch> pageMatches(GoRouter router, String location) =>
    _flatten(router.configuration.findMatch(Uri.parse(location)).matches);

/// Whether [location] is the root of a tab of a bottom bar: the only page of its branch.
///
/// A tab root has no page below it; the system back opens the home tab, and the back arrow uses
/// `Routes.parentOf`.
bool isTabRoot(GoRouter router, String location) {
  final matches = router.configuration.findMatch(Uri.parse(location)).matches;
  return matches.length == 1 && matches.single is ShellRouteMatch && pageMatches(router, location).length == 1;
}

List<RouteMatch> _flatten(List<RouteMatchBase> matches) => [
  for (final match in matches)
    if (match is ShellRouteMatch) ..._flatten(match.matches) else if (match is RouteMatch) match,
];
