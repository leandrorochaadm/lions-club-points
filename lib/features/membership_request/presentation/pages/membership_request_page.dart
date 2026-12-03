import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/keys/membership_request_keys.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/presentation/widgets/club_lookup_section.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';

/// "Criar cadastro" screen. Public: whoever opens it has no account yet.
class MembershipRequestPage extends StatefulWidget {
  const MembershipRequestPage({super.key});

  @override
  State<MembershipRequestPage> createState() => _MembershipRequestPageState();
}

class _MembershipRequestPageState extends State<MembershipRequestPage> {
  final _formKey = GlobalKey<FormState>();

  /// Chosen city, used by the next parts of the form.
  // ignore: unused_field
  City? _city;

  /// Chosen club, used to send the membership request.
  // ignore: unused_field
  CityClub? _club;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: S.membershipRequestTitle,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: KeyedSubtree(
          key: MembershipRequestKeys.form,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClubLookupSection(
                  onCityChanged: (city) => setState(() => _city = city),
                  onClubChanged: (club) => setState(() => _club = club),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
