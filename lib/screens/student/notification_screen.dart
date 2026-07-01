import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '/screens/student/reupload_screen.dart';

class NotificationsScreen extends StatefulWidget {
  /// toggleDarkMode and isDarkMode are now required so that reupload
  /// navigation passes real theme props instead of a no-op.
  final VoidCallback toggleDarkMode;
  final bool isDarkMode;

  const NotificationsScreen({
    super.key,
    required this.toggleDarkMode,
    required this.isDarkMode,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final Set<String> _pendingDeleteIds = <String>{};
  // Track IDs already scheduled for inbox expiry to avoid duplicate calls.
  final Set<String> _scheduledExpiry = <String>{};

  /// Auto-expires inbox notifications older than 30 days by silently moving
  /// them to trash.  Run post-frame so it never fires during a build.
  /// Student gets 30 days inbox + 15 days trash = 45 days total.
  void _autoExpireOldNotifications(
    List<QueryDocumentSnapshot> docs,
    String userId,
  ) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final doc in docs) {
        if (_pendingDeleteIds.contains(doc.id)) continue;
        if (_scheduledExpiry.contains(doc.id)) continue;
        final data = doc.data() as Map<String, dynamic>;
        final ts = data['timestamp'] as Timestamp?;
        if (ts == null) continue;
        final age = DateTime.now().difference(ts.toDate()).inDays;
        if (age >= 30) {
          _scheduledExpiry.add(doc.id);
          _moveToTrash(userId, doc.id, data, silent: true);
        }
      }
    });
  }

  Future<void> _markAllRead(String userId) async {
    final batch = FirebaseFirestore.instance.batch();
    final snap = await FirebaseFirestore.instance
        .collection('notifications')
        .doc(userId)
        .collection('userNotifications')
        .where('isRead', isEqualTo: false)
        .get();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> _moveToTrash(
    String userId,
    String notificationId,
    Map<String, dynamic> notificationData, {
    bool silent = false,
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(userId)
          .collection('trash')
          .doc(notificationId)
          .set(
              {...notificationData, 'deletedAt': FieldValue.serverTimestamp()});

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(userId)
          .collection('userNotifications')
          .doc(notificationId)
          .delete();

      if (!silent && mounted) {
        setState(() => _pendingDeleteIds.remove(notificationId));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notification moved to trash')),
        );
      }
    } catch (e) {
      if (!silent && mounted) {
        setState(() => _pendingDeleteIds.remove(notificationId));
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return '';
    return DateFormat('MMM dd, yyyy • hh:mm a').format(timestamp.toDate());
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return _emptyScaffold(
          isDarkMode, 'Please sign in to view notifications.');
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDarkMode
                ? [const Color(0xFF1B263B), const Color(0xFF0A111F)]
                : [const Color(0xFFFFFFFF), const Color(0xFFF5F7FA)],
          ),
        ),
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('notifications')
                .doc(user.uid)
                .collection('userNotifications')
                .orderBy('timestamp', descending: true)
                .limit(100)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(
                    color: isDarkMode
                        ? const Color(0xFFB0C4DE)
                        : const Color(0xFF415A77),
                  ),
                );
              }
              if (snapshot.hasError) {
                return _centeredMessage(
                  isDarkMode,
                  Icons.error_outline,
                  'Something went wrong',
                  snapshot.error.toString(),
                );
              }

              final allDocs = snapshot.data?.docs ?? [];
              final docs = allDocs
                  .where((d) => !_pendingDeleteIds.contains(d.id))
                  .toList();

              // Auto-expire inbox notifications older than 30 days.
              _autoExpireOldNotifications(docs, user.uid);

              if (docs.isEmpty) {
                return _centeredMessage(
                  isDarkMode,
                  Icons.notifications_none_rounded,
                  'No notifications yet',
                  'You\'ll see document status updates here.',
                );
              }

              final hasUnread = docs.any((d) {
                final data = d.data() as Map<String, dynamic>;
                return !(data['isRead'] ?? false);
              });

              return Column(
                children: [
                  // Section header — always visible so the list has context
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Notifications',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDarkMode
                                ? const Color(0xFFFFFFFF)
                                : const Color(0xFF1B263B),
                          ),
                        ),
                        if (hasUnread)
                          TextButton.icon(
                            onPressed: () => _markAllRead(user.uid),
                            icon: const Icon(Icons.done_all, size: 16),
                            label: const Text('Mark all read'),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF415A77),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {},
                      color: const Color(0xFF415A77),
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final data =
                              docs[index].data() as Map<String, dynamic>;
                          final id = docs[index].id;
                          final isRead = data['isRead'] ?? false;
                          final type = data['type'] ?? 'user';
                          final isReupload = type == 'reupload';

                          return Dismissible(
                            key: ValueKey(id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.red.shade400,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Icon(Icons.delete_outline,
                                      color: Colors.white),
                                  SizedBox(width: 8),
                                  Text('Delete',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                            onDismissed: (_) {
                              setState(() => _pendingDeleteIds.add(id));
                              _moveToTrash(user.uid, id, data);
                            },
                            child: Card(
                              key: ValueKey('card_$id'),
                              color: isRead
                                  ? (isDarkMode
                                      ? const Color(0xFF2A3A5A)
                                      : Colors.white)
                                  : (isDarkMode
                                      ? const Color(0xFF1E3050)
                                      : const Color(0xFFEFF4FF)),
                              elevation: isRead ? 1 : 3,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: isRead
                                    ? BorderSide.none
                                    : BorderSide(
                                        color: const Color(0xFF415A77)
                                            .withValues(alpha: 0.4),
                                        width: 1,
                                      ),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () async {
                                  await FirebaseFirestore.instance
                                      .collection('notifications')
                                      .doc(user.uid)
                                      .collection('userNotifications')
                                      .doc(id)
                                      .update({'isRead': true});

                                  if (!context.mounted) return;
                                  if (isReupload) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ReuploadScreen(
                                          documentType: data['documentType'] ??
                                              'Document',
                                          // Fixed: pass real theme props
                                          toggleDarkMode: widget.toggleDarkMode,
                                          isDarkMode: widget.isDarkMode,
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Icon badge
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: (isReupload
                                                  ? const Color(0xFFEF4444)
                                                  : const Color(0xFF415A77))
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          isReupload
                                              ? Icons.upload_file
                                              : Icons.notifications_rounded,
                                          color: isReupload
                                              ? const Color(0xFFEF4444)
                                              : (isRead
                                                  ? const Color(0xFF6B7280)
                                                  : const Color(0xFF415A77)),
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      // Content
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              data['message'] ?? 'No message',
                                              style: TextStyle(
                                                fontWeight: isRead
                                                    ? FontWeight.normal
                                                    : FontWeight.w600,
                                                fontSize: 14,
                                                color: isDarkMode
                                                    ? Colors.white
                                                    : const Color(0xFF1B263B),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.folder_outlined,
                                                  size: 12,
                                                  color: isDarkMode
                                                      ? const Color(0xFFB0C4DE)
                                                      : const Color(0xFF6B7280),
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  data['documentType'] ??
                                                      'Unknown',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: isDarkMode
                                                        ? const Color(
                                                            0xFFB0C4DE)
                                                        : const Color(
                                                            0xFF6B7280),
                                                  ),
                                                ),
                                                if (isReupload) ...[
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 6,
                                                        vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                              0xFFEF4444)
                                                          .withValues(
                                                              alpha: 0.12),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              4),
                                                    ),
                                                    child: const Text(
                                                      'Action needed',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        color:
                                                            Color(0xFFEF4444),
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _formatTimestamp(data['timestamp']
                                                  as Timestamp?),
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: isDarkMode
                                                    ? const Color(0xFF8899BB)
                                                    : const Color(0xFF9CA3AF),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Unread dot
                                      if (!isRead)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          margin: const EdgeInsets.only(top: 4),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF415A77),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _emptyScaffold(bool isDarkMode, String message) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDarkMode
              ? [const Color(0xFF1B263B), const Color(0xFF0A111F)]
              : [const Color(0xFFFFFFFF), const Color(0xFFF5F7FA)],
        ),
      ),
      child: Center(
        child: Text(message,
            style: TextStyle(
                color: isDarkMode ? Colors.white70 : const Color(0xFF6B7280))),
      ),
    );
  }

  Widget _centeredMessage(
      bool isDarkMode, IconData icon, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 72,
              color: isDarkMode
                  ? const Color(0xFF415A77)
                  : const Color(0xFF415A77).withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDarkMode
                    ? const Color(0xFFFFFFFF)
                    : const Color(0xFF1B263B),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDarkMode
                    ? const Color(0xFFB0C4DE)
                    : const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
