import 'package:flutter/material.dart';
import '/screens/student/upload_document_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Shown when a student needs to re-upload a rejected document.
/// FIX: Now navigates directly to UploadDocumentScreen with the student's
/// actual expected values so re-uploading works in one tap.
class ReuploadScreen extends StatefulWidget {
  final String documentType;
  final VoidCallback toggleDarkMode;
  final bool isDarkMode;

  const ReuploadScreen({
    super.key,
    required this.documentType,
    required this.toggleDarkMode,
    required this.isDarkMode,
  });

  @override
  State<ReuploadScreen> createState() => _ReuploadScreenState();
}

class _ReuploadScreenState extends State<ReuploadScreen> {
  Map<String, String>? _expectedValues;
  List<String> _essentialFields = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStudentData();
  }

  Future<void> _loadStudentData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final docKey = widget.documentType.toLowerCase().replaceAll(' ', '_');

      // FIX: read the values that were actually entered/persisted for this
      // document (stored by UploadDocumentScreen) instead of guessing from
      // the student root doc with keys the forms never wrote.
      final docSnap = await FirebaseFirestore.instance
          .collection('students')
          .doc(user.uid)
          .collection('documents')
          .doc(docKey)
          .get();

      Map<String, String> expected = {};
      List<String> essential = [];

      final data = docSnap.data();
      if (data != null && data['expectedValues'] is Map) {
        expected = (data['expectedValues'] as Map).map(
          (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
        );
        if (data['essentialFields'] is List) {
          essential = (data['essentialFields'] as List)
              .map((e) => e.toString())
              .toList();
        }
      }

      // Fallback: at least prefill the name from the profile.
      if (expected.isEmpty) {
        final studentSnap = await FirebaseFirestore.instance
            .collection('students')
            .doc(user.uid)
            .get();
        final s = studentSnap.data() ?? {};
        final fullName =
            '${s['firstName'] ?? ''} ${s['lastName'] ?? ''}'.trim();
        expected = {'name': fullName};
      }

      setState(() {
        _expectedValues = expected;
        _essentialFields = essential;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Re-upload: ${widget.documentType}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF415A77), Color(0xFF1B263B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: widget.isDarkMode
                ? [const Color(0xFF1B263B), const Color(0xFF0A111F)]
                : [const Color(0xFFFFFFFF), const Color(0xFFF5F7FA)],
          ),
        ),
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: widget.isDarkMode
                      ? const Color(0xFFB0C4DE)
                      : const Color(0xFF415A77),
                ),
              )
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 72,
                        color: Colors.orange.shade400,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Your ${widget.documentType} was rejected.',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: widget.isDarkMode
                              ? Colors.white
                              : const Color(0xFF1B263B),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Please upload a clearer copy of your document.',
                        style: TextStyle(
                          fontSize: 14,
                          color: widget.isDarkMode
                              ? Colors.white70
                              : const Color(0xFF6B7280),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),
                      ElevatedButton.icon(
                        onPressed: _expectedValues == null
                            ? null
                            : () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => UploadDocumentScreen(
                                      title: widget.documentType,
                                      toggleDarkMode: widget.toggleDarkMode,
                                      isDarkMode: widget.isDarkMode,
                                      expectedValues: _expectedValues!,
                                      essentialFields: _essentialFields,
                                    ),
                                  ),
                                );
                              },
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Re-upload Document'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF415A77),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'Go Back',
                          style: TextStyle(
                            color: widget.isDarkMode
                                ? const Color(0xFFB0C4DE)
                                : const Color(0xFF415A77),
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
