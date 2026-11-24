import 'package:flutter/material.dart';

import '../../../../../core/media/media_picker.dart';
import '../../../../../core/widgets/confirm_dialog.dart';
import '../../../content/domain/content_models.dart';
import '../../domain/designer_portfolio.dart';

/// Largest picture the portfolio accepts.
const maxPortfolioImageBytes = 5 * 1024 * 1024;

void _toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Lets the designer choose any number of pictures; ones over 5 MB are
/// skipped with a message.
Future<List<LocalMedia>> pickPortfolioImages(
  BuildContext context,
  MediaPicker picker,
) async {
  final List<PickedImage> picked;
  try {
    // No portfolio limit; this only caps one trip to the gallery.
    picked = await picker.pickImages(limit: 50);
  } on MediaPickerException catch (e) {
    if (context.mounted) _toast(context, e.message);
    return const [];
  }
  final ok = picked.where((p) => p.sizeInBytes <= maxPortfolioImageBytes);
  if (ok.length < picked.length && context.mounted) {
    _toast(context, 'Images over 5 MB were skipped');
  }
  return ok.map(LocalMedia.new).toList();
}

/// Asks for a new name and saves it. Returns the renamed category, or
/// `null` when cancelled or it failed (a message is shown).
Future<PortfolioCategory?> renamePortfolioCategory(
  BuildContext context,
  DesignerPortfolioRepository repository,
  PortfolioCategory category,
) async {
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _RenameDialog(initial: category.title),
  );
  final clean = name?.trim() ?? '';
  if (clean.isEmpty || clean == category.title) return null;
  try {
    return await repository.renameCategory(category.id, clean);
  } on DuplicateCategoryException {
    if (context.mounted) {
      _toast(context, 'You already have a category named "$clean".');
    }
  } catch (_) {
    if (context.mounted) _toast(context, 'Could not rename. Try again.');
  }
  return null;
}

/// Confirms and deletes. Returns true when the category was deleted.
Future<bool> deletePortfolioCategory(
  BuildContext context,
  DesignerPortfolioRepository repository,
  PortfolioCategory category,
) async {
  final count = category.photoCount;
  final ok = await showConfirmDialog(
    context,
    title: 'Delete "${category.title}"?',
    message:
        'The category and its $count ${count == 1 ? 'image' : 'images'} '
        'will be removed from your collection.',
    confirmLabel: 'Delete',
    cancelLabel: 'Cancel',
    destructive: true,
  );
  if (!ok) return false;
  try {
    await repository.deleteCategory(category.id);
    return true;
  } catch (_) {
    if (context.mounted) _toast(context, 'Could not delete. Try again.');
    return false;
  }
}

/// Owns its text controller, so it is disposed only after the dialog's
/// closing animation (disposing it right after `showDialog` returns breaks
/// the still-visible text field).
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename category'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: maxPortfolioTitle,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(hintText: 'Category name'),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
