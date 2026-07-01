import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/utils/app_constants.dart';

class DashboardContent extends StatefulWidget {
  final VoidCallback onNavigateToUploads;

  const DashboardContent({super.key, required this.onNavigateToUploads});

  @override
  State<DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends State<DashboardContent> {
  int _uploadedCount = 0;
  int _verifiedCount = 0;
  bool _isLoading = true;
  String _userName = '';

  final int _totalDocs = AppConstants.documentTypes.length;

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _fetchDashboardData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // Fetch User Name
      final userDoc = await FirebaseFirestore.instance
          .collection('students')
          .doc(user.uid)
          .get();
      if (userDoc.exists) {
        // FIX: name is stored as firstName/lastName (set by the details page
        // and editable in Profile). The old code read a non-existent 'name'
        // field, so the greeting always fell back to "Student".
        final d = userDoc.data();
        final first = (d?['firstName'] ?? '').toString().trim();
        final last = (d?['lastName'] ?? '').toString().trim();
        _userName = '$first $last'.trim();
        if (_userName.isEmpty) {
          _userName = (d?['name'] ?? '').toString();
        }
      }

      int uploaded = 0;
      int verified = 0;

      for (String docType in AppConstants.documentTypes
          .map((t) => t.toLowerCase().replaceAll(' ', '_'))) {
        final uploads = await FirebaseFirestore.instance
            .collection('students')
            .doc(user.uid)
            .collection('documents')
            .doc(docType)
            .collection('uploads')
            .orderBy('submittedAt', descending: true)
            .limit(1)
            .get();

        if (uploads.docs.isNotEmpty) {
          uploaded++;
          final status = uploads.docs.first.data()['status'];
          if (status == 'Verified') {
            verified++;
          }
        }
      }

      if (mounted) {
        setState(() {
          _uploadedCount = uploaded;
          _verifiedCount = verified;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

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
      child: SafeArea(
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                    color: isDarkMode ? Colors.white : const Color(0xFF415A77)))
            : RefreshIndicator(
                onRefresh: _fetchDashboardData,
                color: const Color(0xFF415A77),
                child: ListView(
                  padding: const EdgeInsets.all(20.0),
                  children: [
                    Text(
                      "Welcome back,",
                      style: TextStyle(
                        fontSize: 16,
                        color: isDarkMode
                            ? const Color(0xFFB0C4DE)
                            : const Color(0xFF6B7280),
                      ),
                    ),
                    Text(
                      _userName.isNotEmpty ? _userName : "Student",
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: isDarkMode
                            ? const Color(0xFFFFFFFF)
                            : const Color(0xFF1B263B),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Progress Card
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF415A77), Color(0xFF1B263B)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFF415A77).withValues(alpha: 0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Your Progress",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              SizedBox(
                                width: 80,
                                height: 80,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    CircularProgressIndicator(
                                      value: _uploadedCount / _totalDocs,
                                      strokeWidth: 8,
                                      backgroundColor:
                                          Colors.white.withValues(alpha: 0.2),
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                              Colors.white),
                                    ),
                                    Center(
                                      child: Text(
                                        "$_uploadedCount/$_totalDocs",
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 20,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _uploadedCount == _totalDocs
                                          ? "All documents uploaded!"
                                          : "${_totalDocs - _uploadedCount} document${(_totalDocs - _uploadedCount) == 1 ? '' : 's'} remaining.",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        height: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      "$_verifiedCount verified so far.",
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Quick action / completion state
                    if (_uploadedCount < _totalDocs)
                      ElevatedButton.icon(
                        onPressed: widget.onNavigateToUploads,
                        icon: const Icon(Icons.upload_file),
                        label: const Text("Upload Documents"),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: isDarkMode
                              ? const Color(0xFF2A3A5A)
                              : const Color(0xFFFFFFFF),
                          foregroundColor: isDarkMode
                              ? Colors.white
                              : const Color(0xFF1B263B),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                      )
                    else ...[
                      // All documents uploaded — show a completion banner
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? const Color(0xFF10B981).withValues(alpha: 0.12)
                              : const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                const Color(0xFF10B981).withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981)
                                    .withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.verified_rounded,
                                color: Color(0xFF10B981),
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "All documents submitted",
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF10B981),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _verifiedCount == _totalDocs
                                        ? "All $_totalDocs documents verified. You're all set!"
                                        : "$_verifiedCount of $_totalDocs verified. Pending admin review.",
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isDarkMode
                                          ? const Color(0xFFB0C4DE)
                                          : const Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}
