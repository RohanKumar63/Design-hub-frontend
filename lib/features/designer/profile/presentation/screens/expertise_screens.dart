import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/moderation/content_filter.dart';
import '../../../../../core/state/data_refresh.dart';
import '../../../../../core/widgets/discard_guard.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../domain/designer_profile_repository.dart';

DesignerProfileRepository get _repo => Services.instance.designerProfile;

/// Shared load / save logic for About Me and Skills.
abstract class _ExpertiseState<T extends StatefulWidget> extends State<T> {
  DesignerExpertise? original;
  DesignerExpertise? current;
  bool failed = false;
  bool saving = false;
  bool done = false;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() => failed = false);
    try {
      final e = await _repo.loadExpertise();
      if (!mounted) return;
      fill(e);
      setState(() {
        original = e;
        current = e;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  /// Put [e] into the form controllers.
  void fill(DesignerExpertise e) {}

  /// The form as a [DesignerExpertise].
  DesignerExpertise read();

  bool dirty() {
    final o = original;
    if (o == null || done) return false;
    final n = read();
    return n.about != o.about ||
        n.experienceYears != o.experienceYears ||
        n.awards != o.awards ||
        n.languages.join() != o.languages.join() ||
        n.skills.join() != o.skills.join() ||
        n.specializations.join() != o.specializations.join();
  }

  void leave() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) router.pop();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  /// Screen-specific validation before saving.
  String? validateDraft(DesignerExpertise draft) => null;

  Future<void> save() async {
    final draft = read();
    final validationError = validateDraft(draft);
    if (validationError != null) {
      setState(() => error = validationError);
      return;
    }
    final filterError = ContentFilter.validateAll([
      ('About section', draft.about),
      ('Awards', draft.awards),
      ('Skills', draft.skills.join(' ')),
      ('Specializations', draft.specializations.join(' ')),
    ]);
    if (filterError != null) {
      setState(() => error = filterError);
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final saved = await _repo.saveExpertise(draft);
      if (!mounted) return;
      original = saved;
      done = true;
      DataRefresh.instance.trigger();
      showPageToast(context, 'Saved. Clients see it on your store.');
      leave();
    } on ProfileException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget page({
    required String title,
    required String subtitle,
    required List<Widget> Function(DesignerExpertise e) form,
  }) {
    final e = current;
    return DiscardGuard(
      isDirty: dirty,
      onLeave: leave,
      child: SimplePage(
        title: title,
        subtitle: subtitle,
        inDesignerShell: true,
        onBack: () => leaveForm(context, isDirty: dirty(), onLeave: leave),
        bottom: e == null
            ? null
            : PageButton(label: 'Save', busy: saving, onPressed: save),
        children: [
          if (failed)
            PageCard(
              child: TextButton(
                onPressed: load,
                child: const Text('Could not load. Tap to retry.'),
              ),
            )
          else if (e == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            ...form(e),
            if (error != null) ...[
              const SizedBox(height: 8),
              Text(
                error!,
                style: AppText.body(size: 13, color: AppColors.error),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// DESIGNER: My Profile → About Me. Long introduction, years of
/// experience, languages and awards.
class AboutMeScreen extends StatefulWidget {
  const AboutMeScreen({super.key});

  @override
  State<AboutMeScreen> createState() => _AboutMeScreenState();
}

class _AboutMeScreenState extends _ExpertiseState<AboutMeScreen> {
  final _about = TextEditingController();
  final _years = TextEditingController();
  final _languages = TextEditingController();
  final _awards = TextEditingController();

  static const maxAbout = 1000;

  @override
  void fill(DesignerExpertise e) {
    _about.text = e.about;
    _years.text = '${e.experienceYears}';
    _languages.text = e.languages.join(', ');
    _awards.text = e.awards;
  }

  @override
  String? validateDraft(DesignerExpertise draft) {
    if (draft.about.trim().length < 30) {
      return 'Write at least 30 characters about your work.';
    }
    if (draft.experienceYears < 0 || draft.experienceYears > 60) {
      return 'Enter your years of experience (0–60).';
    }
    return null;
  }

  @override
  DesignerExpertise read() => current!.copyWith(
    about: _about.text.trim(),
    experienceYears: int.tryParse(_years.text.trim()) ?? -1,
    languages: _languages.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList(),
    awards: _awards.text.trim(),
  );

  @override
  void dispose() {
    for (final c in [_about, _years, _languages, _awards]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return page(
      title: 'About Me',
      subtitle: 'Tell clients about your journey, style and experience.',
      form: (_) => [
        TextField(
          controller: _about,
          minLines: 6,
          maxLines: 12,
          maxLength: maxAbout,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'About me',
            hintText: 'I started designing bridal wear in 2016…',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _years,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(2),
          ],
          decoration: const InputDecoration(labelText: 'Years of experience'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _languages,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Languages you speak',
            hintText: 'English, Hindi, Kannada',
            helperText: 'Separate with commas',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _awards,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Awards & press (optional)',
            alignLabelWithHint: true,
          ),
        ),
      ],
    );
  }
}

/// DESIGNER: My Profile → Skills & Specializations. List the skills and
/// specializations clients search for.
class SkillsScreen extends StatefulWidget {
  const SkillsScreen({super.key});

  @override
  State<SkillsScreen> createState() => _SkillsScreenState();
}

class _SkillsScreenState extends _ExpertiseState<SkillsScreen> {
  final _custom = TextEditingController();
  final _special = TextEditingController();
  List<String> _skills = [];
  List<String> _specializations = [];

  @override
  void fill(DesignerExpertise e) {
    _skills = List.of(e.skills);
    _specializations = List.of(e.specializations);
  }

  @override
  bool dirty() =>
      super.dirty() ||
      _custom.text.trim().isNotEmpty ||
      _special.text.trim().isNotEmpty;

  @override
  DesignerExpertise read() {
    final skills = List.of(_skills);
    final pendingSkill = _custom.text.trim();
    if (pendingSkill.isNotEmpty && !skills.contains(pendingSkill)) {
      skills.add(pendingSkill);
    }
    final specs = List.of(_specializations);
    final pendingSpec = _special.text.trim();
    if (pendingSpec.isNotEmpty && !specs.contains(pendingSpec)) {
      specs.add(pendingSpec);
    }
    return current!.copyWith(skills: skills, specializations: specs);
  }

  void _addCustom() {
    final s = _custom.text.trim();
    if (s.isEmpty || _skills.contains(s)) return;
    setState(() => _skills.add(s));
    _custom.clear();
  }

  void _addSpecial() {
    final s = _special.text.trim();
    if (s.isEmpty || _specializations.contains(s)) return;
    setState(() => _specializations.add(s));
    _special.clear();
  }

  @override
  void dispose() {
    _custom.dispose();
    _special.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return page(
      title: 'Skills & Specializations',
      subtitle: 'Clients search by these, so add everything you are great at.',
      form: (_) => [
        const PageSection('Skills'),
        if (_skills.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in _skills)
                InputChip(
                  label: Text(s),
                  onDeleted: () => setState(() => _skills.remove(s)),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _custom,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _addCustom(),
                decoration: const InputDecoration(
                  labelText: 'Add a skill',
                  hintText: 'e.g. Zardozi, Hand embroidery',
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(onPressed: _addCustom, child: const Text('Add')),
          ],
        ),
        const PageSection('Specializations'),
        if (_specializations.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in _specializations)
                InputChip(
                  label: Text(s),
                  onDeleted: () => setState(() => _specializations.remove(s)),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _special,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _addSpecial(),
                decoration: const InputDecoration(
                  labelText: 'Add a specialization',
                  hintText: 'e.g. Bridal lehengas',
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(onPressed: _addSpecial, child: const Text('Add')),
          ],
        ),
      ],
    );
  }
}
