import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mawela_security/components/create_route.dart';

class ContactPage extends StatefulWidget {
  const ContactPage({super.key});

  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  final int _selectedIndex = 1;
  final CreateRoute route = CreateRoute();

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;

    switch (index) {
      case 0:
        Navigator.of(context).pushReplacement(route.createRoute('/ccreporting', -1.0));
        break;
      case 2:
        Navigator.of(context).pushReplacement(route.createRoute('/about', 1.0));
        break;
      case 3:
        Navigator.of(context).pushReplacement(route.createRoute('/settings', 1.0));
        break;
    }
  }

  Widget _buildServiceButton(
      String title,
      IconData icon,
      String phoneNumber, {
        Color? backgroundColor,
      }) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: backgroundColor ?? Theme.of(context).colorScheme.primary, // Default if none provided
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        leading: Icon(icon, color: Theme.of(context).colorScheme.onPrimary),
        title: Text(title, style: TextStyle(fontSize: 16, color: Theme.of(context).colorScheme.onSurface)),
        onTap: () async {
          final Uri url = Uri(scheme: 'tel', path: phoneNumber);
          if (await canLaunchUrl(url)) await launchUrl(url);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Contact Services",
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Tap any service to call directly.",
                style: TextStyle(
                  fontSize: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),

              _section("Emergency Services"),
              _buildServiceButton('Police', Icons.local_police, '10111'),
              _buildServiceButton('Ambulance', Icons.local_hospital, '10177'),
              _buildServiceButton('Metro Police & Fire Dept.', Icons.fire_truck, '0313610000'),

              _section("Utilities"),
              _buildServiceButton('Electricity', Icons.electrical_services, '0767912449'),
              _buildServiceButton('Water', Icons.water, '0731483477'),

              _section("Mental Health"),
              _buildServiceButton('Mental Health Helpline', Icons.health_and_safety, '0800567567'),
              _buildServiceButton('WhatsApp Guidance (8am–5pm)', Icons.wifi_calling, '0768822775'),

              const SizedBox(height: 16),
            ],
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

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
    );
  }
}