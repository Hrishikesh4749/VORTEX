import 'package:flutter/material.dart';

class HelpScreen extends StatelessWidget {
  final bool isDarkMode;
  const HelpScreen({super.key, required this.isDarkMode});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Help',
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
              _sectionHeader('Step-by-Step Guides', isDark),
              const SizedBox(height: 10),
              _buildGuideTile(
                context,
                isDark,
                title: 'How to navigate the Dashboard',
                content: '1. Home tab — view your submission progress.\n'
                    '2. Documents tab — upload or re-upload documents.\n'
                    '3. Notifications tab — see status updates from admins.',
              ),
              _buildGuideTile(
                context,
                isDark,
                title: 'How to upload a document',
                content: '1. Tap the document card in the Documents tab.\n'
                    '2. Fill in the required details form.\n'
                    '3. On the upload screen, tap "Pick Image" and choose a clear photo.\n'
                    '4. Review the OCR results, then tap "Upload".',
              ),
              _buildGuideTile(
                context,
                isDark,
                title: 'What to do if a document is rejected',
                content: '1. Open the Notifications tab.\n'
                    '2. Tap the rejection notification.\n'
                    '3. You will be taken to the re-upload screen automatically.\n'
                    '4. Upload a clearer image and submit again.',
              ),
              _buildGuideTile(
                context,
                isDark,
                title: 'How to update your profile',
                content:
                    '1. Tap the avatar icon in the top-right of the Dashboard.\n'
                    '2. Select "Profile" from the menu.\n'
                    '3. Tap the edit icon next to a field to change it.\n'
                    '4. Tap the green checkmark to save.',
              ),
              const SizedBox(height: 24),
              _sectionHeader('Contact Support', isDark),
              const SizedBox(height: 10),
              _buildContactTile(
                isDark,
                icon: Icons.email_outlined,
                title: 'Email Support',
                subtitle: 'support@vortexapp.com',
              ),
              _buildContactTile(
                isDark,
                icon: Icons.phone_outlined,
                title: 'Phone Support',
                subtitle: '+91 98765 43210',
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, bool isDark) => Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isDark ? const Color(0xFFFFFFFF) : const Color(0xFF1B263B),
          ),
        ),
      );

  Widget _buildGuideTile(
    BuildContext context,
    bool isDark, {
    required String title,
    required String content,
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
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: isDark ? const Color(0xFFFFFFFF) : const Color(0xFF1B263B),
          ),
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
            content,
            style: TextStyle(
              fontSize: 13,
              height: 1.6,
              color: isDark ? const Color(0xFFB0C4DE) : const Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactTile(
    bool isDark, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Card(
      color: isDark ? const Color(0xFF2A3A5A) : Colors.white,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFF415A77).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: const Color(0xFF415A77), size: 22),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: isDark ? const Color(0xFFFFFFFF) : const Color(0xFF1B263B),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? const Color(0xFFB0C4DE) : const Color(0xFF415A77),
          ),
        ),
      ),
    );
  }
}
