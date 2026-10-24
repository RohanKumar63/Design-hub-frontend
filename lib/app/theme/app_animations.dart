import 'package:flutter/widgets.dart';

/// Every animation duration and curve in the app, so they can be tuned in
/// one place. Keep them short (200–400 ms) and subtle.
abstract final class AppAnimations {
  /// Bottom bar / header sliding away and back while scrolling.
  static const Duration chromeHide = Duration(milliseconds: 250);
  static const Curve chromeCurve = Curves.easeOut;

  /// Scroll distance (logical px) before the bars react, so tiny scrolls do
  /// not make them flicker. Hiding needs a deliberate scroll down; any
  /// small scroll up brings them back.
  static const double hideAfterScroll = 24;
  static const double showAfterScroll = 6;

  /// Double-tap a feed photo: the big heart pops, holds, then fades.
  static const Duration likeBurst = Duration(milliseconds: 900);

  /// App start: the logo animation (2.4 s) plus a short hold, then fade.
  static const Duration splashHold = Duration(milliseconds: 2700);
  static const Duration splashFade = Duration(milliseconds: 350);

  /// Booking done: the success tick plays, holds, then the page shows.
  static const Duration successTick = Duration(milliseconds: 1500);
  static const Duration successFade = Duration(milliseconds: 300);

  /// The small like icon bumping when a like lands.
  static const Duration likeBump = Duration(milliseconds: 180);

  /// [duration], or zero when the device asks for reduced motion
  /// (Settings → Accessibility → Remove animations).
  static Duration of(BuildContext context, Duration duration) =>
      reduceMotion(context) ? Duration.zero : duration;

  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
