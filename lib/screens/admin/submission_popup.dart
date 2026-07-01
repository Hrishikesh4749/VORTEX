import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'admin_dashboard_screen.dart';
import 'admin_document_preview.dart';
import '/utils/document_validators.dart';

class SubmissionPopup extends StatefulWidget {
  final Submission submission;
  final VoidCallback onClose;
  final Function(Submission, String) onUpdateStatus;

  const SubmissionPopup({
    super.key,
    required this.submission,
    required this.onClose,
    required this.onUpdateStatus,
  });

  @override
  State<SubmissionPopup> createState() => _SubmissionPopupState();
}

class _SubmissionPopupState extends State<SubmissionPopup>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    final hasImage =
        (widget.submission.details['fileUrl'] as String?)?.isNotEmpty == true;
    // 3 tabs: Document | Details | History
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: hasImage ? 0 : 1,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  String get _userId => (widget.submission.details['userId'] as String?) ?? '';

  String get _docTypeKey =>
      widget.submission.documentType.toLowerCase().replaceAll(' ', '_');

  double get _qualityScore =>
      (widget.submission.details['imageQualityScore'] as num?)?.toDouble() ??
      0.0;

  Color _statusColor(String status) {
    switch (status) {
      case 'Verified':
        return const Color(0xFF10B981);
      case 'Rejected':
        return const Color(0xFFEF4444);
      case 'Pending':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF6B7280);
    }
  }

  Color _simColor(double s) {
    if (s >= 80) return const Color(0xFF10B981);
    if (s >= 60) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1B263B) : Colors.white;
    final cardBg = isDark ? const Color(0xFF2A3A5A) : const Color(0xFFF5F7FA);
    final tPri = isDark ? Colors.white : const Color(0xFF1B263B);
    final tSec = isDark ? const Color(0xFFB0C4DE) : const Color(0xFF6B7280);

    final fileUrl = (widget.submission.details['fileUrl'] as String?) ?? '';
    final hasImage = fileUrl.isNotEmpty;

    final rawBlocks = widget.submission.details['ocrBlocks'] as List? ?? [];
    final ocrBlocks = rawBlocks
        .whereType<Map>()
        .map((b) => b.map((k, v) => MapEntry(k.toString(), v)))
        .toList();

    return Stack(children: [
      GestureDetector(
          onTap: widget.onClose, child: Container(color: Colors.black54)),
      Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.2),
                    blurRadius: 24,
                    offset: const Offset(0, 8))
              ],
            ),
            constraints: BoxConstraints(
                maxWidth: 520,
                maxHeight: MediaQuery.of(context).size.height * 0.92),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _buildHeader(tSec),
              _buildStatusStrip(),
              _buildTabBar(isDark, tSec, hasImage),
              Flexible(
                  child: TabBarView(
                controller: _tabController,
                children: [
                  _buildDocumentTab(fileUrl, hasImage, ocrBlocks, isDark, tSec),
                  _buildDetailsTab(cardBg, tPri, tSec, isDark),
                  _buildHistoryTab(isDark, cardBg, tPri, tSec),
                ],
              )),
              _buildActionButtons(),
            ]),
          ),
        ),
      ),
    ]);
  }

  // ── Header ─────────────────────────────────────────────────────────────────
  Widget _buildHeader(Color tSec) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 8, 0),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
            colors: [Color(0xFF415A77), Color(0xFF1B263B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.submission.documentType,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          const SizedBox(height: 2),
          Text('Submitted by ${widget.submission.name}',
              style: const TextStyle(fontSize: 13, color: Colors.white70)),
          const SizedBox(height: 12),
        ])),
        IconButton(
            icon: const Icon(Icons.close, color: Colors.white70),
            onPressed: widget.onClose),
      ]),
    );
  }

  // ── Status + similarity + quality strip ────────────────────────────────────
  Widget _buildStatusStrip() {
    return Container(
      decoration: const BoxDecoration(
          gradient: LinearGradient(
              colors: [Color(0xFF415A77), Color(0xFF1B263B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight)),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Row(children: [
        _pill(widget.submission.status, _statusColor(widget.submission.status)),
        const SizedBox(width: 8),
        _pill('${widget.submission.similarity.toStringAsFixed(1)}% match',
            _simColor(widget.submission.similarity)),
        if (_qualityScore > 0) ...[
          const SizedBox(width: 8),
          _pill(DocumentValidators.qualityLabel(_qualityScore),
              Color(DocumentValidators.qualityColorValue(_qualityScore))),
        ],
      ]),
    );
  }

  Widget _pill(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.4))),
        child: Text(label,
            style: TextStyle(
                color: color, fontSize: 11, fontWeight: FontWeight.bold)),
      );

  // ── TabBar ─────────────────────────────────────────────────────────────────
  Widget _buildTabBar(bool isDark, Color tSec, bool hasImage) {
    return Container(
      color: isDark ? const Color(0xFF1B263B) : const Color(0xFFF5F7FA),
      child: TabBar(
        controller: _tabController,
        indicatorColor: const Color(0xFF415A77),
        indicatorWeight: 3,
        labelColor: const Color(0xFF415A77),
        unselectedLabelColor: tSec,
        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        tabs: [
          Tab(
              icon: Icon(
                  hasImage
                      ? Icons.image_outlined
                      : Icons.image_not_supported_outlined,
                  size: 16),
              text: 'Document'),
          const Tab(
              icon: Icon(Icons.list_alt_outlined, size: 16), text: 'Details'),
          const Tab(
              icon: Icon(Icons.history_rounded, size: 16), text: 'History'),
        ],
      ),
    );
  }

  // ── Document tab ───────────────────────────────────────────────────────────
  Widget _buildDocumentTab(String fileUrl, bool hasImage,
      List<Map<String, dynamic>> ocrBlocks, bool isDark, Color tSec) {
    if (!hasImage) {
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.image_not_supported_outlined,
            size: 64, color: tSec.withValues(alpha: 0.5)),
        const SizedBox(height: 12),
        Text('No document image available',
            style: TextStyle(color: tSec, fontSize: 14)),
        const SizedBox(height: 4),
        Text('Image will appear for uploads after storage rules are deployed.',
            style: TextStyle(color: tSec.withValues(alpha: 0.6), fontSize: 12),
            textAlign: TextAlign.center),
      ]));
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: AdminDocumentPreview(
        fileUrl: fileUrl,
        verifiedFields: widget.submission.verifiedFields,
        ocrBlocks: ocrBlocks,
        documentType: widget.submission.documentType,
      ),
    );
  }

  // ── Details tab ────────────────────────────────────────────────────────────
  Widget _buildDetailsTab(Color cardBg, Color tPri, Color tSec, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Verified fields
        if (widget.submission.verifiedFields.isNotEmpty) ...[
          Text('Verified Fields',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.bold, color: tPri)),
          const SizedBox(height: 10),
          ...widget.submission.verifiedFields.entries.map((e) {
            final key = e.key
                .replaceAll(RegExp(r'([A-Z])'), ' \$1')
                .trim()
                .toUpperCase();
            var val = e.value;
            if (e.key == 'aadharNumber' || e.key == 'voterId') {
              val = '**** **** ${val.substring(val.length - 4)}';
            }
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                  color: cardBg, borderRadius: BorderRadius.circular(10)),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    flex: 2,
                    child: Text(key,
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF415A77)))),
                const SizedBox(width: 12),
                Expanded(
                    flex: 3,
                    child: Text(val,
                        style:
                            TextStyle(fontSize: 13, color: Colors.blueGrey))),
              ]),
            );
          }),
          const SizedBox(height: 16),
        ],
        // Duplicate detection — Tier-3 client-side check
        Text('Duplicate Check',
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.bold, color: tPri)),
        const SizedBox(height: 8),
        _buildDuplicateCheck(isDark, tSec),
      ]),
    );
  }

  // ── Duplicate detection (Tier-3) ───────────────────────────────────────────
  /// Runs a one-time Firestore collectionGroup query when the admin opens the
  /// popup.  Completely free (single get(), no listener), no API key, 100 %
  /// on-device.  Results are shown in the Details tab.
  Widget _buildDuplicateCheck(bool isDark, Color tSec) {
    final docType = widget.submission.documentType;
    String? fieldName;
    String? fieldValue;

    switch (docType) {
      case 'Aadhar Card':
        fieldName = 'aadharHash';
        fieldValue = widget.submission.details['aadharHash'] as String?;
        break;
      case 'Voter ID':
        fieldName = 'voterId';
        fieldValue = widget.submission.details['voterId'] as String?;
        break;
      case '10th Marksheet':
      case '12th Marksheet':
        fieldName = 'hallTicket';
        fieldValue = widget.submission.details['hallTicket'] as String?;
        break;
    }

    if (fieldName == null || (fieldValue == null || fieldValue.isEmpty)) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFF6B7280).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          const Icon(Icons.info_outline, size: 16, color: Color(0xFF6B7280)),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
                  'Duplicate check not available for this submission '
                  '(document number not saved).',
                  style: TextStyle(fontSize: 12, color: tSec))),
        ]),
      );
    }

    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collectionGroup('uploads')
          .where(fieldName, isEqualTo: fieldValue)
          .get(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Row(children: [
              SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Color(0xFF415A77))),
              SizedBox(width: 10),
              Text('Checking for duplicates…',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
            ]),
          );
        }
        if (snap.hasError) {
          return _flagBox(false, 'Could not run duplicate check: ${snap.error}',
              Colors.grey);
        }

        final docs = snap.data?.docs ?? [];
        final others = docs.where((d) {
          final parts = d.reference.path.split('/');
          return parts.length > 1 && parts[1] != _userId;
        }).toList();

        if (others.isEmpty) {
          return _flagBox(
              true,
              'No duplicate found — document number is unique across all students.',
              const Color(0xFF10B981));
        }

        final names = others
            .map((d) {
              final data = d.data() as Map<String, dynamic>;
              return data['name'] as String? ?? 'Unknown student';
            })
            .toSet()
            .join(', ');

        return _flagBox(
            false,
            '⚠  Duplicate detected — the same document number was submitted by: $names',
            const Color(0xFFEF4444));
      },
    );
  }

  Widget _flagBox(bool ok, String message, Color color) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.35))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(ok ? Icons.verified_user_outlined : Icons.warning_amber_rounded,
              size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
              child: Text(message,
                  style: TextStyle(
                      fontSize: 12,
                      color: color,
                      fontWeight: FontWeight.w600))),
        ]),
      );

  // ── History tab ────────────────────────────────────────────────────────────
  /// Loads ALL uploads for this student + document type ordered newest-first.
  /// The main dashboard only shows the latest, so this is the only place
  /// admins can see rejected previous versions and compare quality.
  Widget _buildHistoryTab(bool isDark, Color cardBg, Color tPri, Color tSec) {
    if (_userId.isEmpty) {
      return Center(
          child: Text('User ID not available.', style: TextStyle(color: tSec)));
    }

    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('students')
          .doc(_userId)
          .collection('documents')
          .doc(_docTypeKey)
          .collection('uploads')
          .orderBy('submittedAt', descending: true)
          .get(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Color(0xFF415A77)));
        }
        if (snap.hasError) {
          return Center(
              child:
                  Text('Error: ${snap.error}', style: TextStyle(color: tSec)));
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.history_rounded,
                size: 48, color: tSec.withValues(alpha: 0.4)),
            const SizedBox(height: 10),
            Text('No upload history found.',
                style: TextStyle(color: tSec, fontSize: 14)),
          ]));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final data = docs[i].data() as Map<String, dynamic>;
            final status = data['status'] as String? ?? 'Unknown';
            final ts = data['submittedAt'] as Timestamp?;
            final sim = (data['overallSimilarity'] as num?)?.toDouble() ?? 0.0;
            final url = data['fileUrl'] as String? ?? '';
            final qScore =
                (data['imageQualityScore'] as num?)?.toDouble() ?? 0.0;
            final isLatest = i == 0;
            final dateStr = ts != null
                ? DateFormat('MMM dd, yyyy  hh:mm a').format(ts.toDate())
                : 'Date unknown';

            return Card(
              color: isLatest
                  ? (isDark ? const Color(0xFF1E3050) : const Color(0xFFEFF4FF))
                  : cardBg,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: isLatest
                      ? const BorderSide(color: Color(0xFF415A77), width: 1.5)
                      : BorderSide.none),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: url.isNotEmpty
                    ? () {
                        showDialog(
                            context: context,
                            builder: (_) => Dialog(
                                  backgroundColor: Colors.transparent,
                                  insetPadding: const EdgeInsets.all(16),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: AdminDocumentPreview(
                                        fileUrl: url,
                                        verifiedFields:
                                            Map<String, String>.from(
                                                data['verifiedFields'] ?? {}),
                                        ocrBlocks: const [],
                                        documentType:
                                            widget.submission.documentType),
                                  ),
                                ));
                      }
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    // Thumbnail or placeholder
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: url.isNotEmpty
                          ? Image.network(url,
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _thumbPlaceholder())
                          : _thumbPlaceholder(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Row(children: [
                            _miniPill(status, _statusColor(status)),
                            if (isLatest) ...[
                              const SizedBox(width: 6),
                              _miniPill('Latest', const Color(0xFF415A77)),
                            ],
                          ]),
                          const SizedBox(height: 4),
                          Text(dateStr,
                              style: TextStyle(fontSize: 11, color: tSec)),
                          const SizedBox(height: 2),
                          Row(children: [
                            Text('${sim.toStringAsFixed(0)}% match',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: _simColor(sim),
                                    fontWeight: FontWeight.w600)),
                            if (qScore > 0) ...[
                              const SizedBox(width: 8),
                              Text(DocumentValidators.qualityLabel(qScore),
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: Color(
                                          DocumentValidators.qualityColorValue(
                                              qScore)))),
                            ],
                          ]),
                        ])),
                    if (url.isNotEmpty)
                      const Icon(Icons.open_in_new_rounded,
                          size: 16, color: Color(0xFF415A77)),
                  ]),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _thumbPlaceholder() => Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
            color: const Color(0xFF415A77).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8)),
        child: const Icon(Icons.description_outlined,
            color: Color(0xFF415A77), size: 24),
      );

  Widget _miniPill(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6)),
        child: Text(label,
            style: TextStyle(
                fontSize: 10, color: color, fontWeight: FontWeight.bold)),
      );

  // ── Action buttons ─────────────────────────────────────────────────────────
  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(children: [
        Expanded(
            child: _actionBtn(
                label: 'Verify',
                icon: Icons.check_circle_outline,
                color: const Color(0xFF10B981),
                active: widget.submission.status != 'Verified',
                onTap: () async {
                  final ok = await _confirm('Verify', const Color(0xFF10B981));
                  if (ok) widget.onUpdateStatus(widget.submission, 'Verified');
                })),
        const SizedBox(width: 12),
        Expanded(
            child: _actionBtn(
                label: 'Reject',
                icon: Icons.cancel_outlined,
                color: const Color(0xFFEF4444),
                active: widget.submission.status != 'Rejected',
                onTap: () async {
                  final ok = await _confirm('Reject', const Color(0xFFEF4444));
                  if (ok) widget.onUpdateStatus(widget.submission, 'Rejected');
                })),
      ]),
    );
  }

  Widget _actionBtn(
          {required String label,
          required IconData icon,
          required Color color,
          required bool active,
          required VoidCallback onTap}) =>
      ElevatedButton.icon(
        onPressed: active ? onTap : null,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: ElevatedButton.styleFrom(
            backgroundColor: active ? color : color.withValues(alpha: 0.3),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            elevation: active ? 2 : 0,
            textStyle:
                const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
      );

  Future<bool> _confirm(String action, Color color) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('$action document?'),
          content: Text('This will mark the '
              '${widget.submission.documentType} as $action '
              'and notify ${widget.submission.name}.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: color, foregroundColor: Colors.white),
                child: Text(action)),
          ],
        ),
      ) ??
      false;
}
