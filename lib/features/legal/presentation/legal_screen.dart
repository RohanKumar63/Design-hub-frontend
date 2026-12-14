import 'package:flutter/material.dart';

import '../../../app/di/services.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/config/app_links.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/simple_page.dart';
import '../domain/legal.dart';

/// Terms & Conditions / Privacy Policy. Customers: `/legal/terms`,
/// `/legal/privacy` (sign-up, Data & Privacy). Designers:
/// `/legal/designer-terms`, `/legal/designer-privacy` (designer sign-up,
/// My Profile). Works signed out.
class LegalScreen extends StatefulWidget {
  const LegalScreen({super.key, required this.doc});

  final LegalDoc doc;

  @override
  State<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends State<LegalScreen> {
  late Future<LegalDocument> _doc = Services.instance.legal.load(widget.doc);

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: widget.doc.title,
      children: [
        AsyncView<LegalDocument>(
          future: _doc,
          onRetry: () =>
              setState(() => _doc = Services.instance.legal.load(widget.doc)),
          builder: (context, d) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Last updated ${Formatters.dateMedium(d.updatedAt)}',
                style: AppText.body(size: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              for (final s in d.sections) ...[
                Text(
                  s.heading,
                  style: AppText.body(
                    size: 15,
                    weight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.body,
                  style: AppText.body(
                    size: 14,
                    color: AppColors.textBody,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
              ],
              PageCard(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    InfoRow(
                      icon: AppIcons.externalLink,
                      title: 'View Online',
                      detail: AppLinks.legalUrl(widget.doc),
                      onTap: () => _openUrl(
                        context,
                        AppLinks.legalUrl(widget.doc),
                      ),
                    ),
                    const Divider(),
                    InfoRow(
                      icon: AppIcons.circleHelp,
                      title: 'Help & Support',
                      detail: AppLinks.supportUrl,
                      onTap: () => _openUrl(context, AppLinks.supportUrl),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final opened = await Services.instance.links.open(url);
    if (!opened && context.mounted) {
      showPageToast(context, 'Could not open $url');
    }
  }
}
