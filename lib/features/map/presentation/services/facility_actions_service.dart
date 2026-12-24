import 'dart:async';

import 'package:beacon_app/core/services/guest_mode_service.dart';
import 'package:beacon_app/core/services/zip_code_service.dart';
import 'package:beacon_app/core/widgets/facility_correction_dialog.dart';
import 'package:beacon_app/core/widgets/facility_rating_dialog.dart';
import 'package:beacon_app/core/widgets/sign_in_prompt_dialog.dart';
import 'package:beacon_app/features/manage/presentation/widgets/access_request_dialog.dart';
import 'package:beacon_app/features/map/domain/models/facility_model.dart';
import 'package:beacon_app/features/map/presentation/providers/facility_provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// What someone can do with a facility, shared by the map's cards and a
/// facility's own page. Each needs an account, so a guest is offered sign-in
/// instead.
abstract final class FacilityActionsService {
  /// The provider flips the heart and notifies whoever shows it.
  static void toggleFavorite(BuildContext context, String facilityId) {
    if (_askGuestToSignIn(context)) return;
    unawaited(context.read<FacilityProvider>().toggleFavorite(facilityId));
  }

  /// "Already visited? Rate your experience".
  static void rate(BuildContext context, Facility facility) {
    if (_askGuestToSignIn(context)) return;
    showFacilityRatingDialog(context, facility: facility);
  }

  /// "Incorrect info? Submit corrections".
  static void correct(BuildContext context, Facility facility) {
    if (_askGuestToSignIn(context)) return;
    showFacilityCorrectionDialog(context, facility: facility);
  }

  /// "Are you a facility admin?".
  static void askToManage(BuildContext context, Facility facility) {
    if (_askGuestToSignIn(context)) return;
    showAccessRequestDialog(
      context,
      facilityId: facility.id,
      facilityName: facility.name,
    );
  }

  /// Where a facility's distance is measured from: the saved location, GPS or
  /// ZIP code, not the middle of the map. Null when none is saved, since the
  /// map's own default is nowhere the person said they are.
  static LatLng? get distanceOrigin {
    final location = ZipCodeService();
    return location.zipCode?.isNotEmpty ?? false
        ? LatLng(location.latitude, location.longitude)
        : null;
  }

  static bool _askGuestToSignIn(BuildContext context) {
    if (!context.read<GuestModeService>().isGuest) return false;
    showSignInPromptDialog(context);
    return true;
  }
}
