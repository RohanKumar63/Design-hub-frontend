import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../account/presentation/widgets/settings_widgets.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../data/mock_support_repository.dart';
import '../../domain/support_content.dart';
import '../widgets/support_widgets.dart';

/// DESIGNER: every help article, or those of one support topic.
/// Opened from "View All FAQs" and from the support topic rows.
// TODO(confirm): not in Figma yet; built from the article row style.
class FaqListScreen extends StatefulWidget {
  const FaqListScreen({
    super.key,
    this.topicId,
    this.repository = const MockSupportRepository(),
  });

  final String? topicId;
  final SupportRepository repository;

  @override
  State<FaqListScreen> createState() => _FaqListScreenState();
}

class _FaqListScreenState extends State<FaqListScreen> {
  late Future<(List<ArticleSummary>, String?)> _data = _fetch();
  final _search = TextEditingController();

  @override
  void didUpdateWidget(FaqListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The router reuses this page when only the topic changes.
    if (oldWidget.topicId != widget.topicId) {
      _search.clear();
      _data = _fetch();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Articles plus the topic title (for the heading), both from the backend.
  Future<(List<ArticleSummary>, String?)> _fetch() async {
    final articles = await widget.repository.loadArticles(
      topicId: widget.topicId,
    );
    String? topicTitle;
    if (widget.topicId != null) {
      final content = await widget.repository.loadSupportContent();
      for (final t in content.topics) {
        if (t.id == widget.topicId) topicTitle = t.title;
      }
    }
    return (articles, topicTitle);
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.editBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DesignerTopBar(
              leading: DesignerBackLink(
                onTap: () =>
                    popOr(context, () => context.go(AppRoutes.designerSupport)),
                color: AppColors.supportInk,
              ),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              avatarSize: 32,
            ),
            const Divider(
              height: 1,
              thickness: 1,
              color: AppColors.supportLine,
            ),
            Expanded(
              child: FutureBuilder<(List<ArticleSummary>, String?)>(
                future: _data,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const DesignerLoading(color: AppColors.supportInk);
                  }
                  if (snapshot.hasError) {
                    return DesignerMessage(
                      text: 'Could not load articles.',
                      actionLabel: 'Retry',
                      onAction: () => setState(() => _data = _fetch()),
                      color: AppColors.supportInk,
                    );
                  }
                  final (articles, topicTitle) = snapshot.requireData;
                  return ValueListenableBuilder(
                    valueListenable: _search,
                    builder: (context, value, _) {
                      final q = value.text.trim().toLowerCase();
                      final shown = q.isEmpty
                          ? articles
                          : articles
                                .where((a) => a.title.toLowerCase().contains(q))
                                .toList();
                      return ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          20,
                          20,
                          20,
                          designerNavClearance(context),
                        ),
                        children: [
                          Text(
                            'HELP & SUPPORT',
                            style: AppText.body(
                              size: 11,
                              weight: FontWeight.w700,
                              color: AppColors.supportMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            topicTitle ?? 'Frequently Asked Questions',
                            style: AppText.heading(
                              size: 26,
                              weight: FontWeight.w700,
                              color: AppColors.supportInk,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _SearchBox(controller: _search),
                          const SizedBox(height: 16),
                          if (shown.isEmpty)
                            DesignerMessage(
                              text: articles.isEmpty
                                  ? 'No articles yet.'
                                  : 'No articles match.',
                            )
                          else
                            for (final a in shown) ...[
                              ArticleRow(
                                article: a,
                                repository: widget.repository,
                              ),
                              const SizedBox(height: 8),
                            ],
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      style: AppText.body(size: 13, color: AppColors.articleInk),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        hintText: 'Search articles',
        hintStyle: AppText.body(size: 13, color: AppColors.articleMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.articleLine),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.articleLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.articleGreen),
        ),
      ),
    );
  }
}
