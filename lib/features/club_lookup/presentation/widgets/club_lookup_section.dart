import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys/membership_request_keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/utils/input_masks.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/domain/usecases/validate_club_choice.dart';
import 'package:lions_club_points/features/club_lookup/presentation/club_choice_error_label.dart';
import 'package:lions_club_points/features/club_lookup/presentation/providers/club_lookup_providers.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';
import 'package:lions_club_points/features/location/domain/entities/zip_code.dart';
import 'package:lions_club_points/features/location/presentation/providers/location_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppSpacing, AppTextField, StaggeredEntrance, ThemeContext;

/// Club part of the membership request: the zip code finds the state and city, whose clubs are listed.
class ClubLookupSection extends ConsumerStatefulWidget {
  const ClubLookupSection({this.onCityChanged, this.onClubChanged, super.key});

  final ValueChanged<City?>? onCityChanged;
  final ValueChanged<CityClub?>? onClubChanged;

  @override
  ConsumerState<ClubLookupSection> createState() => _ClubLookupSectionState();
}

class _ClubLookupSectionState extends ConsumerState<ClubLookupSection> {
  static final RegExp _nonDigits = RegExp('[^0-9]');
  static const _validateClubChoice = ValidateClubChoice();

  final _zipCodeController = _ZipCodeController();
  final _cityFieldKey = GlobalKey<FormFieldState<City>>();
  final _clubFieldKey = GlobalKey<FormFieldState<CityClub>>();
  City? _city;
  CityClub? _club;
  bool _searching = false;
  Failure? _zipCodeFailure;
  // The person left the zip code field or submitted it, so its warning may show.
  bool _zipCodeDone = false;
  int _lookupId = 0;

  @override
  void dispose() {
    _zipCodeController.dispose();
    super.dispose();
  }

  void _onZipCodeChanged(String? text) {
    final digits = (text ?? '').replaceAll(_nonDigits, '');
    if (!_zipCodeController.registerDigits(digits)) return;

    // Any answer still on the way belongs to the previous zip code.
    _lookupId++;
    final hadCity = _city != null;
    // REQ-008: a new city starts without a club.
    final hadClub = _club != null;
    setState(() {
      _city = null;
      _club = null;
      _searching = false;
      _zipCodeFailure = null;
      _zipCodeDone = false;
    });
    if (hadCity) widget.onCityChanged?.call(null);
    if (hadClub) widget.onClubChanged?.call(null);
    if (digits.length == ZipCode.digitCount) _findCity(digits);
  }

  void _onZipCodeDone() {
    setState(() => _zipCodeDone = true);
    final digits = _zipCodeController.text.replaceAll(_nonDigits, '');
    final incomplete = digits.isNotEmpty && digits.length < ZipCode.digitCount;
    // The use case answers an incomplete zip code without any lookup.
    if (incomplete && _zipCodeFailure == null) _findCity(digits);
  }

  // REQ-005: a found zip code fills the state and city, showing that it is loading meanwhile.
  Future<void> _findCity(String digits) async {
    final lookupId = ++_lookupId;
    setState(() => _searching = digits.length == ZipCode.digitCount);
    final result = await ref.read(findCityByZipCodeProvider)(digits);
    if (!mounted || lookupId != _lookupId) return;

    // REQ-005: only the City is kept; the zip code never leaves its text field.
    final city = result.valueOrNull;
    setState(() {
      _city = city;
      _searching = false;
      // REQ-007: a zip code that is not found is warned in its own field.
      _zipCodeFailure = result.failureOrNull;
    });
    if (city == null) return;
    // A warning already on screen goes away once the city arrives.
    if (_cityFieldKey.currentState?.hasError ?? false) _cityFieldKey.currentState!.validate();
    widget.onCityChanged?.call(city);
  }

  // REQ-008: a single club is chosen; choosing another replaces it.
  void _onClubChosen(CityClub club) {
    setState(() => _club = club);
    widget.onClubChanged?.call(club);
    if (_clubFieldKey.currentState?.hasError ?? false) _clubFieldKey.currentState!.validate();
  }

  @override
  Widget build(BuildContext context) {
    final city = _city;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s16,
      children: [
        StaggeredEntrance(
          index: 0,
          enabled: true,
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: (hasFocus) {
              if (!hasFocus) _onZipCodeDone();
            },
            child: AppTextField(
              key: MembershipRequestKeys.zipCode,
              controller: _zipCodeController,
              // `hintText` of AppTextField would also replace the label.
              decoration: InputDecoration(
                labelText: S.zipCode,
                hintText: S.zipCodeHint,
                errorText: _zipCodeDone ? _zipCodeFailure?.message : null,
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [Masks.zipCode],
              onChanged: _onZipCodeChanged,
              onSubmitted: (_) => _onZipCodeDone(),
            ),
          ),
        ),
        FormField<City>(
          key: _cityFieldKey,
          // REQ-006: the domain decides; the field only shows the warning.
          validator: (_) => _validateClubChoice(city: _city)?.label,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s16,
            children: [
              StaggeredEntrance(
                index: 1,
                enabled: true,
                child: _FilledField(key: MembershipRequestKeys.state, label: S.state, value: _city?.stateCode),
              ),
              StaggeredEntrance(
                index: 2,
                enabled: true,
                child: _FilledField(
                  key: MembershipRequestKeys.city,
                  label: S.city,
                  value: _city?.name,
                  loading: _searching,
                  errorText: field.errorText,
                ),
              ),
            ],
          ),
        ),
        if (city != null)
          StaggeredEntrance(
            index: 3,
            enabled: true,
            child: AsyncView<List<CityClub>>(
              // A new city starts a new view: the list fading out would keep the form field key in use.
              key: ValueKey(city.ibgeCode),
              value: ref.watch(cityClubsProvider(city.ibgeCode)),
              onRetry: () => ref.invalidate(cityClubsProvider(city.ibgeCode)),
              loading: const ListSkeleton(rows: 2, shrinkWrap: true),
              data: _buildClubs,
            ),
          ),
      ],
    );
  }

  // REQ-008: the clubs of the city, in the order given by the domain.
  Widget _buildClubs(List<CityClub> clubs) {
    return KeyedSubtree(
      key: MembershipRequestKeys.clubs,
      child: FormField<CityClub>(
        key: _clubFieldKey,
        validator: (_) => _validateClubChoice(city: _city, cityClubs: clubs, club: _club)?.label,
        builder: (field) {
          final theme = Theme.of(field.context);
          final errorText = field.errorText;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s8,
            children: [
              Text(S.yourClub, style: theme.textTheme.titleSmall),
              // REQ-009: a city without any club in the app is warned in place of the options.
              if (clubs.isEmpty)
                const StaggeredEntrance(
                  index: 0,
                  enabled: true,
                  child: KeyedSubtree(
                    key: MembershipRequestKeys.noClubInCity,
                    child: EmptyView(icon: Icons.location_city_outlined, title: S.noClubInCity),
                  ),
                )
              else
                RadioGroup<String>(
                  groupValue: _club?.id,
                  onChanged: (id) => _onClubChosen(clubs.firstWhere((club) => club.id == id)),
                  child: Column(
                    children: [
                      for (final (index, club) in clubs.indexed)
                        StaggeredEntrance(
                          index: index,
                          enabled: true,
                          child: RadioListTile<String>(
                            key: MembershipRequestKeys.club(club.id),
                            value: club.id,
                            title: Text(club.name),
                          ),
                        ),
                    ],
                  ),
                ),
              AnimatedSize(
                duration: field.context.duration((motion) => motion.medium),
                curve: field.context.motion.enter,
                alignment: Alignment.topLeft,
                child: errorText == null
                    ? const SizedBox.shrink()
                    : Text(errorText, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Remembers the last typed digits, so that the zip code stays inside its field.
class _ZipCodeController extends TextEditingController {
  String _digits = '';

  /// Returns `false` when [digits] did not change (submit and save repeat the value).
  bool registerDigits(String digits) {
    if (digits == _digits) return false;
    _digits = digits;
    return true;
  }
}

/// Read-only field filled by the lookup, with a transition when its content changes.
class _FilledField extends StatelessWidget {
  const _FilledField({required this.label, required this.value, this.loading = false, this.errorText, super.key});

  static const double _progressSize = 16;
  static const double _progressStroke = 2;

  static void _ignoreTap() {}

  final String label;
  final String? value;
  final bool loading;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: context.duration((motion) => motion.medium),
      switchInCurve: context.motion.enter,
      child: AppTextField(
        key: ValueKey((value, loading)),
        initialValue: value,
        readOnly: true,
        // Without `onTap` AppTextField paints a read-only field as disabled.
        onTap: _ignoreTap,
        showClearButton: false,
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          hintText: loading ? S.searchingCity : null,
          suffixIcon: loading
              ? const Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: SizedBox.square(
                    dimension: _progressSize,
                    child: CircularProgressIndicator(strokeWidth: _progressStroke),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
