import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class AdminNotificationsScreen extends StatefulWidget {
  const AdminNotificationsScreen({super.key});

  @override
  State<AdminNotificationsScreen> createState() =>
      _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen> {
  final Set<String> _pendingDeleteIds = <String>{};
  // Track IDs already scheduled for inbox expiry to avoid duplicate calls.
  final Set<String> _scheduledExpiry = <String>{};

  /// Auto-expires admin inbox notifications older than 30 days.
  void _autoExpireOldNotifications(List<QueryDocumentSnapshot> docs) {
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
          _moveToTrash(doc.id, data, silent: true);
        }
      }
    });
  }

  Stream<int> _getUnreadCount() {
    return FirebaseFirestore.instance
        .collection('notifications')
        .doc('admin')
        .collection('adminNotifications')
        .where('isRead', isEqualTo: false)
        .limit(11)
        .snapshots()
        .map((s) => s.docs.length);
  }

  Future<void> _markAllRead() async {
    final batch = FirebaseFirestore.instance.batch();
    final snap = await FirebaseFirestore.instance
        .collection('notifications')
        .doc('admin')
        .collection('adminNotifications')
        .where('isRead', isEqualTo: false)
        .get();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> _moveToTrash(
    String id,
    Map<String, dynamic> data, {
    bool silent = false,
  }) async {
    try {
      if (!silent && mounted) setState(() => _pendingDeleteIds.add(id));

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc('admin')
          .collection('trash')
          .doc(id)
          .set({...data, 'deletedAt': FieldValue.serverTimestamp()});

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc('admin')
          .collection('adminNotifications')
          .doc(id)
          .delete();

      if (!silent && mounted) {
        setState(() => _pendingDeleteIds.remove(id));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notification moved to trash')),
        );
      }
    } catch (e) {
      if (!silent && mounted) {
        setState(() => _pendingDeleteIds.remove(id));
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) return '';
    final dt = (timestamp as Timestamp).toDate();
    return DateFormat('MMM dd, yyyy • hh:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    if (FirebaseAuth.instance.currentUser == null) {
      return const Scaffold(body: Center(child: Text('Not signed in')));
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF415A77), Color(0xFF1B263B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          StreamBuilder<int>(
            stream: _getUnreadCount(),
            builder: (context, snapshot) {
              final count = snapshot.data ?? 0;
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined,
                        color: Colors.white),
                    onPressed: null,
                    tooltip: '$count unread',
                  ),
                  if (count > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            count > 9 ? '9+' : '$count',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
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
                .doc('admin')
                .collection('adminNotifications')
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
                return _centeredMessage(isDarkMode, Icons.error_outline,
                    'Something went wrong', snapshot.error.toString());
              }

              final allDocs = snapshot.data?.docs ?? [];
              final docs = allDocs
                  .where((d) => !_pendingDeleteIds.contains(d.id))
                  .toList();

              // Auto-expire admin inbox notifications older than 30 days.
              _autoExpireOldNotifications(docs);

              if (docs.isEmpty) {
                return _centeredMessage(
                  isDarkMode,
                  Icons.notifications_none_rounded,
                  'No notifications',
                  'New document submissions will appear here.',
                );
              }

              final hasUnread = docs.any((d) {
                final data = d.data() as Map<String, dynamic>;
                return !(data['isRead'] ?? false);
              });

              return Column(
                children: [
                  if (hasUnread)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${docs.length} notification${docs.length == 1 ? '' : 's'}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isDarkMode
                                  ? const Color(0xFFB0C4DE)
                                  : const Color(0xFF6B7280),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _markAllRead,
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
                            onDismissed: (_) => _moveToTrash(id, data),
                            child: Card(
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
                                onTap: () => FirebaseFirestore.instance
                                    .collection('notifications')
                                    .doc('admin')
                                    .collection('adminNotifications')
                                    .doc(id)
                                    .update({'isRead': true}),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF415A77)
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          Icons.notifications_rounded,
                                          color: isRead
                                              ? const Color(0xFF6B7280)
                                              : const Color(0xFF415A77),
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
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
                                                Icon(Icons.folder_outlined,
                                                    size: 12,
                                                    color: isDarkMode
                                                        ? const Color(
                                                            0xFFB0C4DE)
                                                        : const Color(
                                                            0xFF6B7280)),
                                                const SizedBox(width: 4),
                                                Text(
                                                  data['documentType'] ?? '',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: isDarkMode
                                                        ? const Color(
                                                            0xFFB0C4DE)
                                                        : const Color(
                                                            0xFF6B7280),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _formatTime(data['timestamp']),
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
                                      // Unread dot + delete
                                      Column(
                                        children: [
                                          if (!isRead)
                                            Container(
                                              width: 8,
                                              height: 8,
                                              margin: const EdgeInsets.only(
                                                  bottom: 8),
                                              decoration: const BoxDecoration(
                                                color: Color(0xFF415A77),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          IconButton(
                                            icon: const Icon(Icons.delete,
                                                color: Colors.red, size: 18),
                                            onPressed: () =>
                                                _moveToTrash(id, data),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                          ),
                                        ],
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

  Widget _centeredMessage(
      bool isDarkMode, IconData icon, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 72,
                color: isDarkMode
                    ? const Color(0xFF415A77)
                    : const Color(0xFF415A77).withValues(alpha: 0.4)),
            const SizedBox(height: 16),
            Text(title,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDarkMode
                        ? const Color(0xFFFFFFFF)
                        : const Color(0xFF1B263B))),
            const SizedBox(height: 8),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: isDarkMode
                        ? const Color(0xFFB0C4DE)
                        : const Color(0xFF6B7280))),
          ],
        ),
      ),
    );
  }
}
