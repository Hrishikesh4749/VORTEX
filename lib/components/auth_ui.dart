import 'package:flutter/material.dart';

Widget buildAuthUI({
  required String title,
  required GlobalKey<FormState> formKey,
  TextEditingController? nameController, // Added for name input
  required TextEditingController emailController,
  required TextEditingController passwordController,
  TextEditingController? confirmPasswordController,
  required bool obscurePassword,
  bool? obscureConfirmPassword,
  required VoidCallback togglePasswordVisibility,
  VoidCallback? toggleConfirmPasswordVisibility,
  required bool isLoading,
  required VoidCallback onSubmit,
  required String buttonText,
  required String toggleText,
  required VoidCallback onToggle,
  required bool isSignIn,
  required TabController tabController,
  VoidCallback? onForgotPassword,
  bool isDarkMode = false, // FIX: auth screens now honour dark mode
}) {
  // Theme-aware palette.
  final Color pageTop =
      isDarkMode ? const Color(0xFF1B263B) : const Color(0xFFFFFFFF);
  final Color pageBottom =
      isDarkMode ? const Color(0xFF0A111F) : const Color(0xFFF5F7FA);
  final Color cardColor =
      isDarkMode ? const Color(0xFF2A3A5A) : const Color(0xFFFFFFFF);
  final Color fieldFill =
      isDarkMode ? const Color(0xFF3B4A6B) : const Color(0xFFF1F5F9);
  final Color textColor =
      isDarkMode ? const Color(0xFFFFFFFF) : const Color(0xFF1B263B);
  final Color hintColor =
      isDarkMode ? const Color(0xFFB0C4DE) : const Color(0xFF6B7280);
  final Color tabBarBg =
      isDarkMode ? const Color(0xFF1B263B) : const Color(0xFFF1F5F9);
  final Color linkColor =
      isDarkMode ? const Color(0xFFB0C4DE) : const Color(0xFF415A77);

  InputDecoration fieldDecoration(String hint, {Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: hintColor),
      filled: true,
      fillColor: fieldFill,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      errorStyle: const TextStyle(color: Color(0xFFEF4444)),
      suffixIcon: suffixIcon,
    );
  }

  return Scaffold(
    body: Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [pageTop, pageBottom],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // App Name
                  Text(
                    'VORTEX',
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 42,
                      letterSpacing: 2.0,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Container for the login form
                  Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDarkMode ? 0.3 : 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        // Tab Bar
                        Container(
                          decoration: BoxDecoration(
                            color: tabBarBg,
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: TabBar(
                            controller: tabController,
                            labelColor: const Color(0xFFFFFFFF),
                            unselectedLabelColor: hintColor,
                            indicatorSize: TabBarIndicatorSize.tab,
                            indicator: BoxDecoration(
                              color: const Color(0xFF415A77),
                              borderRadius: BorderRadius.circular(50),
                            ),
                            dividerColor: Colors.transparent,
                            overlayColor: WidgetStateProperty.all(
                              Colors.transparent,
                            ),
                            tabs: const [
                              Tab(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 10,
                                  ),
                                  child: Text('Sign In'),
                                ),
                              ),
                              Tab(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 10,
                                  ),
                                  child: Text('Sign Up'),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 30),

                        // Form
                        Form(
                          key: formKey,
                          child: Column(
                            children: [
                              // Name Input (Sign Up only)
                              if (!isSignIn && nameController != null) ...[
                                TextFormField(
                                  controller: nameController,
                                  style: TextStyle(color: textColor),
                                  decoration: fieldDecoration('Full Name'),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter your full name';
                                    }
                                    if (value.trim().length < 2) {
                                      return 'Name must be at least 2 characters long';
                                    }
                                    return null;
                                  },
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  buildCounter: (
                                    context, {
                                    required currentLength,
                                    required isFocused,
                                    maxLength,
                                  }) =>
                                      null,
                                ),
                                const SizedBox(height: 16),
                              ],

                              // Email Input
                              TextFormField(
                                controller: emailController,
                                style: TextStyle(color: textColor),
                                decoration: fieldDecoration('Email'),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter your email';
                                  }
                                  if (!RegExp(
                                    r'^[^@]+@[^@]+\.[^@]+',
                                  ).hasMatch(value)) {
                                    return 'Please enter a valid email address';
                                  }
                                  return null;
                                },
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                buildCounter: (
                                  context, {
                                  required currentLength,
                                  required isFocused,
                                  maxLength,
                                }) =>
                                    null,
                              ),

                              const SizedBox(height: 16),

                              // Password Input
                              TextFormField(
                                controller: passwordController,
                                obscureText: obscurePassword,
                                style: TextStyle(color: textColor),
                                decoration: fieldDecoration(
                                  'Password',
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: hintColor,
                                    ),
                                    onPressed: togglePasswordVisibility,
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter your password';
                                  }
                                  if (value.length < 6) {
                                    return 'Password must be at least 6 characters long';
                                  }
                                  return null;
                                },
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                buildCounter: (
                                  context, {
                                  required currentLength,
                                  required isFocused,
                                  maxLength,
                                }) =>
                                    null,
                              ),

                              // Confirm Password (for Sign Up only)
                              if (confirmPasswordController != null &&
                                  obscureConfirmPassword != null &&
                                  toggleConfirmPasswordVisibility != null) ...[
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: confirmPasswordController,
                                  obscureText: obscureConfirmPassword,
                                  style: TextStyle(color: textColor),
                                  decoration: fieldDecoration(
                                    'Confirm Password',
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        obscureConfirmPassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        color: hintColor,
                                      ),
                                      onPressed:
                                          toggleConfirmPasswordVisibility,
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please confirm your password';
                                    }
                                    if (value != passwordController.text) {
                                      return 'Passwords do not match';
                                    }
                                    return null;
                                  },
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  buildCounter: (
                                    context, {
                                    required currentLength,
                                    required isFocused,
                                    maxLength,
                                  }) =>
                                      null,
                                ),
                              ],

                              const SizedBox(height: 20),

                              // Forgot Password (Sign In only)
                              if (isSignIn && onForgotPassword != null)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton(
                                    onPressed: onForgotPassword,
                                    child: Text(
                                      'Forgot password?',
                                      style: TextStyle(color: linkColor),
                                    ),
                                  ),
                                ),

                              // Toggle Links
                              const SizedBox(height: 10),
                              Center(
                                child: GestureDetector(
                                  onTap: () {
                                    onToggle();
                                    tabController.animateTo(isSignIn ? 1 : 0);
                                  },
                                  child: _buildToggleLink(
                                      toggleText, linkColor, isSignIn),
                                ),
                              ),

                              const SizedBox(height: 30),

                              // Submit Button
                              Container(
                                width: double.infinity,
                                height: 50,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      Color(0xFF415A77),
                                      Color(0xFF1B263B),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ElevatedButton(
                                  onPressed: isLoading ? null : onSubmit,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: isLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                      : Text(
                                          buttonText,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFFFFFFFF),
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Renders the "Don't have an account? [Sign Up]" toggle link so the action
/// word is visually distinct — underlined and slightly bolder — making it
/// clear it's tappable.
Widget _buildToggleLink(String toggleText, Color linkColor, bool isSignIn) {
  // Split off the last word (the action: "Sign Up" / "Sign in")
  final lastSpace = toggleText.lastIndexOf(' ');
  if (lastSpace == -1) {
    return Text(
      toggleText,
      style: TextStyle(
        color: linkColor,
        decoration: TextDecoration.underline,
        decorationColor: linkColor,
      ),
    );
  }
  final prefix = toggleText.substring(0, lastSpace + 1);
  final action = toggleText.substring(lastSpace + 1);

  return RichText(
    text: TextSpan(
      style: TextStyle(color: linkColor, fontSize: 14),
      children: [
        TextSpan(text: prefix),
        TextSpan(
          text: action,
          style: TextStyle(
            color: linkColor,
            fontWeight: FontWeight.bold,
            decoration: TextDecoration.underline,
            decorationColor: linkColor,
          ),
        ),
      ],
    ),
  );
}
