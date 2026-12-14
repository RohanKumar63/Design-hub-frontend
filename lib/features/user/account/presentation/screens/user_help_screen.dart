import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/api_config.dart';
import '../../../../../core/config/app_features.dart';
import '../../../../../core/config/app_links.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/content/app_photos.dart';
import '../../../../../core/utils/contact_launcher.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/user_account.dart';
import '../widgets/account_widgets.dart';

/// Icon for a backend FAQ `icon` name; unknown names get a help icon, so
/// a new one added by the admin never breaks the page.
String helpFaqIcon(String? key) => switch (key) {
  'calendar' => AppIcons.calendarDays,
  'store' => AppIcons.store,
  'location' => AppIcons.mapPin,
  'star' => AppIcons.star,
  'profile' => AppIcons.user,
  'payment' => AppIcons.creditCard,
  'security' => AppIcons.shieldCheck,
  _ => AppIcons.circleHelp,
};

/// USER: Help & Support (Figma 788:21688), opened from Profile → Help &
/// Support. Searchable FAQs (answers open in a sheet), ways to contact
/// support, and a feedback form. Content is admin-managed.
class UserHelpScreen extends StatefulWidget {
  const UserHelpScreen({
    super.key,
    this.repository,
    this.launcher = const UrlContactLauncher(),
  });

  /// `null` = the app-wide one from [Services] (mock or API).
  final UserAccountRepository? repository;
  final ContactLauncher launcher;

  @override
  State<UserHelpScreen> createState() => _UserHelpScreenState();
}

class _UserHelpScreenState extends State<UserHelpScreen> {
  UserAccountRepository get _repository =>
      widget.repository ?? Services.instance.userAccount;

  HelpContent? _content;
  bool _failed = false;
  String _query = '';
  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final content = await _repository.loadHelp();
      if (mounted) setState(() => _content = content);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  List<HelpFaq> _faqs(HelpContent content) {
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      return content.faqs
          .where(
            (f) =>
                f.question.toLowerCase().contains(q) ||
                f.answer.toLowerCase().contains(q),
          )
          .toList();
    }
    return _showAll
        ? content.faqs
        : content.faqs.take(featuredFaqCount).toList();
  }

  void _openFaq(HelpFaq faq) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBox(helpFaqIcon(faq.icon)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      faq.question,
                      style: AppText.heading(
                        size: 17,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                faq.answer,
                style: AppText.body(
                  size: 13.5,
                  color: AppColors.textBody,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              AccountButton(
                label: 'Got it',
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Opens the dialer / mail app; copies the value when there is none.
  Future<void> _contact(String value, {required bool phone}) async {
    final opened = phone
        ? await widget.launcher.call(value)
        : await widget.launcher.email(value, subject: 'Flaunze support');
    if (opened || !mounted) return;
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) {
      accountToast(context, '${phone ? 'Number' : 'Email'} copied: $value');
    }
  }

  Future<void> _openSupportWeb() async {
    final opened = await Services.instance.links.open(AppLinks.supportUrl);
    if (!opened && mounted) {
      accountToast(context, 'Could not open ${AppLinks.supportUrl}');
    }
  }

  Future<void> _feedback() async {
    final message = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _FeedbackSheet(),
    );
    if (message == null || !mounted) return;
    try {
      await _repository.sendFeedback(message);
      if (mounted) accountToast(context, 'Thanks for your feedback!');
    } on AccountException catch (e) {
      if (mounted) accountToast(context, e.message);
    } catch (_) {
      if (mounted) accountToast(context, 'Could not send. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = _content;
    return AccountPage(
      art: Positioned(
        top: 0,
        right: 0,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: const AppImage(
            AppPhotos.helpPortrait,
            width: 104,
            height: 128,
            alignment: Alignment(0, -0.5),
          ),
        ),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 6, right: 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Help & Support',
                style: AppText.heading(
                  size: 25,
                  weight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'We’re here to help you.',
                style: AppText.body(size: 13.5, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 5),
              Text(
                'Find answers, get support and resolve your queries.',
                style: AppText.body(
                  size: 11.5,
                  color: AppColors.textSecondary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _SearchBox(onChanged: (q) => setState(() => _query = q)),
        const SizedBox(height: 20),
        if (content == null)
          AccountLoad(failed: _failed, onRetry: _load)
        else
          ..._body(content),
      ],
    );
  }

  List<Widget> _body(HelpContent content) {
    final faqs = _faqs(content);
    final searching = _query.trim().isNotEmpty;
    final canExpand = !searching && content.faqs.length > featuredFaqCount;
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              'Frequently Asked Questions',
              style: AppText.heading(
                size: 17,
                weight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (canExpand)
            Semantics(
              button: true,
              label: _showAll ? 'Show fewer questions' : 'View All questions',
              excludeSemantics: true,
              child: InkWell(
                onTap: () => setState(() => _showAll = !_showAll),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Text(
                        _showAll ? 'Show Less' : 'View All',
                        style: AppText.body(
                          size: 11,
                          weight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 3),
                      const AppIcon(
                        AppIcons.chevronRight,
                        size: 13,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (faqs.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'No answers match "${_query.trim()}". Try another word or '
            'contact support below.',
            style: AppText.body(
              size: 12.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ),
      for (final faq in faqs) ...[
        _FaqRow(faq: faq, onTap: () => _openFaq(faq)),
        const SizedBox(height: 6),
      ],
      const SizedBox(height: 14),
      Text(
        'Contact Support',
        style: AppText.heading(
          size: 17,
          weight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      const SizedBox(height: 10),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (content.email.isNotEmpty) ...[
              Expanded(
                child: _ContactCard(
                  icon: AppIcons.mail,
                  title: 'Email Support',
                  lines: [content.email],
                  onTap: () => _contact(content.email, phone: false),
                ),
              ),
            ],
            if (content.phone.isNotEmpty) ...[
              if (content.email.isNotEmpty) const SizedBox(width: 6),
              Expanded(
                child: _ContactCard(
                  icon: AppIcons.phone,
                  title: 'Call Us',
                  lines: [content.phone, content.hours],
                  onTap: () => _contact(content.phone, phone: true),
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 10),
      AccountCard(
        children: [
          AccountRow(
            icon: AppIcons.externalLink,
            title: 'Support Website',
            subtitle: AppLinks.supportUrl,
            headingTitle: true,
            onTap: () => _openSupportWeb(),
          ),
        ],
      ),
      if (ApiConfig.useMockData || widget.repository != null) ...[
        const SizedBox(height: 20),
        Text(
          'Send Feedback',
          style: AppText.heading(
            size: 17,
            weight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        AccountCard(
          children: [
            AccountRow(
              icon: AppIcons.fileText,
              title: 'Share Your Feedback',
              subtitle: 'Help us improve your experience',
              headingTitle: true,
              onTap: _feedback,
            ),
          ],
        ),
      ],
    ];
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            const AppIcon(AppIcons.search, size: 18, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: AppText.body(size: 12.5, color: AppColors.textPrimary),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: AppFeatures.instance.booking
                      ? 'Search for help (e.g. booking, designers, account)'
                      : 'Search for help (e.g. designers, coins, account)',
                  hintStyle: AppText.body(
                    size: 11.5,
                    color: AppColors.textSecondary,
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

class _FaqRow extends StatelessWidget {
  const _FaqRow({required this.faq, required this.onTap});

  final HelpFaq faq;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: faq.question,
      excludeSemantics: true,
      child: Material(
        color: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
            child: Row(
              children: [
                IconBox(helpFaqIcon(faq.icon), size: 36, iconSize: 19),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    faq.question,
                    style: AppText.body(size: 12, color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(width: 6),
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.icon,
    required this.title,
    required this.lines,
    required this.onTap,
  });

  final String icon;
  final String title;
  final List<String> lines;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title, ${lines.join(', ')}',
      excludeSemantics: true,
      child: Material(
        color: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconBox(icon, size: 34, iconSize: 18),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: AppText.heading(
                          size: 12,
                          weight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                for (final line in lines)
                  // An email or number stays on one line (shrinks to fit).
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      line,
                      style: AppText.body(
                        size: 10,
                        color: AppColors.textSecondary,
                        height: 1.35,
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

/// Owns its text controller (disposed with the sheet); pops the message.
class _FeedbackSheet extends StatefulWidget {
  const _FeedbackSheet();

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final empty = _text.text.trim().isEmpty;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Share Your Feedback',
              style: AppText.heading(
                size: 20,
                weight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tell us what is working and what we can do better.',
              style: AppText.body(size: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _text,
              autofocus: true,
              minLines: 4,
              maxLines: 6,
              maxLength: maxFeedbackLength,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              style: AppText.body(size: 13.5, color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Write your feedback...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Opacity(
              opacity: empty ? 0.5 : 1,
              child: AccountButton(
                label: 'Send Feedback',
                onTap: empty
                    ? null
                    : () => Navigator.pop(context, _text.text.trim()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
