import '../../../../reels/presentation/widgets/reel_video.dart'
    show showVideoPreview;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/config/designer_config.dart';
import '../../../../../core/media/media_picker.dart';
import '../../../../../core/moderation/content_filter.dart';
import '../../../../../core/network/api_json.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/option_picker.dart';
import '../../domain/content_models.dart';
import '../widgets/editor_widgets.dart';
import 'post_editor_screen.dart' show EditorResult;

/// Create Reel (Figma 503:785) and Edit Reel in one screen: [reelId] `null`
/// creates, otherwise edits that reel (and can delete it).
class ReelEditorScreen extends StatefulWidget {
  const ReelEditorScreen({
    super.key,
    this.reelId,
    this.repository,
    this.picker = const GalleryMediaPicker(),
  });

  final String? reelId;

  /// `null` = the app-wide one from [Services] (mock or API).
  final ContentRepository? repository;
  final MediaPicker picker;

  @override
  State<ReelEditorScreen> createState() => _ReelEditorScreenState();
}

/// Editor tools. Trim, Filters, Text and Music were omitted: they
/// change the video file and need a video-processing SDK.
enum _Tool {
  cover('Cover', AppIcons.image);

  const _Tool(this.label, this.icon);

  final String label;
  final String icon;
}

class _ReelEditorScreenState extends State<ReelEditorScreen> {
  ContentRepository get _repository =>
      widget.repository ?? Services.instance.content;

  bool get _isEdit => widget.reelId != null;

  late final Future<void> _ready = _load();
  final _caption = TextEditingController();
  List<String> _locations = const [];
  PickedVideo? _video;
  String? _videoUrl;
  DraftMedia? _cover;
  Duration? _duration;
  List<String> _hashtags = [];
  String? _location;
  Audience _audience = Audience.public;
  bool _dirty = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _caption.addListener(() => setState(() => _dirty = true));
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final (options, draft) = await (
      _repository.loadEditorOptions(),
      _isEdit
          ? _repository.loadReel(widget.reelId!)
          : Future<ReelDraft?>.value(),
    ).wait;
    _locations = options.locations;
    if (draft != null) {
      _videoUrl = draft.videoUrl;
      _cover = draft.cover;
      _duration = draft.duration;
      _hashtags = [...draft.hashtags];
      _location = draft.location;
      _audience = draft.audience;
      _caption.text = draft.caption;
    } else {
      _location = options.locations.firstOrNull;
    }
    _dirty = false;
  }

  void _change(VoidCallback update) => setState(() {
    update();
    _dirty = true;
  });

  bool get _hasVideo => _video != null || _videoUrl != null;

  bool get _canSave => _hasVideo && _caption.text.trim().isNotEmpty && !_busy;

  Future<void> _pickVideo() async {
    final PickedVideo? video;
    try {
      video = await widget.picker.pickVideo();
    } on MediaPickerException catch (e) {
      if (mounted) _toast(e.message);
      return;
    }
    if (video == null || !mounted) return;
    // The server takes one MP4 / WebM up to 10 MB: say so now, not after
    // a long upload.
    final type = video.name.split('.').last.toLowerCase();
    if (video.name.contains('.') && !DesignerConfig.videoTypes.contains(type)) {
      _toast('Choose an MP4 or WebM video.');
      return;
    }
    if ((video.bytes ?? 0) > DesignerConfig.maxVideoBytes) {
      _toast('This video is over 10 MB. Choose a shorter one.');
      return;
    }
    // TODO(backend): the server reports the real length after upload.
    _change(() => _video = video);
  }

  Future<void> _pickCover() async {
    try {
      final picked = await widget.picker.pickImages(limit: 1);
      if (picked.isEmpty || !mounted) return;
      _change(() => _cover = LocalMedia(picked.first));
    } on MediaPickerException catch (e) {
      if (mounted) _toast(e.message);
    }
  }

  Future<void> _preview() async {
    final ok = await showVideoPreview(
      context,
      filePath: _video?.path,
      url: _videoUrl,
    );
    if (!ok && mounted) _toast('Pick a video to preview it.');
  }

  void _tool(_Tool tool) {
    if (tool == _Tool.cover) {
      _pickCover();
    }
  }

  Future<void> _pickLocation() async {
    final choice = await showOptionPicker(
      context,
      title: 'Tag Location',
      options: _locations,
      selected: _location,
    );
    if (choice != null) _change(() => _location = choice);
  }

  Future<void> _pickAudience() async {
    final choice = await showOptionPicker(
      context,
      title: 'Audience',
      options: [for (final a in Audience.values) a.label],
      selected: _audience.label,
    );
    if (choice == null) return;
    _change(
      () => _audience = Audience.values.firstWhere((a) => a.label == choice),
    );
  }

  Future<void> _save() async {
    if (!_canSave) {
      return _toast(!_hasVideo ? 'Select a video' : 'Write a caption');
    }
    final filterError = ContentFilter.validateAll([
      ('Caption', _caption.text),
      ('Hashtags', _hashtags.join(' ')),
    ]);
    if (filterError != null) return _toast(filterError);
    setState(() => _busy = true);
    final draft = ReelDraft(
      video: _video,
      videoUrl: _videoUrl,
      cover: _cover,
      duration: _duration,
      caption: _caption.text.trim(),
      hashtags: _hashtags,
      location: _location,
      audience: _audience,
    );
    try {
      if (_isEdit) {
        await _repository.updateReel(widget.reelId!, draft);
      } else {
        // TODO(confirm): "Next" may lead to a share/publish step later.
        await _repository.createReel(draft);
      }
      if (mounted) context.pop(EditorResult.saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      // The server's reason (file too big, wrong type, …) when it gave one.
      _toast(errorMessage(e, 'Could not save. Try again.'));
    }
  }

  Future<void> _delete() async {
    if (!await confirmDelete(context, 'reel') || !mounted) return;
    setState(() => _busy = true);
    try {
      await _repository.deleteReel(widget.reelId!);
      if (mounted) context.pop(EditorResult.deleted);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast('Could not delete. Try again.');
    }
  }

  Future<void> _back() async {
    if (_dirty && !await confirmDiscard(context)) return;
    if (mounted) context.pop();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String get _actionLabel => _isEdit ? 'Save' : 'Next';

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              EditorTopBar(
                title: _isEdit ? 'Edit Reel' : 'Create Reel',
                actionLabel: _actionLabel,
                busy: _busy,
                onBack: _back,
                onAction: _canSave ? _save : null,
              ),
              Expanded(
                child: FutureBuilder<void>(
                  future: _ready,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          snapshot.error is ContentNotFoundException
                              ? 'This reel no longer exists.'
                              : 'Could not load the reel.',
                          style: AppText.body(
                            size: 14,
                            color: AppColors.textHint,
                          ),
                        ),
                      );
                    }
                    return _form();
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: _BottomButton(
                  label: _isEdit ? 'Save Changes' : 'Next',
                  enabled: _canSave,
                  busy: _busy,
                  onTap: _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _form() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
      children: [
        Center(
          child: _VideoPreview(
            hasVideo: _hasVideo,
            videoName: _video?.name,
            cover: _cover,
            duration: _duration,
            onPickVideo: _pickVideo,
            onPlay: _preview,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final t in _Tool.values) ...[
              if (t != _Tool.values.first) const SizedBox(width: 8),
              Expanded(
                child: _ToolButton(
                  tool: t,
                  selected: t == _Tool.cover && _cover is LocalMedia,
                  onTap: () => _tool(t),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 28),
        EditorLabel(
          'Caption',
          required: true,
          trailing: '${_caption.text.length}/$captionMaxLength',
        ),
        CaptionField(controller: _caption),
        const SizedBox(height: 14),
        const EditorLabel('Hashtags'),
        HashtagField(
          tags: _hashtags,
          onChanged: (t) => _change(() => _hashtags = t),
        ),
        const SizedBox(height: 12),
        SettingRow(
          icon: AppIcons.mapPin,
          label: 'Tag Location',
          value: _location ?? 'None',
          onTap: _pickLocation,
        ),
        const SizedBox(height: 8),
        SettingRow(
          icon: AppIcons.users,
          label: 'Audience',
          value: _audience.label,
          onTap: _pickAudience,
        ),
        if (_isEdit) ...[
          const SizedBox(height: 28),
          DeleteOutlineButton(label: 'Delete Reel', onTap: _delete),
        ],
      ],
    );
  }
}

/// Portrait preview card: cover picture, play button, length, fullscreen.
/// Without a video it asks the designer to pick one.
class _VideoPreview extends StatelessWidget {
  const _VideoPreview({
    required this.hasVideo,
    required this.videoName,
    required this.cover,
    required this.duration,
    required this.onPickVideo,
    required this.onPlay,
  });

  final bool hasVideo;
  final String? videoName;
  final DraftMedia? cover;
  final Duration? duration;
  final VoidCallback onPickVideo;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    const width = 210.0;
    const height = 262.0;
    if (!hasVideo) {
      return Semantics(
        button: true,
        label: 'Select a video',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onPickVideo,
          child: Container(
            width: width,
            height: height,
            decoration: editorBox(),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppIcon(
                  AppIcons.circlePlay,
                  size: 40,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 10),
                Text(
                  'Select a video',
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (cover != null)
              DraftMediaImage(cover)
            else
              Container(
                color: AppColors.mediaBackground,
                alignment: Alignment.topCenter,
                padding: const EdgeInsets.all(12),
                child: Text(
                  videoName ?? 'Video',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppText.body(size: 11, color: AppColors.onScrimMuted),
                ),
              ),
            Center(
              child: Semantics(
                button: true,
                label: 'Play',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: onPlay,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.scrimStrong,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.onPrimary,
                        width: 1.5,
                      ),
                    ),
                    child: const Center(
                      child: AppIcon(
                        AppIcons.play,
                        size: 16,
                        color: AppColors.surface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (duration != null)
              Positioned(
                left: 8,
                bottom: 8,
                child: _Pill(Formatters.clock(duration!)),
              ),
            Positioned(
              right: 8,
              bottom: 8,
              child: Tooltip(
                message: 'Replace video',
                child: GestureDetector(
                  onTap: onPickVideo,
                  child: const AppIcon(
                    AppIcons.maximize,
                    size: 18,
                    color: AppColors.surface,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.scrimStrong,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: AppText.body(
          size: 10,
          weight: FontWeight.w500,
          color: AppColors.surface,
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.tool,
    required this.selected,
    required this.onTap,
  });

  final _Tool tool;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: tool.label,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.primaryLight : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 50,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcon(tool.icon, size: 18, color: AppColors.primary),
                const SizedBox(height: 4),
                Text(
                  tool.label,
                  style: AppText.body(size: 10, color: AppColors.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomButton extends StatelessWidget {
  const _BottomButton({
    required this.label,
    required this.enabled,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: enabled
            ? AppColors.primary
            : AppColors.primary.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onTap,
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: AppText.body(
                    size: 12,
                    weight: FontWeight.w600,
                    color: AppColors.surface,
                  ),
                ),
                const SizedBox(width: 8),
                const AppIcon(
                  AppIcons.arrowRight,
                  size: 16,
                  color: AppColors.surface,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
