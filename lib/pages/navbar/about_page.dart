import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mawela_security/components/create_route.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  final int _selectedIndex = 2;
  final User? currentUser = FirebaseAuth.instance.currentUser;
  Map<String, dynamic>? user; // To store user data
  bool isLoading = true; // To track loading state

  @override
  void initState() {
    super.initState();
    fetchUserDetails(); // Fetch user details when the page initializes
  }

  Future<void> fetchUserDetails() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? cachedName = prefs.getString('userName');

    if (cachedName != null) {
      // If a cached name exists, use it
      setState(() {
        user = {'name': cachedName}; // Populate user data with cached name
        isLoading = false; // Set loading to false
      });
    }

    try {
      DocumentSnapshot<Map<String, dynamic>> snapshot = await FirebaseFirestore.instance
          .collection("Users")
          .doc(currentUser!.email)
          .get();

      if (snapshot.exists) {
        String newName = snapshot.data()?['name'];
        await prefs.setString('userName', newName); // Cache the new name
        setState(() {
          user = snapshot.data(); // Store user data
          isLoading = false; // Set loading to false
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false; // Set loading to false in case of error
      });
      // Optionally handle the error, e.g., show a message
    }
  }

  Future<void> _refreshUserDetails() async {
    await fetchUserDetails(); // Refresh user details
  }

  CreateRoute route = CreateRoute();

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;

    // Navigate to the selected page based on indexes
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacement(route.createRoute('/ccreporting', -1.0));
        break;
      case 1:
        Navigator.of(context).pushReplacement(route.createRoute('/contact', -1.0));
        break;
      case 2:
        break; // Do nothing for the current page
      case 3:
        Navigator.of(context).pushReplacement(route.createRoute('/settings', 1.0));
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: RefreshIndicator(
        onRefresh: _refreshUserDetails,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 20),
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : user != null
                ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "About This App",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Welcome, ${user!['name']}.",
                  style: TextStyle(
                    fontSize: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  "Mawela Amabutho Security Services is a trusted name in security, built on a foundation of experience, discipline, and unwavering commitment. Our team of skilled professionals delivers tailored security solutions, combining advanced technology with hands-on expertise. Whether safeguarding businesses, individuals, or critical assets, we operate with precision and dedication, ensuring safety in every environment.",
                  style: TextStyle(
                    fontSize: 16,
                    color: colorScheme.onSurface,
                  ),
                  softWrap: true,
                ),
                const SizedBox(height: 16),
                Text(
                  "By downloading and using this app you can:",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "1. Report Incidents\n"
                      "2. View Reported Incidents\n"
                      "3. Select an appropriate incident type\n"
                      "4. Log the Time and Location\n"
                      "5. Describe Incidents and Criminals\n"
                      "6. Attach Media (Audio, Photo, Video)\n"
                      "7. Comment on Reported Incidents\n"
                      "8. Access Core Emergency Numbers\n"
                      "9. Panic Button to a designated number\n"
                      "10. Email & Push notifications\n"
                      "11. Light/Dark mode",
                  style: TextStyle(
                    fontSize: 16,
                    color: colorScheme.onSurface,
                  ),
                  softWrap: true,
                ),
                const SizedBox(height: 16),
                Text(
                  "",
                  style: TextStyle(
                    fontSize: 16,
                    color: colorScheme.onSurface,
                  ),
                  softWrap: true,
                ),
                const SizedBox(height: 16),
                Text(
                  "For more information, visit our website below:",
                  style: TextStyle(
                    fontSize: 16,
                    color: colorScheme.onSurface,
                  ),
                  softWrap: true,
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () async {
                    final url = Uri.parse('https://mawelasecurity.co.za/');
                    final success = await launchUrl(url, mode: LaunchMode.externalApplication);

                    if (!success) {
                      // Prevent crash by showing a SnackBar or print error
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Could not open the website')),
                      );
                    }
                  },
                  child: Text(
                    'Mawela Amabutho Security',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.blue,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            )
                : Center(
              child: Text(
                "No Data",
                style: TextStyle(
                  fontSize: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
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
