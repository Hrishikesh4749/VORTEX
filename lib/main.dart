import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/screens/auth/auth_page.dart';
import '/screens/student/dashboard/dashboard_screen.dart';
import '/screens/student/student_details_page.dart';
import '/screens/admin/admin_dashboard_screen.dart';
import 'firebase_options.dart';
import 'widgets/splash_screen.dart';
import 'utils/profile_image_notifier.dart';
import 'utils/app_constants.dart';
import 'utils/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await ProfileImageNotifier.init();
    runApp(const MyApp());
  } catch (e) {
    debugPrint('Failed to initialize Firebase: $e');
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(child: Text('Failed to initialize app: $e')),
        ),
      ),
    );
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _isDarkMode = false;

  // True only for the very first build of this process.
  // Set to false when the splash animation finishes — never reset after that.
  // _isFreshLaunch / AppLifecycleState.resumed is intentionally NOT used
  // because resumed fires during the initial startup sequence and would flip
  // the condition mid-animation, causing the splash to appear twice.
  bool _showSplash = true;

  // Destination lookup starts immediately in initState so that by the time
  // the 2.2-second splash animation finishes, the future is already resolved
  // and the FutureBuilder shows the home screen with no extra delay.
  late Future<_InitialDestination> _destinationFuture;

  @override
  void initState() {
    super.initState();
    _loadDarkModePref();
    _destinationFuture = _getInitialDestination();
  }

  Future<void> _loadDarkModePref() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _isDarkMode = prefs.getBool(AppConstants.prefDarkMode) ?? false;
      });
    }
  }

  void toggleDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _isDarkMode = !_isDarkMode);
    await prefs.setBool(AppConstants.prefDarkMode, _isDarkMode);
  }

  Future<_InitialDestination> _getInitialDestination() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return _InitialDestination.auth;

      await ProfileImageNotifier.init();

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final role =
          userDoc.exists ? (userDoc.data()!['role'] ?? 'student') : 'student';

      if (role == 'admin') return _InitialDestination.adminDashboard;

      final studentDoc = await FirebaseFirestore.instance
          .collection('students')
          .doc(user.uid)
          .get();

      final hasDetails = studentDoc.exists &&
          (studentDoc.data() as Map<String, dynamic>).containsKey('firstName');

      return hasDetails
          ? _InitialDestination.studentDashboard
          : _InitialDestination.studentDetails;
    } catch (e) {
      debugPrint('Error in _getInitialDestination: $e');
      return _InitialDestination.error;
    }
  }

  Widget _buildDestination(_InitialDestination dest) {
    switch (dest) {
      case _InitialDestination.adminDashboard:
        return AdminDashboardScreen(
          toggleDarkMode: toggleDarkMode,
          isDarkMode: _isDarkMode,
        );
      case _InitialDestination.studentDashboard:
        return StudentDashboard(
          toggleDarkMode: toggleDarkMode,
          isDarkMode: _isDarkMode,
        );
      case _InitialDestination.studentDetails:
        return StudentDetailsPage(
          toggleDarkMode: toggleDarkMode,
          isDarkMode: _isDarkMode,
        );
      case _InitialDestination.auth:
        return AuthPage(
          toggleDarkMode: toggleDarkMode,
          isDarkMode: _isDarkMode,
        );
      case _InitialDestination.error:
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Something went wrong loading the app.'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (!mounted) return;
                    setState(() {
                      _destinationFuture = _getInitialDestination();
                    });
                  },
                  child: const Text('Return to Login'),
                ),
              ],
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Vortex Dashboard',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: _showSplash
          // ── Splash plays exactly once ───────────────────────────────
          // _showSplash is only set to false by _onAnimationComplete,
          // which fires after the 2.2-second animation.  Nothing else
          // can set it back to true, so the splash never repeats.
          ? CustomSplashScreen(
              isDarkMode: _isDarkMode,
              onAnimationComplete: () {
                setState(() => _showSplash = false);
              },
            )
          // ── After animation: go straight to the resolved destination ─
          // _destinationFuture started in initState (parallel to splash)
          // so it resolves well before the animation ends.  The waiting
          // branch is a safety net for very slow cold-starts only.
          : FutureBuilder<_InitialDestination>(
              future: _destinationFuture,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  // Rare: Firestore was slower than 2.2 s.
                  // Show a plain branded indicator — never a second splash.
                  return Scaffold(
                    backgroundColor: _isDarkMode
                        ? const Color(0xFF1B263B)
                        : const Color(0xFFFFFFFF),
                    body: Center(
                      child: CircularProgressIndicator(
                        color: _isDarkMode
                            ? const Color(0xFFB0C4DE)
                            : const Color(0xFF415A77),
                        strokeWidth: 3,
                      ),
                    ),
                  );
                }
                return _buildDestination(
                    snapshot.data ?? _InitialDestination.auth);
              },
            ),
    );
  }
}

enum _InitialDestination {
  auth,
  adminDashboard,
  studentDashboard,
  studentDetails,
  error,
}
