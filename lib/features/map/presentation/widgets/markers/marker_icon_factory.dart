import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui show ImageByteFormat, PictureRecorder;

import 'package:beacon_app/core/services/accessibility_settings.dart';
import 'package:beacon_app/core/theme/theme.dart';
import 'package:beacon_app/features/map/constants/facility_categories.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

/// What a pin bitmap depends on from the screen, read once, before any marker
/// is drawn. Marker creation awaits between pins, and the screen that asked
/// can be gone by then (signing in or out replaces the whole shell), so the
/// factory never touches a [BuildContext] itself.
@immutable
class MarkerStyle {
  const MarkerStyle({required this.onDark, required this.devicePixelRatio});

  /// Reads [context] now, while it is certainly mounted.
  factory MarkerStyle.of(BuildContext context) => MarkerStyle(
        onDark: Theme.of(context).brightness == Brightness.dark,
        devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
      );

  /// Whether names are drawn for the dark map style.
  final bool onDark;

  final double devicePixelRatio;
}

/// Utility class for creating custom map markers.
///
/// Creates circular markers with icons based on facility category.
class MarkerUtils {
  static const double _markerSize = 100.0;
  static const double _baseFontSize = 24.0;
  static const double _nameAreaHeight = 120.0;
  static const double _horizontalPadding = 20.0;
  static const double _textPadding = 12.0;

  static final Map<String, BitmapDescriptor> _markerCache = {};

  /// Tests set this so markers skip rasterizing. Turning a picture into a
  /// bitmap waits on the real event loop, which a widget test's fake clock
  /// never runs, so marker creation would otherwise never finish there.
  @visibleForTesting
  static BitmapDescriptor? debugDescriptorOverride;

  /// Creates a custom marker for a facility. [primaryCategory] is a
  /// `category_broad` value; [showName] draws the label beneath the pin.
  static Future<BitmapDescriptor> createFacilityMarker(
    String name,
    bool isFavorite,
    String? primaryCategory,
    MarkerStyle style, {
    required bool showName,
  }) async {
    if (debugDescriptorOverride case final override?) return override;

    // A pin's name is drawn for the map style beneath it, and the whole pin
    // at the size the person asked for.
    final onDark = style.onDark;
    final scale = AccessibilitySettings().pinScale;
    final cacheKey =
        '${name}_${primaryCategory ?? 'default'}_${showName}_${onDark}_$scale';

    if (_markerCache.containsKey(cacheKey)) {
      return _markerCache[cacheKey]!;
    }

    final bytes = await facilityMarkerPng(
      primaryCategory,
      name: showName ? name : '',
      onDark: onDark,
    );

    final descriptor = BitmapDescriptor.bytes(
      bytes,
      imagePixelRatio: style.devicePixelRatio / scale,
    );

    _markerCache[cacheKey] = descriptor;
    return descriptor;
  }

  /// The facility pin bitmap as PNG: the category circle at the top center of
  /// a [facilityMarkerCanvasSize] canvas, with [name] (if any) beneath it.
  /// Shown at 1/devicePixelRatio scale, so the circle is ~33pt on a 3x phone.
  /// Also exported for the Claude Design map kit
  /// (tool/design/render_references_test.dart).
  static Future<Uint8List> facilityMarkerPng(
    String? primaryCategory, {
    String name = '',
    bool onDark = false,
  }) async {
    final canvasWidth = facilityMarkerCanvasSize.width;
    final markerX = (canvasWidth - _markerSize) / 2;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.save();
    canvas.translate(markerX, 0);
    _drawFacilityMarker(canvas, primaryCategory);
    canvas.restore();

    if (name.isNotEmpty) {
      _drawName(canvas, name, canvasWidth, onDark: onDark);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(
      facilityMarkerCanvasSize.width.ceil(),
      facilityMarkerCanvasSize.height.ceil(),
    );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  /// Pixel size of [facilityMarkerPng]'s canvas; the circle occupies the top
  /// [facilityMarkerCircleSize] px square, centered horizontally.
  static final Size facilityMarkerCanvasSize = Size(
    math.max(_markerSize, 200.0 + _horizontalPadding * 2),
    _markerSize + _nameAreaHeight,
  );
  static const double facilityMarkerCircleSize = _markerSize;

  /// Creates a cluster bubble showing the number of facilities grouped at a
  /// zoomed-out point. Cached per exact count.
  static Future<BitmapDescriptor> createClusterMarker(
    int count,
    MarkerStyle style,
  ) async {
    if (debugDescriptorOverride case final override?) return override;

    final onDark = style.onDark;
    final scale = AccessibilitySettings().pinScale;
    final cacheKey = 'cluster_${count}_${onDark}_$scale';
    if (_markerCache.containsKey(cacheKey)) {
      return _markerCache[cacheKey]!;
    }

    final bytes = await clusterMarkerPng(count, onDark: onDark);

    final descriptor = BitmapDescriptor.bytes(
      bytes,
      imagePixelRatio: style.devicePixelRatio / scale,
    );

    _markerCache[cacheKey] = descriptor;
    return descriptor;
  }

  /// The cluster bubble bitmap as PNG (square, centered on the point). Also
  /// exported for the Claude Design map kit.
  ///
  /// [onDark] rings the bubble in the dark map's own color: a white ring
  /// glares there.
  static Future<Uint8List> clusterMarkerPng(
    int count, {
    bool onDark = false,
  }) async {
    // Bubble grows with magnitude so large clusters read clearly.
    final double size = count < 10
        ? 90.0
        : count < 100
            ? 110.0
            : 130.0;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final center = Offset(size / 2, size / 2);
    final radius = size * 0.42;

    // Translucent halo.
    canvas.drawCircle(
      center,
      radius * 1.18,
      Paint()..color = AppColors.resedaGreen.withValues(alpha: 0.35),
    );
    // Main filled circle.
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = AppColors.resedaGreen,
    );
    // Border.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = onDark ? AppColors.darkBackground : Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    final label = count > 999 ? '999+' : '$count';
    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          color: Colors.white,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset((size - textPainter.width) / 2, (size - textPainter.height) / 2),
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.ceil(), size.ceil());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  /// Draws [text] under the pin: dark with a white halo on the light map,
  /// light with a dark halo on the dark one.
  static void _drawName(
    Canvas canvas,
    String text,
    double canvasWidth, {
    required bool onDark,
  }) {
    if (text.isEmpty) return;

    final halo = onDark ? AppColors.darkBackground : Colors.white;
    // Canvas-painted, so the family must be set explicitly — a bare
    // TextStyle falls back to SF Pro on iOS and Roboto on Android.
    final textStyle = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontFamilyFallback: AppTypography.fontFamilyFallback,
      color: onDark ? Colors.white : Colors.black,
      fontSize: _baseFontSize,
      fontWeight: FontWeight.w700,
      height: 1.1,
      shadows: [
        for (final offset in const [
          Offset(1, 1),
          Offset(-1, -1),
          Offset(1, -1),
          Offset(-1, 1),
        ])
          Shadow(color: halo, offset: offset, blurRadius: 3),
        Shadow(color: halo, blurRadius: 6),
      ],
    );

    final textPainter = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: TextDirection.ltr,
      maxLines: 4,
      textAlign: TextAlign.center,
    );

    final maxTextWidth = canvasWidth - _horizontalPadding * 2;

    textPainter.layout(maxWidth: maxTextWidth);

    final textX = (canvasWidth - textPainter.width) / 2;
    const textY = _markerSize + _textPadding;

    textPainter.paint(canvas, Offset(textX, textY));
  }

  static void _drawFacilityMarker(Canvas canvas, String? category) {
    const center = Offset(_markerSize / 2, _markerSize / 2);
    const radius = _markerSize * 0.4;

    // Shadow
    canvas.drawCircle(
      center + const Offset(2, 2),
      radius,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
        ..style = PaintingStyle.fill,
    );

    // Main circle
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = getColorForCategory(category)
        ..style = PaintingStyle.fill,
    );

    // Border
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Icon
    final icon = getIconForCategory(category);
    final textPainter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: _markerSize * 0.45,
          fontFamily: icon.fontFamily,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (_markerSize - textPainter.width) / 2,
        (_markerSize - textPainter.height) / 2,
      ),
    );
  }

  /// Returns the icon for one of the [FacilityCategories] group names.
  static IconData getIconForCategory(String? category) {
    switch (category) {
      case FacilityCategories.groupHealthCare:
        return Icons.medical_services;
      case FacilityCategories.groupMentalHealth:
        return Icons.psychology;
      case FacilityCategories.groupBasicNeeds:
        return Icons.volunteer_activism;
      case FacilityCategories.groupHousingShelter:
        return Icons.night_shelter;
      case FacilityCategories.groupFamilyCommunity:
        return Icons.diversity_3;
      case FacilityCategories.groupMoneyJobsLegal:
        return Icons.work;
      default:
        return Icons.place;
    }
  }

  /// Returns the color for one of the [FacilityCategories] group names.
  ///
  /// Uses the [AppColors] category palette as the single source of truth.
  /// Pins keep the default, fixed colors in both modes; icons and labels in
  /// the widget tree pass the theme's [brightness], which lightens the four
  /// tones that would otherwise sink into navy.
  static Color getColorForCategory(
    String? category, {
    Brightness brightness = Brightness.light,
  }) {
    final onDark = brightness == Brightness.dark;
    switch (category) {
      case FacilityCategories.groupHealthCare:
        return onDark ? AppColors.healthCareOnDark : AppColors.healthCare;
      case FacilityCategories.groupMentalHealth:
        return onDark ? AppColors.mentalHealthOnDark : AppColors.mentalHealth;
      case FacilityCategories.groupBasicNeeds:
        return AppColors.basicNeeds;
      case FacilityCategories.groupHousingShelter:
        return AppColors.housingShelter;
      // The two newest groups took over the last two colors, whose token
      // names predate them.
      case FacilityCategories.groupFamilyCommunity:
        return onDark
            ? AppColors.specializedServicesOnDark
            : AppColors.specializedServices;
      case FacilityCategories.groupMoneyJobsLegal:
        return AppColors.communityResources;
      default:
        return onDark
            ? AppColors.categoryFallbackOnDark
            : AppColors.categoryFallback;
    }
  }

  static void clearCache() {
    _markerCache.clear();
  }
}
