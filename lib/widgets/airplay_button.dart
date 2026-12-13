import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The system AirPlay route picker (AVRoutePickerView) on iOS.
///
/// Choosing a destination moves the whole app's audio, including books,
/// albums and radio, to that AirPlay device. On macOS, AirPlay output is
/// selected in the system Sound menu instead; other platforms show nothing.
class AirPlayButton extends StatelessWidget {
  static const viewType = 'com.crispstrobe.crisperplayer/airplay-route-picker';

  /// Size of the button's square tap target.
  final double size;

  /// Icon color; defaults to the surrounding icon color.
  final Color? color;

  const AirPlayButton({super.key, this.size = 48, this.color});

  static bool isSupported({TargetPlatform? platform, bool? isWeb}) =>
      !(isWeb ?? kIsWeb) &&
      (platform ?? defaultTargetPlatform) == TargetPlatform.iOS;

  @override
  Widget build(BuildContext context) {
    if (!isSupported()) return const SizedBox.shrink();
    final tint = color ?? IconTheme.of(context).color ?? Colors.black;
    final active = Theme.of(context).colorScheme.primary;
    return Tooltip(
      message: 'AirPlay',
      child: SizedBox.square(
        dimension: size,
        child: UiKitView(
          viewType: viewType,
          creationParams: {
            'tint': tint.toARGB32(),
            'activeTint': active.toARGB32(),
          },
          creationParamsCodec: const StandardMessageCodec(),
        ),
      ),
    );
  }
}
