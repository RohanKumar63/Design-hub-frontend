import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/content_models.dart';

/// Longest caption the backend accepts.
const int captionMaxLength = 2200;

/// Back · centred title · filled action ("Save", "Post", "Next").
/// [onAction] `null` shows the action disabled; [busy] shows a spinner.
class EditorTopBar extends StatelessWidget {
  const EditorTopBar({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onBack,
    required this.onAction,
    this.busy = false,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onBack;
  final VoidCallback? onAction;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            title,
            style: AppText.heading(
              size: 19,
              weight: FontWeight.w600,
              color: AppColors.bush,
              height: 22 / 19,
            ),
          ),
          Positioned(
            left: 6,
            child: IconButton(
              tooltip: 'Back',
              onPressed: onBack,
              icon: const AppIcon(
                AppIcons.chevronLeft,
                size: 25,
                color: AppColors.editorInk,
              ),
            ),
          ),
          Positioned(
            right: 18,
            child: Semantics(
              button: true,
              enabled: onAction != null && !busy,
              label: actionLabel,
              excludeSemantics: true,
              child: Material(
                color: onAction == null
                    ? AppColors.bush.withValues(alpha: 0.4)
                    : AppColors.bush,
                borderRadius: BorderRadius.circular(10),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: busy ? null : onAction,
                  child: SizedBox(
                    width: 80,
                    height: 38,
                    child: Center(
                      child: busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              actionLabel,
                              style: AppText.body(
                                size: 12,
                                weight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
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

/// Bold field label with an optional red "*" and a right-aligned [trailing].
class EditorLabel extends StatelessWidget {
  const EditorLabel(
    this.text, {
    super.key,
    this.required = false,
    this.trailing,
  });

  final String text;
  final bool required;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final style = AppText.body(
      size: 13,
      weight: FontWeight.w700,
      color: AppColors.editorInk,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 6),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: text,
                style: style,
                children: [
                  if (required)
                    TextSpan(
                      text: ' *',
                      style: style.copyWith(color: AppColors.editorDanger),
                    ),
                ],
              ),
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: AppText.body(size: 11, color: AppColors.editorMuted),
            ),
        ],
      ),
    );
  }
}

BoxDecoration editorBox() => BoxDecoration(
  color: AppColors.editorField,
  borderRadius: BorderRadius.circular(11),
  border: Border.all(color: AppColors.editorBorder),
);

/// Multi-line caption box (76 tall in the design, grows with the text).
class CaptionField extends StatelessWidget {
  const CaptionField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 10),
      decoration: editorBox(),
      child: TextField(
        controller: controller,
        minLines: 2,
        maxLines: 6,
        maxLength: captionMaxLength,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        style: AppText.body(size: 12, color: AppColors.editorInk),
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          counterText: '',
          hintText: 'Write a caption...',
          hintStyle: AppText.body(size: 12, color: AppColors.editorMuted),
        ),
      ),
    );
  }
}

/// Hashtag chips with an "x" each, plus a text box. Typing a space, comma or
/// Enter turns the word into a chip ("#Bridal" → "bridal").
class HashtagField extends StatefulWidget {
  const HashtagField({super.key, required this.tags, required this.onChanged});

  final List<String> tags;
  final ValueChanged<List<String>> onChanged;

  /// "#Bridal," → "bridal"; `null` when nothing usable is left.
  static String? clean(String raw) {
    final t = raw.replaceAll(RegExp(r'[#,\s]'), '').toLowerCase();
    return t.isEmpty ? null : t;
  }

  @override
  State<HashtagField> createState() => _HashtagFieldState();
}

class _HashtagFieldState extends State<HashtagField> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _commit(String raw) {
    final tag = HashtagField.clean(raw);
    _text.clear();
    if (tag == null || widget.tags.contains(tag)) return;
    widget.onChanged([...widget.tags, tag]);
  }

  void _onText(String value) {
    if (value.endsWith(' ') || value.endsWith(',')) _commit(value);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 45),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: editorBox(),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final tag in widget.tags)
            _Chip(
              tag: tag,
              onRemove: () =>
                  widget.onChanged(widget.tags.where((t) => t != tag).toList()),
            ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 80, maxWidth: 260),
            child: IntrinsicWidth(
              child: TextField(
                controller: _text,
                onChanged: _onText,
                onSubmitted: _commit,
                textInputAction: TextInputAction.done,
                style: AppText.body(size: 12, color: AppColors.editorInk),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: widget.tags.isEmpty
                      ? 'Add hashtags (e.g. #bridal, #lehenga)'
                      : 'Add more',
                  hintStyle: AppText.body(
                    size: 12,
                    color: AppColors.editorMuted,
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

class _Chip extends StatelessWidget {
  const _Chip({required this.tag, required this.onRemove});

  final String tag;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      padding: const EdgeInsets.only(left: 9, right: 4),
      decoration: BoxDecoration(
        color: AppColors.editorChip,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '#$tag',
            style: AppText.body(size: 11, color: AppColors.editorInk),
          ),
          Semantics(
            button: true,
            label: 'Remove #$tag',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onRemove,
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.all(3),
                child: AppIcon(
                  AppIcons.x,
                  size: 11,
                  color: AppColors.editorInk,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Tag Location   Indiranagar, Bangalore  ›" row.
class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label, $value',
      excludeSemantics: true,
      child: Material(
        color: AppColors.editorField,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: const BorderSide(color: AppColors.editorBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 50,
            child: Padding(
              padding: const EdgeInsets.only(left: 16, right: 12),
              child: Row(
                children: [
                  AppIcon(icon, size: 24, color: AppColors.editorInk),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w500,
                      color: AppColors.editorInk,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: AppText.body(
                        size: 11,
                        color: AppColors.editorMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const AppIcon(
                    AppIcons.chevronRight,
                    size: 18,
                    color: AppColors.editorMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Red outlined "Delete Post / Delete Reel" button (Edit screens).
class DeleteOutlineButton extends StatelessWidget {
  const DeleteOutlineButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.editorDanger),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 53,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppIcon(
                  AppIcons.trash2,
                  size: 20,
                  color: AppColors.editorDanger,
                ),
                const SizedBox(width: 11),
                Text(
                  label,
                  style: AppText.body(
                    size: 12,
                    weight: FontWeight.w600,
                    color: AppColors.editorDanger,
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

/// A draft picture: remote URL or just-picked bytes.
class DraftMediaImage extends StatelessWidget {
  const DraftMediaImage(this.media, {super.key, this.width, this.height});

  final DraftMedia? media;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return switch (media) {
      LocalMedia(:final image) => Image.memory(
        image.bytes,
        width: width,
        height: height,
        fit: BoxFit.cover,
      ),
      RemoteMedia(:final url) => AppImage(url, width: width, height: height),
      null => AppImage(null, width: width, height: height),
    };
  }
}

/// Tile with "+" and a label (Add More).
class AddMediaTile extends StatelessWidget {
  const AddMediaTile({
    super.key,
    required this.label,
    required this.onTap,
    this.size = 76,
  });

  final String label;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.editorField,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: size,
            height: size,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppIcon(
                  AppIcons.plus,
                  size: 20,
                  color: AppColors.editorInk,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: AppText.body(
                    size: 10,
                    weight: FontWeight.w500,
                    color: AppColors.editorInk,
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

/// Multi-select of the store's services ("Tag Products").
Future<List<String>?> showProductPicker(
  BuildContext context, {
  required List<TaggableProduct> products,
  required List<String> selected,
}) {
  return showModalBottomSheet<List<String>>(
    context: context,
    backgroundColor: AppColors.paper,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      final picked = {...selected};
      return StatefulBuilder(
        builder: (context, setSheet) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                child: Text(
                  'Tag Products',
                  style: AppText.heading(
                    size: 20,
                    weight: FontWeight.w700,
                    color: AppColors.bush,
                  ),
                ),
              ),
              if (products.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Add services to your store to tag them here.',
                    style: AppText.body(size: 13, color: AppColors.taupe),
                  ),
                ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final p in products)
                      CheckboxListTile(
                        value: picked.contains(p.id),
                        activeColor: AppColors.bush,
                        title: Text(
                          p.title,
                          style: AppText.body(
                            size: 14,
                            color: AppColors.editorInk,
                          ),
                        ),
                        onChanged: (on) => setSheet(
                          () => on == true
                              ? picked.add(p.id)
                              : picked.remove(p.id),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.bush,
                    ),
                    onPressed: () => Navigator.pop(context, [
                      for (final p in products)
                        if (picked.contains(p.id)) p.id,
                    ]),
                    child: const Text('Done'),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// "Discard changes?" confirm; true = leave without saving.
Future<bool> confirmDiscard(BuildContext context) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Discard changes?'),
      content: const Text('Your changes will not be saved.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Keep editing'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text(
            'Discard',
            style: TextStyle(color: AppColors.editorDanger),
          ),
        ),
      ],
    ),
  );
  return leave ?? false;
}

/// "Delete this post?" confirm; true = delete.
Future<bool> confirmDelete(BuildContext context, String what) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Delete this $what?'),
      content: Text(
        'It will be removed from your store. This cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text(
            'Delete',
            style: TextStyle(color: AppColors.editorDanger),
          ),
        ),
      ],
    ),
  );
  return sure ?? false;
}
