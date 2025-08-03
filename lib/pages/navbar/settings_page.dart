import 'package:mawela_security/pages/privacy_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mawela_security/components/create_route.dart';
import 'package:mawela_security/components/pdf_viewer.dart';
import 'package:mawela_security/providers/theme_provider.dart';

import '../../auth/admin_page.dart';
import 'notification_setting_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final int _selectedIndex = 3;
  final User? currentUser = FirebaseAuth.instance.currentUser;
  Map<String, dynamic>? user;
  bool isLoading = true;
  bool signingOut = false;

  final CreateRoute route = CreateRoute();

  @override
  void initState() {
    super.initState();
    fetchUserDetails();
  }

  Future<void> fetchUserDetails() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? cachedName = prefs.getString('userName');
    String? cachedSurname = prefs.getString('userSurname');
    String? cachedEmail = prefs.getString('userEmail');
    bool cachedAdmin = prefs.getBool('isAdmin') ?? false;

    if (cachedName != null && cachedSurname != null && cachedEmail != null) {
      setState(() {
        user = {
          'name': cachedName,
          'surname': cachedSurname,
          'email': cachedEmail,
          'admin': cachedAdmin,
        };
        isLoading = false;
      });
    }

    try {
      DocumentSnapshot<Map<String, dynamic>> snapshot = await FirebaseFirestore
          .instance
          .collection("Users")
          .doc(currentUser!.email)
          .get();

      if (snapshot.exists) {
        String newName = snapshot.data()?['name'] ?? '';
        String newSurname = snapshot.data()?['surname'] ?? '';
        String newEmail = snapshot.data()?['email'] ?? '';
        bool isAdmin = snapshot.data()?['admin'] ?? false;

        await prefs.setBool('isAdmin', isAdmin);

        await prefs.setString('userName', newName);
        await prefs.setString('userSurname', newSurname);
        await prefs.setString('userEmail', newEmail);

        setState(() {
          user = snapshot.data();
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacement(
            route.createRoute('/ccreporting', -1.0));
        break;
      case 1:
        Navigator.of(context).pushReplacement(
            route.createRoute('/contact', -1.0));
        break;
      case 2:
        Navigator.of(context).pushReplacement(
            route.createRoute('/about', -1.0));
        break;
    }
  }

  Future<void> logout() async {
    if (mounted) {
      setState(() {
        signingOut = true;
      });
    }

    await FirebaseAuth.instance.signOut();
    await Future.delayed(const Duration(milliseconds: 300));

    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    }
  }

  void showSigningOutDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
      const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text("Signing out..."),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text("Confirm Logout"),
            content: const Text("Are you sure you want to log out?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(context); // Close confirm dialog
                  showSigningOutDialog(); // Show spinner
                  await logout();
                  if (mounted) {
                    Navigator.pop(context); // Close signing out spinner
                    Navigator.pushNamedAndRemoveUntil(
                        context, '/login', (_) => false);
                  }
                },
                child: const Text("Log Out"),
              ),
            ],
          ),
    );
  }

  Widget _buildSettingCard(String title,
      IconData icon,
      VoidCallback onTap, {
        Color? iconColor,
        Color? backgroundColor,
      }) {
    final colorScheme = Theme
        .of(context)
        .colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: backgroundColor ?? colorScheme.primary,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 12),
        leading: Icon(icon, color: iconColor ?? colorScheme.onPrimary),
        title: Text(title,
            style: TextStyle(fontSize: 16, color: colorScheme.onSurface)),
        onTap: onTap,
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme
        .of(context)
        .colorScheme;

    if (signingOut) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text("Signing out...", style: TextStyle(fontSize: 16)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: fetchUserDetails,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 20),
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : user == null
                ? const Center(child: Text("No Data"))
                : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Hey ${user?['name'] ?? 'User'}!",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user!['email'],
                  style: TextStyle(
                      fontSize: 16, color: colorScheme.onSurfaceVariant),
                ),
                _section("General"),
                _buildSettingCard(
                  "Notification Settings",
                  Icons.notifications,
                      () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NotificationSettingsPage()),
                  ),
                ),
                _buildSettingCard(
                  "Privacy & Security",
                  Icons.lock,
                      () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PrivacySecurityPage()),
                  ),
                ),
                _buildSettingCard(
                  Provider
                      .of<ThemeProvider>(context, listen: false)
                      .checkTheme()
                      ? "Dark Mode"
                      : "Light Mode",
                  Icons.palette,
                      () =>
                      Provider
                          .of<ThemeProvider>(context, listen: false)
                          .toggleTheme(),
                ),
                _buildSettingCard(
                  "Terms & Conditions",
                  Icons.help_outline,
                      () =>
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const PdfViewerPage(
                                  assetPath: 'assets/terms_conditions.pdf'),
                        ),
                      ),
                ),
                _section("Actions"),
                // _buildSettingCard(
                //   "Exit Module",
                //   Icons.exit_to_app,
                //       () =>
                //       Navigator.pushNamedAndRemoveUntil(
                //           context, '/module', (_) => false),
                //   iconColor: Colors.red,
                // ),
                _buildSettingCard(
                  "Logout",
                  Icons.logout,
                  _showLogoutDialog,
                  iconColor: Colors.red,
                ),
                if (user?['admin'] == true)
                  _buildSettingCard(
                    "Admin Panel",
                    Icons.admin_panel_settings,
                        () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AdminPage()),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.phone), label: 'Contact'),
          NavigationDestination(icon: Icon(Icons.info), label: 'About'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
