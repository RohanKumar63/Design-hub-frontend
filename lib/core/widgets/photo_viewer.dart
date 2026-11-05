import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import '../constants/app_icons.dart';
import 'app_icon.dart';
import 'app_image.dart';

/// Opens [photos] full screen at [initialIndex]: swipe between them,
/// pinch or double-tap to zoom, "x" or back to close.
Future<void> showPhotoViewer(
  BuildContext context, {
  required List<String> photos,
  int initialIndex = 0,
  String? title,
}) {
  if (photos.isEmpty) return Future.value();
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: AppColors.mediaBackground,
      pageBuilder: (_, _, _) => PhotoViewer(
        photos: photos,
        initialIndex: initialIndex.clamp(0, photos.length - 1),
        title: title,
      ),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

/// Full-screen photo pager on a dark background.
class PhotoViewer extends StatefulWidget {
  const PhotoViewer({
    super.key,
    required this.photos,
    this.initialIndex = 0,
    this.title,
  });

  final List<String> photos;
  final int initialIndex;

  /// Shown on top with the counter, e.g. the collection name.
  final String? title;

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  /// One per photo, so a zoomed photo resets when you swipe away.
  late final _zooms = [
    for (final _ in widget.photos) TransformationController(),
  ];
  bool _zoomed = false;
  TapDownDetails? _doubleTap;

  static const _doubleTapScale = 2.5;

  @override
  void dispose() {
    _pages.dispose();
    for (final z in _zooms) {
      z.dispose();
    }
    super.dispose();
  }

  void _onPage(int i) {
    _zooms[_index].value = Matrix4.identity();
    setState(() {
      _index = i;
      _zoomed = false;
    });
  }

  void _onZoom(int i) {
    final zoomed = _zooms[i].value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
  }

  /// Double tap: zoom in on the tapped spot, or back out.
  void _toggleZoom() {
    final zoom = _zooms[_index];
    if (_zoomed) {
      zoom.value = Matrix4.identity();
    } else {
      final p = _doubleTap?.localPosition ?? Offset.zero;
      zoom.value = Matrix4.identity()
        ..translateByDouble(
          -p.dx * (_doubleTapScale - 1),
          -p.dy * (_doubleTapScale - 1),
          0,
          1,
        )
        ..scaleByDouble(_doubleTapScale, _doubleTapScale, 1, 1);
    }
    _onZoom(_index);
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final pad = MediaQuery.paddingOf(context);
    return Material(
      color: AppColors.mediaBackground,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            // A zoomed photo pans instead of turning the page.
            physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
            onPageChanged: _onPage,
            itemCount: photos.length,
            itemBuilder: (_, i) => GestureDetector(
              onDoubleTapDown: (d) => _doubleTap = d,
              onDoubleTap: _toggleZoom,
              child: InteractiveViewer(
                transformationController: _zooms[i],
                minScale: 1,
                maxScale: 5,
                onInteractionEnd: (_) => _onZoom(i),
                child: SizedBox.expand(
                  child: AppImage(
                    photos[i],
                    fit: BoxFit.contain,
                    semanticLabel: 'Photo ${i + 1} of ${photos.length}',
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: pad.top + 8,
            left: 16,
            right: 8,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.title case final title?
                          when title.isNotEmpty)
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 15,
                            weight: FontWeight.w600,
                            color: AppColors.onPrimary,
                          ),
                        ),
                      if (photos.length > 1)
                        Text(
                          '${_index + 1} / ${photos.length}',
                          style: AppText.body(
                            size: 12,
                            color: AppColors.onScrimMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                _RoundButton(
                  icon: AppIcons.x,
                  label: 'Close',
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          if (photos.length > 1 && !_zoomed) ...[
            if (_index > 0)
              Positioned(
                left: 8,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _RoundButton(
                    icon: AppIcons.chevronLeft,
                    label: 'Previous photo',
                    onTap: () => _go(_index - 1),
                  ),
                ),
              ),
            if (_index < photos.length - 1)
              Positioned(
                right: 8,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _RoundButton(
                    icon: AppIcons.chevronRight,
                    label: 'Next photo',
                    onTap: () => _go(_index + 1),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  void _go(int i) => _pages.animateToPage(
    i,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.scrim,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: AppIcon(icon, size: 22, color: AppColors.onPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
