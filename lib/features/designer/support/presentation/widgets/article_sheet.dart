import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../domain/support_content.dart';

/// Opens a help article as a pop-up card (Figma 125:1324).
Future<void> showArticle(
  BuildContext context,
  String articleId, {
  required SupportRepository repository,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (_) => ArticleDialog(articleId: articleId, repository: repository),
  );
}

class ArticleDialog extends StatefulWidget {
  const ArticleDialog({
    super.key,
    required this.articleId,
    required this.repository,
  });

  final String articleId;
  final SupportRepository repository;

  @override
  State<ArticleDialog> createState() => _ArticleDialogState();
}

class _ArticleDialogState extends State<ArticleDialog> {
  late Future<SupportArticle?> _article = _fetch();

  /// The answer given; `null` until the designer taps Yes or No.
  bool? _helpful;

  Future<SupportArticle?> _fetch() =>
      widget.repository.loadArticle(widget.articleId);

  Future<void> _answer(bool helpful) async {
    if (_helpful != null) return;
    setState(() => _helpful = helpful);
    try {
      await widget.repository.sendArticleFeedback(
        widget.articleId,
        helpful: helpful,
      );
    } catch (_) {
      // Feedback is best effort; let them try again.
      if (mounted) setState(() => _helpful = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.articleLine),
      ),
      child: FutureBuilder<SupportArticle?>(
        future: _article,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const DesignerLoading(color: AppColors.articleGreen);
          }
          if (snapshot.hasError) {
            return DesignerMessage(
              text: 'Could not load this article.',
              actionLabel: 'Retry',
              onAction: () => setState(() => _article = _fetch()),
              color: AppColors.articleGreen,
            );
          }
          final a = snapshot.data;
          if (a == null) {
            return DesignerMessage(
              text: 'This article is no longer available.',
              actionLabel: 'Close',
              onAction: () => Navigator.of(context).pop(),
              color: AppColors.articleGreen,
            );
          }
          return _Body(article: a, helpful: _helpful, onAnswer: _answer);
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.article,
    required this.helpful,
    required this.onAnswer,
  });

  final SupportArticle article;
  final bool? helpful;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    final a = article;
    const divider = Divider(
      height: 1,
      thickness: 1,
      color: AppColors.articleLine,
    );
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                // Room for the close button.
                padding: const EdgeInsets.only(right: 28),
                child: Text(
                  a.title,
                  style: AppText.heading(
                    size: 22,
                    weight: FontWeight.w900,
                    color: AppColors.articleInk,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (a.summary.isNotEmpty) ...[
                Text(
                  a.summary,
                  style: AppText.body(
                    size: 13,
                    color: AppColors.articleBody,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                'Last updated: ${Formatters.dateMedium(a.updatedAt)}',
                style: AppText.body(size: 11, color: AppColors.articleMuted),
              ),
              const SizedBox(height: 10),
              divider,
              const SizedBox(height: 10),
              if (a.steps.isNotEmpty) ...[
                Text(
                  'Step-by-Step Guide',
                  style: AppText.heading(
                    size: 18,
                    weight: FontWeight.w800,
                    color: AppColors.articleGreen,
                  ),
                ),
                for (var i = 0; i < a.steps.length; i++) ...[
                  const SizedBox(height: 18),
                  _Step(number: i + 1, step: a.steps[i]),
                ],
                const SizedBox(height: 10),
              ],
              if (a.tip?.trim().isNotEmpty ?? false) ...[
                _Tip(text: a.tip!.trim()),
                const SizedBox(height: 10),
              ],
              divider,
              const SizedBox(height: 10),
              _Feedback(helpful: helpful, onAnswer: onAnswer),
            ],
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).pop(),
            icon: const AppIcon(
              AppIcons.x,
              size: 18,
              color: AppColors.articleMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.step});

  final int number;
  final ArticleStep step;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(
            color: AppColors.articleTint,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '$number',
              style: AppText.body(
                size: 15,
                weight: FontWeight.w700,
                color: AppColors.articleGreen,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                step.title,
                style: AppText.heading(
                  size: 16,
                  weight: FontWeight.w700,
                  color: AppColors.articleInk,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                step.body,
                style: AppText.body(
                  size: 12,
                  color: AppColors.articleBody,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.articleTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: AppColors.articleTintStrong,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: AppIcon(
                AppIcons.lightbulb,
                size: 16,
                color: AppColors.articleGreen,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Good to Know',
                  style: AppText.heading(
                    size: 14,
                    weight: FontWeight.w800,
                    color: AppColors.articleGreen,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: AppText.body(
                    size: 12,
                    color: AppColors.articleBody,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.helpful, required this.onAnswer});

  final bool? helpful;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    final answered = helpful != null;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                answered
                    ? 'Thanks for your feedback!'
                    : 'Was this article helpful?',
                style: AppText.heading(
                  size: 14,
                  weight: FontWeight.w800,
                  color: AppColors.articleInk,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Your feedback helps us improve.',
                style: AppText.body(size: 11, color: AppColors.articleMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _FeedbackButton(
          icon: AppIcons.thumbsUp,
          label: 'Yes',
          // Before an answer "Yes" is the highlighted one, as in the design.
          selected: helpful ?? true,
          answered: answered,
          onTap: answered ? null : () => onAnswer(true),
        ),
        const SizedBox(width: 8),
        _FeedbackButton(
          icon: AppIcons.thumbsDown,
          label: 'No',
          selected: helpful == false,
          answered: answered,
          onTap: answered ? null : () => onAnswer(false),
        ),
      ],
    );
  }
}

class _FeedbackButton extends StatelessWidget {
  const _FeedbackButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.answered,
    required this.onTap,
  });

  final String icon;
  final String label;
  final bool selected;
  final bool answered;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.articleGreen : AppColors.articleBody;
    return Semantics(
      button: true,
      selected: answered && selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.articleTint : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: selected ? null : Border.all(color: AppColors.articleLine),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(icon, size: 14, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppText.body(
                  size: 12,
                  weight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
