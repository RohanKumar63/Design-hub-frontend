import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/app_image.dart';

/// Full-screen reel media: the [posterUrl] picture, with the [videoUrl]
/// playing over it once it has loaded.
///
/// It plays only while [active] (the page on screen) and while its screen is
/// visible: a hidden tab or a page pushed on top turns `TickerMode` off,
/// which pauses it, and so does the app going to the background. It loops,
/// and a tap pauses / resumes. With no video, or before it loads, or if it
/// fails, the poster stays.
class ReelVideo extends StatefulWidget {
  const ReelVideo({
    super.key,
    required this.posterUrl,
    required this.videoUrl,
    required this.active,
    this.semanticLabel,
    this.onDoubleTap,
  });

  final String? posterUrl;
  final String? videoUrl;
  final bool active;
  final String? semanticLabel;
  final VoidCallback? onDoubleTap;

  /// Off by default so widget tests never reach the video plugin; `main()`
  /// turns it on for the app.
  static bool enabled = false;

  /// Sound on/off for every reel, kept while the app runs (like Instagram).
  static final muted = ValueNotifier<bool>(false);

  @override
  State<ReelVideo> createState() => _ReelVideoState();
}

class _ReelVideoState extends State<ReelVideo> with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _pausedByUser = false;
  bool _foreground = true;

  String? get _url {
    if (!ReelVideo.enabled) return null;
    // Server videos come as `/api/...` paths: made absolute like pictures.
    final url = AppImage.resolve(widget.videoUrl);
    return url != null && url.startsWith('http') ? url : null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ReelVideo.muted.addListener(_applyVolume);
    _open();
  }

  @override
  void didUpdateWidget(ReelVideo old) {
    super.didUpdateWidget(old);
    if (old.videoUrl != widget.videoUrl) {
      _close();
      _open();
    }
    if (!widget.active) _pausedByUser = false;
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  Future<void> _open() async {
    final url = _url;
    if (url == null) return;
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
      // The login token (and ngrok header) for the server's own videos.
      httpHeaders: AppImage.headersFor(url) ?? const {},
    );
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      if (!mounted || _controller != controller) return;
      _applyVolume();
      setState(() => _ready = true);
      _sync();
    } catch (_) {
      // Network or codec problem: keep showing the poster.
    }
  }

  void _close() {
    _controller?.dispose();
    _controller = null;
    _ready = false;
  }

  void _applyVolume() => _controller?.setVolume(ReelVideo.muted.value ? 0 : 1);

  /// Plays only when this reel is on screen, its route / tab is visible and
  /// the app is in front, unless the viewer paused it.
  void _sync() {
    final c = _controller;
    if (c == null || !_ready) return;
    final visible = TickerMode.valuesOf(context).enabled;
    final play = widget.active && visible && _foreground && !_pausedByUser;
    if (play && !c.value.isPlaying) {
      c.play();
    } else if (!play && c.value.isPlaying) {
      c.pause();
    }
    // A reel scrolled away starts from the beginning next time.
    if (!widget.active && c.value.position > Duration.zero) {
      c.seekTo(Duration.zero);
    }
  }

  void _togglePause() {
    if (_controller == null || !_ready) return;
    setState(() => _pausedByUser = !_pausedByUser);
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ReelVideo.muted.removeListener(_applyVolume);
    _close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return GestureDetector(
      // The whole reel takes taps, also where the playing video (a native
      // texture) covers the poster: tap = pause, double tap = like.
      behavior: HitTestBehavior.opaque,
      onTap: _togglePause,
      onDoubleTap: widget.onDoubleTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppImage(widget.posterUrl, semanticLabel: widget.semanticLabel),
          if (c != null && _ready)
            FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: c.value.size.width,
                height: c.value.size.height,
                child: VideoPlayer(c),
              ),
            ),
          if (_pausedByUser)
            const Center(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.scrim,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: AppIcon(
                      AppIcons.play,
                      size: 34,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Round sound on/off button for the reel player (shared by every reel).
class ReelMuteButton extends StatelessWidget {
  const ReelMuteButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ReelVideo.muted,
      builder: (context, muted, _) => Semantics(
        button: true,
        label: muted ? 'Turn sound on' : 'Mute',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => ReelVideo.muted.value = !muted,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.scrim,
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: AppIcon(
                    muted ? AppIcons.volumeOff : AppIcons.volume,
                    size: 20,
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Plays a reel's video in a dialog before it is posted: the picked file
/// ([filePath]) or the uploaded video ([url]). Returns false when there is
/// nothing playable (or videos are off, as in tests).
Future<bool> showVideoPreview(
  BuildContext context, {
  String? filePath,
  String? url,
}) async {
  if (!ReelVideo.enabled) return false;
  final VideoPlayerController controller;
  if (filePath != null && filePath.isNotEmpty) {
    controller = VideoPlayerController.file(File(filePath));
  } else if (AppImage.resolve(url) case final u? when u.startsWith('http')) {
    controller = VideoPlayerController.networkUrl(
      Uri.parse(u),
      httpHeaders: AppImage.headersFor(u) ?? const {},
    );
  } else {
    return false;
  }
  await showDialog<void>(
    context: context,
    barrierColor: AppColors.scrimStrong,
    builder: (_) => _PreviewDialog(controller: controller),
  );
  await controller.dispose();
  return true;
}

class _PreviewDialog extends StatefulWidget {
  const _PreviewDialog({required this.controller});

  final VideoPlayerController controller;

  @override
  State<_PreviewDialog> createState() => _PreviewDialogState();
}

class _PreviewDialogState extends State<_PreviewDialog> {
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    c
        .initialize()
        .then((_) async {
          await c.setLooping(true);
          await c.play();
          if (mounted) setState(() => _ready = true);
        })
        .catchError((Object _) {
          if (mounted) setState(() => _failed = true);
        });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Dialog(
      backgroundColor: AppColors.mediaBackground,
      insetPadding: const EdgeInsets.all(20),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          AspectRatio(
            aspectRatio: _ready ? c.value.aspectRatio : 9 / 16,
            child: _failed
                ? const Center(
                    child: Text(
                      'Could not play this video.',
                      style: TextStyle(color: AppColors.onPrimary),
                    ),
                  )
                : !_ready
                ? const Center(child: CircularProgressIndicator())
                : GestureDetector(
                    onTap: () => setState(
                      () => c.value.isPlaying ? c.pause() : c.play(),
                    ),
                    child: VideoPlayer(c),
                  ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close, color: AppColors.onPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
