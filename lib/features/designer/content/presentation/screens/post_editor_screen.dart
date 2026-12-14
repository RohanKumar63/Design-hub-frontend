import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/media/media_picker.dart';
import '../../../../../core/moderation/content_filter.dart';
import '../../../../../core/network/api_json.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/option_picker.dart';
import '../../domain/content_models.dart';
import '../widgets/editor_widgets.dart';

/// What an editor screen pops with, so the caller can refresh and say so.
enum EditorResult { saved, deleted }

/// Create Post (Figma 494:101) and Edit Post (494:211) in one screen:
/// [postId] `null` creates, otherwise edits that post (and can delete it).
class PostEditorScreen extends StatefulWidget {
  const PostEditorScreen({
    super.key,
    this.postId,
    this.repository,
    this.picker = const GalleryMediaPicker(),
  });

  final String? postId;

  /// `null` = the app-wide one from [Services] (mock or API).
  final ContentRepository? repository;
  final MediaPicker picker;

  @override
  State<PostEditorScreen> createState() => _PostEditorScreenState();
}

class _PostEditorScreenState extends State<PostEditorScreen> {
  static const _maxPhotos = 10;

  ContentRepository get _repository =>
      widget.repository ?? Services.instance.content;

  bool get _isEdit => widget.postId != null;

  late final Future<void> _ready = _load();
  final _caption = TextEditingController();
  EditorOptions _options = const EditorOptions(locations: [], products: []);
  List<DraftMedia> _media = [];
  int _cover = 0;
  int _preview = 0;
  List<String> _hashtags = [];
  String? _location;
  Audience _audience = Audience.public;
  List<String> _products = [];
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
          ? _repository.loadPost(widget.postId!)
          : Future<PostDraft?>.value(),
    ).wait;
    _options = options;
    if (draft != null) {
      _media = [...draft.media];
      _cover = draft.coverIndex;
      _hashtags = [...draft.hashtags];
      _location = draft.location;
      _audience = draft.audience;
      _products = [...draft.productIds];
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

  bool get _canSave =>
      _media.isNotEmpty && _caption.text.trim().isNotEmpty && !_busy;

  Future<void> _addPhotos() async {
    final room = _maxPhotos - _media.length;
    if (room <= 0) return _toast('You can add up to $_maxPhotos photos');
    try {
      final picked = await widget.picker.pickImages(limit: room);
      if (picked.isEmpty || !mounted) return;
      _change(() {
        _media = [..._media, ...picked.map(LocalMedia.new)];
        _preview = _media.length - picked.length;
      });
    } on MediaPickerException catch (e) {
      if (mounted) _toast(e.message);
    }
  }

  /// "Change Cover": on the cover → pick a new cover photo; on another
  /// photo → make it the cover.
  Future<void> _coverAction() async {
    if (_preview != _cover) return _change(() => _cover = _preview);
    try {
      final picked = await widget.picker.pickImages(limit: 1);
      if (picked.isEmpty || !mounted) return;
      _change(() {
        _media = [LocalMedia(picked.first), ..._media];
        _cover = 0;
        _preview = 0;
      });
    } on MediaPickerException catch (e) {
      if (mounted) _toast(e.message);
    }
  }

  void _remove(int index) => _change(() {
    _media = [..._media]..removeAt(index);
    if (_cover == index) {
      _cover = 0;
    } else if (_cover > index) {
      _cover--;
    }
    _preview = _preview.clamp(0, _media.isEmpty ? 0 : _media.length - 1);
  });

  Future<void> _pickLocation() async {
    final choice = await showOptionPicker(
      context,
      title: 'Tag Location',
      options: _options.locations,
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

  Future<void> _pickProducts() async {
    final ids = await showProductPicker(
      context,
      products: _options.products,
      selected: _products,
    );
    if (ids != null) _change(() => _products = ids);
  }

  Future<void> _save() async {
    if (!_canSave) {
      return _toast(
        _media.isEmpty ? 'Add at least one photo' : 'Write a caption',
      );
    }
    final filterError = ContentFilter.validateAll([
      ('Caption', _caption.text),
      ('Hashtags', _hashtags.join(' ')),
    ]);
    if (filterError != null) return _toast(filterError);
    setState(() => _busy = true);
    final draft = PostDraft(
      media: _media,
      coverIndex: _cover,
      caption: _caption.text.trim(),
      hashtags: _hashtags,
      location: _location,
      audience: _audience,
      productIds: _products,
    );
    try {
      if (_isEdit) {
        await _repository.updatePost(widget.postId!, draft);
      } else {
        await _repository.createPost(draft);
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
    if (!await confirmDelete(context, 'post') || !mounted) return;
    setState(() => _busy = true);
    try {
      await _repository.deletePost(widget.postId!);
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
                title: _isEdit ? 'Edit Post' : 'Create Post',
                actionLabel: _isEdit ? 'Save' : 'Post',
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
                              ? 'This post no longer exists.'
                              : 'Could not load the post.',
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _form() {
    final productCount = _products.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: [
        _MediaPreview(
          media: _media.isEmpty ? null : _media[_preview],
          isCover: _preview == _cover,
          isEdit: _isEdit,
          onAdd: _addPhotos,
          onRemove: _media.length > (_isEdit ? 1 : 0)
              ? () => _remove(_preview)
              : null,
          onCover: _media.isEmpty ? null : _coverAction,
        ),
        const SizedBox(height: 11),
        SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _media.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 5),
            itemBuilder: (_, i) => i == _media.length
                ? AddMediaTile(label: 'Add More', onTap: _addPhotos)
                : _Thumb(
                    media: _media[i],
                    selected: i == _preview,
                    isCover: i == _cover,
                    onTap: () => setState(() => _preview = i),
                  ),
          ),
        ),
        const SizedBox(height: 19),
        EditorLabel(
          'Caption',
          required: true,
          trailing: '${_caption.text.length}/$captionMaxLength',
        ),
        CaptionField(controller: _caption),
        const SizedBox(height: 17),
        const EditorLabel('Hashtags'),
        HashtagField(
          tags: _hashtags,
          onChanged: (t) => _change(() => _hashtags = t),
        ),
        const SizedBox(height: 21),
        SettingRow(
          icon: AppIcons.tag,
          label: 'Tag Products',
          value: productCount == 0 ? 'None' : '($productCount)',
          onTap: _pickProducts,
        ),
        const SizedBox(height: 8),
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
          const SizedBox(height: 37),
          DeleteOutlineButton(label: 'Delete Post', onTap: _delete),
        ],
      ],
    );
  }
}

/// Big picture (238 tall) with remove "x" and the cover button.
class _MediaPreview extends StatelessWidget {
  const _MediaPreview({
    required this.media,
    required this.isCover,
    required this.isEdit,
    required this.onAdd,
    required this.onRemove,
    required this.onCover,
  });

  final DraftMedia? media;
  final bool isCover;
  final bool isEdit;
  final VoidCallback onAdd;
  final VoidCallback? onRemove;
  final VoidCallback? onCover;

  @override
  Widget build(BuildContext context) {
    if (media == null) {
      return Semantics(
        button: true,
        label: 'Add photos',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onAdd,
          child: Container(
            height: 238,
            decoration: editorBox(),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppIcon(
                  AppIcons.imagePlus,
                  size: 36,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 10),
                Text(
                  'Add photos',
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
        height: 238,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DraftMediaImage(media),
            if (onRemove != null)
              Positioned(
                top: 10,
                right: 10,
                child: Tooltip(
                  message: 'Remove photo',
                  child: Material(
                    color: AppColors.surface,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onRemove,
                      child: const SizedBox(
                        width: 28,
                        height: 28,
                        child: Center(
                          child: AppIcon(
                            AppIcons.x,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (onCover != null)
              Positioned(
                right: 6,
                bottom: 14,
                child: Material(
                  color: AppColors.surface,
                  elevation: 2,
                  shadowColor: AppColors.shadow,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: onCover,
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: 38,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AppIcon(
                              AppIcons.camera,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isCover ? 'Change Cover' : 'Set as Cover',
                              style: AppText.body(
                                size: 10,
                                weight: FontWeight.w500,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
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

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.media,
    required this.selected,
    required this.isCover,
    required this.onTap,
  });

  final DraftMedia media;
  final bool selected;
  final bool isCover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: isCover ? 'Cover photo' : 'Photo',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 77,
          height: 76,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: selected
                ? Border.all(color: AppColors.primary, width: 2)
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(selected ? 4 : 6),
            child: Stack(
              fit: StackFit.expand,
              children: [
                DraftMediaImage(media),
                if (isCover)
                  Positioned(
                    left: 4,
                    bottom: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Cover',
                        style: AppText.body(
                          size: 10,
                          color: AppColors.onPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
