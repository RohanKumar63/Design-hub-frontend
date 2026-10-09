import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../domain/support_content.dart';
import 'article_sheet.dart';

/// Admin icon keys → app icons. Unknown keys get the help icon, so a new key
/// from the admin panel never breaks the screen.
String supportTopicIcon(String key) => switch (key) {
  'calendar' => AppIcons.calendar,
  'store' => AppIcons.store,
  'grid' => AppIcons.layoutGrid,
  'image' => AppIcons.image,
  'user' => AppIcons.user,
  'lock' => AppIcons.lock,
  'bell' => AppIcons.bell,
  'payment' => AppIcons.creditCard,
  'star' => AppIcons.star,
  _ => AppIcons.circleHelp,
};

/// Row with a document icon and the article title; opens the article.
class ArticleRow extends StatelessWidget {
  const ArticleRow({
    super.key,
    required this.article,
    required this.repository,
  });

  final ArticleSummary article;
  final SupportRepository repository;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.articleLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showArticle(context, article.id, repository: repository),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const AppIcon(
                AppIcons.fileText,
                size: 16,
                color: AppColors.articleGreen,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  article.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w500,
                    color: AppColors.articleInk,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const AppIcon(
                AppIcons.chevronRight,
                size: 16,
                color: AppColors.articleMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
