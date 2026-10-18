import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/contact_launcher.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../domain/designer_booking_repository.dart';

/// DESIGNER: Booking details → View Profile. The client's contact details
/// and every booking they made with this designer.
class ClientProfileScreen extends StatefulWidget {
  const ClientProfileScreen({
    super.key,
    required this.clientName,
    this.contacts = const UrlContactLauncher(),
  });

  final String clientName;
  final ContactLauncher contacts;

  @override
  State<ClientProfileScreen> createState() => _ClientProfileScreenState();
}

class _ClientProfileScreenState extends State<ClientProfileScreen> {
  DesignerBookingRepository get _repo => Services.instance.designerBookings;
  late Future<ClientProfile?> _client = _repo.loadClient(widget.clientName);

  Future<void> _open(Future<bool> launch, String fallback) async {
    if (!await launch && mounted) showPageToast(context, fallback);
  }

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Client Profile',
      inDesignerShell: true,
      children: [
        AsyncView<ClientProfile?>(
          future: _client,
          onRetry: () =>
              setState(() => _client = _repo.loadClient(widget.clientName)),
          isEmpty: (c) => c == null,
          emptyMessage: 'This client has no bookings with you.',
          builder: (context, client) {
            final c = client!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageCard(
                  child: Row(
                    children: [
                      ClipOval(
                        child: AppImage(c.avatarUrl, width: 64, height: 64),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.name,
                              style: AppText.heading(
                                size: 20,
                                weight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (c.city != null)
                              Text(
                                c.city!,
                                style: AppText.body(
                                  size: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              '${c.bookings.length} bookings · '
                              '${c.completedCount} completed'
                              '${c.firstVisit == null ? '' : ' · since ${Formatters.monthYear(c.firstVisit!)}'}',
                              style: AppText.body(
                                size: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    if (c.phone != null)
                      Expanded(
                        child: PageButton(
                          label: 'Call',
                          icon: AppIcons.phone,
                          outlined: true,
                          onPressed: () => _open(
                            widget.contacts.call(c.phone!),
                            'No phone app found. Number: ${c.phone}',
                          ),
                        ),
                      ),
                    if (c.phone != null && c.email != null)
                      const SizedBox(width: 10),
                    if (c.email != null)
                      Expanded(
                        child: PageButton(
                          label: 'Email',
                          icon: AppIcons.mail,
                          outlined: true,
                          onPressed: () => _open(
                            widget.contacts.email(c.email!),
                            'No mail app found: ${c.email}',
                          ),
                        ),
                      ),
                  ],
                ),
                const PageSection('Bookings with you'),
                for (final b in c.bookings)
                  PageCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: InfoRow(
                      icon: AppIcons.calendar,
                      title: b.serviceName,
                      detail:
                          '${Formatters.dateMedium(b.startAt)} · '
                          '${b.status.label}',
                      onTap: () =>
                          context.push(AppRoutes.designerBookingDetails(b.id)),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// DESIGNER: Booking details → Edit Notes. Private notes on the booking
/// (only the designer sees them). Returns the saved text, or `null`.
Future<String?> editBookingNotes(BuildContext context, String bookingId) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _NotesSheet(bookingId: bookingId),
  );
}

class _NotesSheet extends StatefulWidget {
  const _NotesSheet({required this.bookingId});

  final String bookingId;

  @override
  State<_NotesSheet> createState() => _NotesSheetState();
}

class _NotesSheetState extends State<_NotesSheet> {
  DesignerBookingRepository get _repo => Services.instance.designerBookings;
  final _text = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repo
        .loadNotes(widget.bookingId)
        .then((n) {
          if (!mounted) return;
          _text.text = n;
          setState(() => _loading = false);
        })
        .catchError((_) {
          if (mounted) setState(() => _loading = false);
        });
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _repo.saveNotes(widget.bookingId, _text.text);
      if (mounted) Navigator.of(context).pop(_text.text.trim());
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Booking notes',
            style: AppText.heading(
              size: 20,
              weight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            'Only you can see these (measurements, fabric, reminders).',
            style: AppText.body(size: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            TextField(
              controller: _text,
              autofocus: true,
              minLines: 4,
              maxLines: 8,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'e.g. Bust 34, waist 28. Prefers pastel shades.',
                errorText: _error,
              ),
            ),
          const SizedBox(height: 10),
          PageButton(label: 'Save notes', busy: _saving, onPressed: _save),
        ],
      ),
    );
  }
}
