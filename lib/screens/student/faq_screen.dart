import 'package:flutter/material.dart';

class FAQScreen extends StatelessWidget {
  final bool isDarkMode;
  const FAQScreen({super.key, required this.isDarkMode});

  @override
  Widget build(BuildContext context) {
    // Always read live theme so the screen reacts to system/app theme changes.
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FAQ',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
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
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [const Color(0xFF1B263B), const Color(0xFF0A111F)]
                : [const Color(0xFFFFFFFF), const Color(0xFFF5F7FA)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Frequently Asked Questions',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? const Color(0xFFFFFFFF)
                      : const Color(0xFF1B263B),
                ),
              ),
              const SizedBox(height: 12),
              _buildFAQItem(
                context,
                isDark,
                question: 'How do I upload my documents?',
                answer:
                    "Go to the 'Documents' tab, tap the document you want to upload, and follow the instructions. Make sure the image is clear and well-lit for better OCR accuracy.",
              ),
              _buildFAQItem(
                context,
                isDark,
                question:
                    'What should I do if my Aadhaar number is not recognised?',
                answer:
                    "Ensure the number is entered correctly in the form. If OCR fails, the admin will review it manually. You can also re-upload a clearer image from Notifications if rejected.",
              ),
              _buildFAQItem(
                context,
                isDark,
                question: 'How can I update my profile details?',
                answer:
                    "Tap the profile avatar in the top-right corner of the Dashboard, select 'Profile', then tap the edit icon next to the field you want to change. Name and phone number are editable.",
              ),
              _buildFAQItem(
                context,
                isDark,
                question:
                    'What should I do if I face issues uploading documents?',
                answer:
                    "Check your internet connection and try again. If the issue persists, restart the app. For repeated failures, use the 'Help' section to contact support.",
              ),
              _buildFAQItem(
                context,
                isDark,
                question: 'How can I contact support?',
                answer:
                    "Navigate to the 'Help' section from the side menu (hamburger icon). You can also reach out to your institution's support team directly.",
              ),
              _buildFAQItem(
                context,
                isDark,
                question: 'What documents are required for verification?',
                answer:
                    "You need to submit four documents: Aadhaar Card, 10th Marksheet, 12th Marksheet, and Voter ID (if available). Complete the details form for each before uploading the image.",
              ),
              _buildFAQItem(
                context,
                isDark,
                question: 'What do the document statuses mean?',
                answer:
                    "• Pending — uploaded and awaiting admin review.\n• Verified — approved, no further action needed.\n• Rejected — the admin found an issue; check your Notifications for a re-upload prompt.",
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFAQItem(
    BuildContext context,
    bool isDark, {
    required String question,
    required String answer,
  }) {
    return Card(
      color: isDark ? const Color(0xFF2A3A5A) : Colors.white,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Text(
          question,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: isDark ? const Color(0xFFFFFFFF) : const Color(0xFF1B263B),
          ),
        ),
        trailing: Icon(
          Icons.expand_more,
          color: isDark ? const Color(0xFFB0C4DE) : const Color(0xFF415A77),
        ),
        iconColor: isDark ? const Color(0xFFB0C4DE) : const Color(0xFF415A77),
        collapsedIconColor:
            isDark ? const Color(0xFFB0C4DE) : const Color(0xFF415A77),
        backgroundColor: Colors.transparent,
        collapsedBackgroundColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12))),
        children: [
          Text(
            answer,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: isDark ? const Color(0xFFB0C4DE) : const Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }
}
