import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/core/widgets/content_width.dart';
import 'package:beacon_app/l10n/app_localizations.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

/// Asks where [address] is on the map, starting from [start], the facility's
/// present place. The pin stays in the middle and the map moves under it.
/// Null when the Beacon Admin changes their mind.
Future<LatLng?> showPinDialog(
  BuildContext context, {
  required String address,
  required LatLng start,
}) =>
    showDialog<LatLng>(
      context: context,
      builder: (_) => _PinDialog(address: address, start: start),
    );

class _PinDialog extends StatefulWidget {
  const _PinDialog({required this.address, required this.start});

  final String address;
  final LatLng start;

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  static const double _streetZoom = 15;

  late LatLng _center = widget.start;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: Text(l10n.reviewPinTitle),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              // Shrinks before the map does, so the largest text still leaves
              // a map to move.
              Flexible(
                child: SingleChildScrollView(
                  child: ContentWidth(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.address,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            l10n.reviewPinHint,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Stack(
                  children: [
                    // Google's own look, where every street and building has
                    // its name.
                    GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: widget.start,
                        zoom: _streetZoom,
                      ),
                      onCameraMove: (camera) => _center = camera.target,
                      myLocationButtonEnabled: false,
                      mapToolbarEnabled: false,
                      webGestureHandling: WebGestureHandling.greedy,
                    ),
                    // Its tip, not its middle, marks the spot.
                    IgnorePointer(
                      child: Center(
                        child: Padding(
                          padding:
                              const EdgeInsets.only(bottom: AppIconSize.hero),
                          child: Icon(
                            Icons.location_on,
                            size: AppIconSize.hero,
                            color: AppTheme.lightTheme.colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: ContentWidth(
                  maxWidth: ContentWidth.form,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(_center),
                    child: Text(l10n.reviewPinApprove),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
