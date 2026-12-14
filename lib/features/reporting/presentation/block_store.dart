import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/di/services.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/session/session.dart';
import '../../../core/widgets/app_messenger.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../user/auth/presentation/require_account.dart';
import '../domain/content_report.dart';

class BlockedStoreEntry {
  const BlockedStoreEntry({
    required this.id,
    required this.name,
    required this.blockedAt,
  });

  factory BlockedStoreEntry.fromJson(Map<String, dynamic> json) =>
      BlockedStoreEntry(
        id: '${json['id'] ?? ''}',
        name: '${json['name'] ?? 'Store'}',
        blockedAt:
            DateTime.tryParse('${json['blockedAt'] ?? ''}')?.toLocal() ??
            DateTime.now(),
      );

  final String id;
  final String name;
  final DateTime blockedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'blockedAt': blockedAt.toUtc().toIso8601String(),
  };
}

/// Device-persisted list of designers/stores the customer chose to block so
/// their posts, reels, and listings stay hidden across sessions.
class BlockedStoresStore extends ChangeNotifier {
  BlockedStoresStore._();

  static final BlockedStoresStore instance = BlockedStoresStore._();

  String? _loadedUserKey;
  final Map<String, BlockedStoreEntry> _entries = {};

  static String? _userKey() {
    if (!Session.isSignedIn || Session.isGuest) return null;
    final id = Session.user?.id.trim() ?? '';
    return id.isEmpty ? null : 'blocked_stores_v1_$id';
  }

  void _syncUserScope() {
    final key = _userKey();
    if (key != _loadedUserKey) {
      _entries.clear();
      _loadedUserKey = key;
    }
  }

  List<BlockedStoreEntry> get entries {
    _syncUserScope();
    return _entries.values.toList(growable: false)
      ..sort((a, b) => b.blockedAt.compareTo(a.blockedAt));
  }

  bool isBlocked(String designerId) {
    _syncUserScope();
    return _entries.containsKey(designerId);
  }

  Future<void> ensureLoaded() async {
    final key = _userKey();
    if (key == null) {
      if (_entries.isNotEmpty || _loadedUserKey != null) {
        _entries.clear();
        _loadedUserKey = null;
        notifyListeners();
      }
      return;
    }
    if (_loadedUserKey == key && _entries.isNotEmpty) return;
    _loadedUserKey = key;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      _entries.clear();
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map<String, dynamic>) {
              final entry = BlockedStoreEntry.fromJson(item);
              if (entry.id.isNotEmpty) _entries[entry.id] = entry;
            }
          }
        }
      }
      notifyListeners();
    } catch (_) {
      // Keep in-memory entries if preferences are unavailable.
    }
  }

  Future<void> block(String designerId, {String? name}) async {
    final key = _userKey();
    if (key == null || designerId.trim().isEmpty) return;
    await ensureLoaded();
    _entries[designerId] = BlockedStoreEntry(
      id: designerId,
      name: (name?.trim().isNotEmpty ?? false) ? name!.trim() : 'Designer store',
      blockedAt: DateTime.now(),
    );
    notifyListeners();
    await _save(key);
  }

  Future<void> unblock(String designerId) async {
    final key = _userKey();
    if (key == null) return;
    await ensureLoaded();
    if (_entries.remove(designerId) != null) {
      notifyListeners();
      await _save(key);
    }
  }

  Future<void> _save(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        key,
        jsonEncode([for (final e in _entries.values) e.toJson()]),
      );
    } catch (_) {}
  }

  void clearMemory() {
    _entries.clear();
    _loadedUserKey = null;
    notifyListeners();
  }
}

/// Prompts for login if guest, confirms with the user, hides all content
/// from [designerId], and notifies the moderation backend best-effort.
/// Returns `true` when blocked.
Future<bool> confirmAndBlockDesigner(
  BuildContext context, {
  required String designerId,
  required String designerName,
  String? postId,
  ReportContentType contentType = ReportContentType.store,
  ReportRepository? reportRepository,
}) async {
  if (!await requireAccount(context, reason: 'block stores')) return false;
  if (!context.mounted) return false;
  final label = designerName.trim().isEmpty ? 'this store' : designerName.trim();
  final sure = await showConfirmDialog(
    context,
    title: 'Block $label?',
    message:
        'You will no longer see posts, reels, or listings from $label. You '
        'can unblock them any time in Account Settings → Data & Privacy.',
    confirmLabel: 'Block',
    cancelLabel: 'Cancel',
    destructive: true,
  );
  if (!sure) return false;
  await BlockedStoresStore.instance.block(designerId, name: label);
  // Best-effort moderation alert so blocked abusive stores are flagged for review.
  final repo = reportRepository ?? Services.instance.reports;
  final targetId = (postId != null && postId.trim().isNotEmpty)
      ? postId.trim()
      : designerId;
  unawaited(
    repo
        .submitReport(
          designerId: designerId,
          postId: targetId,
          contentType: contentType,
          request: ReportRequest(
            reason: 'HARASSMENT',
            details: 'User blocked store $label.',
          ),
        )
        .then<void>((_) {}, onError: (_) {}),
  );
  if (context.mounted) {
    final messenger =
        ScaffoldMessenger.maybeOf(context) ??
        rootScaffoldMessengerKey.currentState;
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$label has been blocked.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryDark,
        ),
      );
  }
  return true;
}
