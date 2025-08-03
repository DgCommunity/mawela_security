import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() => _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  bool incidentsSubscribed = false;
  bool commentsSubscribed = false;

  @override
  void initState() {
    super.initState();
    _loadSubscriptionPreferences();
  }

  Future<void> _loadSubscriptionPreferences() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      incidentsSubscribed = prefs.getBool('subscribed_Incidents') ?? true;
      commentsSubscribed = prefs.getBool('subscribed_Comments') ?? true;
    });
  }

  Future<void> _toggleSubscription(String topic, bool subscribe) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    if (subscribe) {
      await FirebaseMessaging.instance.subscribeToTopic(topic);
    } else {
      await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
    }
    await prefs.setBool('subscribed_$topic', subscribe);

    setState(() {
      if (topic == 'Incidents') {
        incidentsSubscribed = subscribe;
      } else if (topic == 'Comments') {
        commentsSubscribed = subscribe;
      }
    });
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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back button + title row
              Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Back',
                  ),
                  const SizedBox(width: 4),
                  Text(
                    "Notification Settings",
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _section("Manage your notifications"),
              SwitchListTile(
                title: const Text('Incident Alerts'),
                subtitle: const Text('Get notified of new incidents.'),
                value: incidentsSubscribed,
                onChanged: (value) => _toggleSubscription('Incidents', value),
              ),
              SwitchListTile(
                title: const Text('Incident Comments'),
                subtitle: const Text('Get notified when someone comments on your incident.'),
                value: commentsSubscribed,
                onChanged: (value) => _toggleSubscription('Comments', value),
              ),
            ],
          ),
        ),
      ),
    );
  }
}