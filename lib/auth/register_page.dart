import 'package:mawela_security/auth/permissions_page.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../database/firestore.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final PageController _pageController = PageController();
  int currentPage = 0;
  bool showPasswordRules = false;
  String? errorMessage;
  bool isLoading = false;

  // Text Controllers
  final usernameController = TextEditingController();
  final nameController = TextEditingController();
  final surnameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final FirestoreDatabase db = FirestoreDatabase();

  Widget _buildRule(String text, bool passed) {
    return Row(
      children: [
        Icon(passed ? Icons.check_circle : Icons.cancel,
            color: passed ? Colors.green : Colors.red, size: 18),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: passed ? Colors.green : Colors.red)),
      ],
    );
  }

  bool isValidEmail(String email) {
    final emailRegex = RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  bool isValidPassword(String password) {
    return password.length >= 8 &&
        password.contains(RegExp(r'[A-Z]')) &&
        password.contains(RegExp(r'\d'));
  }

  void handleNext() async {
    setState(() => errorMessage = null);

    if (currentPage == 0) {
      if (nameController.text.trim().isEmpty || surnameController.text.trim().isEmpty) {
        setState(() => errorMessage = 'Please enter both name and surname.');
        return;
      }
    }

    if (currentPage == 1) {
      final username = usernameController.text.trim();

      if (username.isEmpty) {
        setState(() => errorMessage = 'Please enter a username.');
        return;
      }

      if (!RegExp(r'^[a-zA-Z0-9._]{4,}$').hasMatch(username)) {
        setState(() => errorMessage = 'Username must be at least 4 characters and use only letters, numbers, . or _ (no spaces).');
        return;
      }

      if (!await db.isUsernameUnique(username)) {
        setState(() => errorMessage = 'Username is already taken.');
        return;
      }
    }

    if (currentPage == 2) {
      String email = emailController.text.trim();
      String password = passwordController.text;

      if (!isValidEmail(email)) {
        setState(() => errorMessage = 'Please enter a valid email address.');
        return;
      }

      if (!isValidPassword(password)) {
        setState(() {
          errorMessage = 'Password does not meet the requirements.';
          showPasswordRules = true;
        });
        return;
      }
    }

    if (currentPage < 2) {
      setState(() => currentPage++);
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      registerUser();
    }
  }

  void handleBack() {
    if (currentPage > 0) {
      setState(() => currentPage--);
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void registerUser() async {
    setState(() => isLoading = true);
    try {
      UserCredential cred = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      String? fcmToken = await FirebaseMessaging.instance.getToken();

      await FirebaseFirestore.instance.collection('Users').doc(cred.user!.email).set({
        'username': usernameController.text.trim(),
        'name': nameController.text.trim(),
        'surname': surnameController.text.trim(),
        'email': emailController.text.trim().toLowerCase(),
        'canReport': true,
        'canPanic': true,
        'canMedia': true,
        'admin': false,
        'panicNumber': '0815718654',
        'fcmToken': fcmToken,
        'onDate': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const PermissionsPage()),
        );
      }
    } catch (e) {
      String userFriendlyError = 'Something went wrong. Please try again.';
      if (e is FirebaseAuthException) {
        switch (e.code) {
          case 'email-already-in-use':
            userFriendlyError = 'That email is already registered.';
            break;
          case 'invalid-email':
            userFriendlyError = 'Invalid email address.';
            break;
          case 'weak-password':
            userFriendlyError = 'Your password is too weak.';
            break;
        }
      }
      setState(() => errorMessage = userFriendlyError);
    }
    finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> generateSuggestedUsername() async {
    String base = '${nameController.text.trim().toLowerCase()}.${surnameController.text.trim().toLowerCase()}';
    String candidate = base;
    int counter = 1;

    while (!await db.isUsernameUnique(candidate)) {
      candidate = '$base$counter';
      counter++;
    }

    setState(() {
      usernameController.text = candidate;
    });
  }

  Widget buildStepContent(int index) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
    );

    switch (index) {
      case 0:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Step 1: Personal Details", style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: 'Name', border: inputBorder),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: surnameController,
              decoration: InputDecoration(labelText: 'Surname', border: inputBorder),
            ),
          ],
        );
      case 1:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Step 2: Choose Username", style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            TextField(
              controller: usernameController,
              decoration: InputDecoration(
                labelText: 'Username',
                hintText: 'e.g., john.smith',
                border: inputBorder,
                focusedBorder: inputBorder.copyWith(
                  borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
                ),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: generateSuggestedUsername,
              style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
              ),
              icon: Icon(Icons.refresh, color: Theme.of(context).colorScheme.onPrimary),
              label: Text("Suggest Username", style: Theme.of(context).textTheme.bodyMedium),
            ),
          ],
        );
      case 2:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Step 3: Account Setup", style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            TextField(
              controller: emailController,
              decoration: InputDecoration(labelText: 'Email', border: inputBorder),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passwordController,
              obscureText: true,
              onChanged: (_) => setState(() {
                showPasswordRules = true;
                errorMessage = null;
              }),
              decoration: InputDecoration(
                labelText: 'Password',
                border: inputBorder,
                errorText: showPasswordRules && !isValidPassword(passwordController.text) ? '' : null,
                focusedBorder: inputBorder.copyWith(
                  borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
                ),
              ),
            ),
            if (showPasswordRules)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Password must contain:", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    _buildRule("At least 8 characters", passwordController.text.length >= 8),
                    _buildRule("At least one uppercase letter", passwordController.text.contains(RegExp(r'[A-Z]'))),
                    _buildRule("At least one number", passwordController.text.contains(RegExp(r'\d'))),
                  ],
                ),
              ),
          ],
        );
      default:
        return const SizedBox();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: PageView.builder(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 3,
                    itemBuilder: (_, index) {
                      return AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: buildStepContent(index),
                      );
                    },
                  ),
                ),
              ),
              if (errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(errorMessage!,
                      style: const TextStyle(color: Colors.red)),
                ),
              if (!isLoading)
                Row(
                  children: [
                    if (currentPage > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: handleBack,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Theme.of(context).colorScheme.secondary,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(
                            "Back",
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.secondary
                            ),
                          ),
                        ),
                      ),
                    if (currentPage > 0) const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: handleNext,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Theme.of(context).colorScheme.secondary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(currentPage < 2 ? "Next" : "Register"),
                      ),
                    ),
                  ],
                )
              else
                const CircularProgressIndicator(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                      "Have an account already?",
                      style: theme.textTheme.bodyMedium
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context); // or navigate to your LoginPage
                    },
                    child: Text(
                      "Sign in",
                      style: TextStyle(color: Theme.of(context).colorScheme.secondary),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}