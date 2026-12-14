import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/app_links.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/contact_launcher.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../account/presentation/widgets/settings_widgets.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/support_content.dart';
import '../widgets/support_widgets.dart';

/// DESIGNER: Help & Support (Figma 125:1524). Every number, hour, topic and
/// article comes from the admin-managed [SupportRepository].
class ContactSupportScreen extends StatefulWidget {
  const ContactSupportScreen({
    super.key,
    this.repository,
    this.launcher = const UrlContactLauncher(),
  });

  /// `null` = the app-wide one from [Services] (mock or API).
  final SupportRepository? repository;
  final ContactLauncher launcher;

  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> {
  SupportRepository get _repository =>
      widget.repository ?? Services.instance.support;

  late Future<SupportContent> _content = _repository.loadSupportContent();

  void _retry() => setState(() => _content = _repository.loadSupportContent());

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _call(String phone) async {
    if (await widget.launcher.call(phone)) return;
    // No dialer (tablet, web): copy the number instead.
    await Clipboard.setData(ClipboardData(text: phone));
    if (mounted) _snack('Number copied: $phone');
  }

  Future<void> _email(String address) async {
    if (await widget.launcher.email(address, subject: 'Designer support')) {
      return;
    }
    await Clipboard.setData(ClipboardData(text: address));
    if (mounted) _snack('Email copied: $address');
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DesignerTopBar(
              leading: DesignerBackLink(
                onTap: () =>
                    popOr(context, () => context.go(AppRoutes.designerAccount)),
                color: AppColors.primary,
              ),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              avatarSize: 32,
            ),
            const Divider(height: 1, thickness: 1, color: AppColors.divider),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async {
                  _retry();
                  try {
                    await _content;
                  } catch (_) {
                    // The FutureBuilder shows the error state.
                  }
                },
                child: FutureBuilder<SupportContent>(
                  future: _content,
                  builder: (context, snapshot) {
                    final Widget body;
                    if (snapshot.connectionState != ConnectionState.done) {
                      body = const DesignerLoading(color: AppColors.primary);
                    } else if (snapshot.hasError) {
                      body = DesignerMessage(
                        text: 'Could not load support details.',
                        actionLabel: 'Retry',
                        onAction: _retry,
                        color: AppColors.primary,
                      );
                    } else {
                      body = _Content(
                        content: snapshot.requireData,
                        repository: _repository,
                        onCall: _call,
                        onEmail: _email,
                      );
                    }
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        20,
                        20,
                        20,
                        designerNavClearance(context),
                      ),
                      children: [
                        const _Title(),
                        const SizedBox(height: 18),
                        body,
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'HELP & SUPPORT',
          style: AppText.body(
            size: 11,
            weight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Contact Support',
          style: AppText.heading(
            size: 28,
            weight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Need help? Our support team is here to assist you.',
          style: AppText.body(size: 13, color: AppColors.textBody, height: 1.4),
        ),
      ],
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.content,
    required this.repository,
    required this.onCall,
    required this.onEmail,
  });

  final SupportContent content;
  final SupportRepository repository;
  final ValueChanged<String> onCall;
  final ValueChanged<String> onEmail;

  @override
  Widget build(BuildContext context) {
    final c = content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (c.phone.trim().isNotEmpty) ...[
          _CallCard(content: c, onCall: () => onCall(c.phone)),
          const SizedBox(height: 18),
        ],
        if (c.checklist.isNotEmpty) ...[
          _Checklist(intro: c.checklistIntro, items: c.checklist),
          const SizedBox(height: 18),
        ],
        if (c.topics.isNotEmpty) ...[
          const _SectionTitle('Common Support Topics'),
          const SizedBox(height: 12),
          for (final t in c.topics) ...[
            _TopicRow(
              topic: t,
              onTap: () => context.push(AppRoutes.designerFaqs(topicId: t.id)),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 10),
        ],
        if (c.featuredArticles.isNotEmpty) ...[
          Row(
            children: [
              const Expanded(child: _SectionTitle('Related Articles')),
              _ViewAll(onTap: () => context.push(AppRoutes.designerFaqs())),
            ],
          ),
          const SizedBox(height: 12),
          for (final a in c.featuredArticles) ...[
            ArticleRow(article: a, repository: repository),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 4),
        ],
        if (c.email.trim().isNotEmpty)
          _StillNeedHelp(
            onContact: () => onEmail(c.email),
            onWebsite: () async {
              final ok = await Services.instance.links.open(
                AppLinks.supportUrl,
              );
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('Could not open ${AppLinks.supportUrl}'),
                    ),
                  );
              }
            },
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.heading(
        size: 18,
        weight: FontWeight.w700,
        color: AppColors.primary,
      ),
    );
  }
}

class _ViewAll extends StatelessWidget {
  const _ViewAll({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'View All FAQs',
                style: AppText.body(
                  size: 11,
                  weight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 4),
              const AppIcon(
                AppIcons.arrowRight,
                size: 12,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CallCard extends StatelessWidget {
  const _CallCard({required this.content, required this.onCall});

  final SupportContent content;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final c = content;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: AppIcon(
                    AppIcons.phone,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Call Our Support Team',
                      style: AppText.heading(
                        size: 16,
                        weight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Speak directly with our support team for quick '
                      'assistance.',
                      style: AppText.body(
                        size: 11,
                        color: AppColors.textBody,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            label: 'Call ${c.phone}',
            excludeSemantics: true,
            child: Material(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.border),
              ),
              child: InkWell(
                onTap: onCall,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const AppIcon(
                        AppIcons.phoneCall,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.phone,
                              style: AppText.body(
                                size: 15,
                                weight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            if (c.phoneLabel.isNotEmpty) ...[
                              const SizedBox(height: 1),
                              Text(
                                c.phoneLabel,
                                style: AppText.body(
                                  size: 10,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (c.hours.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppIcon(
                  AppIcons.clock,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Support Hours',
                        style: AppText.body(
                          size: 12,
                          weight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        c.hours,
                        style: AppText.body(
                          size: 11,
                          color: AppColors.textBody,
                        ),
                      ),
                      if (c.hoursNote.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          c.hoursNote,
                          style: AppText.body(
                            size: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Checklist extends StatelessWidget {
  const _Checklist({required this.intro, required this.items});

  final String intro;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final body = AppText.body(size: 11, color: AppColors.textBody);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.errorBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '!',
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Helpful Information',
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
              ),
            ],
          ),
          if (intro.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(intro, style: body.copyWith(height: 1.4)),
          ],
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 5),
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(items[i], style: body)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({required this.topic, required this.onTap});

  final SupportTopic topic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              AppIcon(
                supportTopicIcon(topic.icon),
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.title,
                      style: AppText.body(
                        size: 13,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (topic.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        topic.subtitle,
                        style: AppText.body(
                          size: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const AppIcon(
                AppIcons.chevronRight,
                size: 14,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StillNeedHelp extends StatelessWidget {
  const _StillNeedHelp({required this.onContact, required this.onWebsite});

  final VoidCallback onContact;
  final VoidCallback onWebsite;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: AppIcon(
                AppIcons.circleHelp,
                size: 18,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Still need help?',
                  style: AppText.heading(
                    size: 14,
                    weight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Our support team is here for you.',
                  style: AppText.body(size: 11, color: AppColors.textBody),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: onWebsite,
                  child: Text(
                    AppLinks.supportUrl,
                    style: AppText.body(
                      size: 11,
                      weight: FontWeight.w600,
                      color: AppColors.primary,
                    ).copyWith(decoration: TextDecoration.underline),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onContact,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppIcon(
                      AppIcons.mail,
                      size: 14,
                      color: AppColors.onPrimary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Contact Support',
                      style: AppText.body(
                        size: 12,
                        weight: FontWeight.w700,
                        color: AppColors.surface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
