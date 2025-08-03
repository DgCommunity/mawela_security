import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../components/silent_panic_toggle.dart';
import 'change_password_page.dart';
import 'change_username_page.dart';
import 'delete_account_page.dart';
import 'package:path/path.dart' as p;

class PrivacySecurityPage extends StatefulWidget {
  const PrivacySecurityPage({super.key});

  @override
  State<PrivacySecurityPage> createState() => _PrivacySecurityPageState();
}

class _PrivacySecurityPageState extends State<PrivacySecurityPage> {
  bool isAdmin = false;

  @override
  void initState() {
    super.initState();
    checkIfAdmin();
  }

  Future<void> checkIfAdmin() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection("Users")
          .doc(user.email)
          .get();

      if (userDoc.exists && mounted) {
        setState(() {
          isAdmin = userDoc.data()?['admin'] == true;
        });
      }
    }
  }

  Future<bool> _checkStoragePermission() async {
    if (Platform.isAndroid && (await Permission.manageExternalStorage.isGranted)) {
      return true;
    }

    final status = await Permission.manageExternalStorage.request();
    return status.isGranted;
  }

  Future<void> _downloadWeeklyReport(BuildContext context) async {
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 7));

    final hasPermission = await _checkStoragePermission();

    if (!hasPermission) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Storage Permission Needed"),
          content: const Text(
            "To save the weekly report, the app needs access to your device's storage. "
                "Please enable it in app settings.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () {
                openAppSettings();
                Navigator.of(context).pop();
              },
              child: const Text("Open Settings"),
            ),
          ],
        ),
      );
      return;
    }

    try {
      final query = await FirebaseFirestore.instance
          .collection('Incidents')
          .where('removed', isEqualTo: false)
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(sevenDaysAgo))
          .get();

      final rows = <List<dynamic>>[];

      rows.add([
        'incidentId',
        'UserEmail',
        'incidentType',
        'date',
        'time',
        'resolved',
        'resolutionNote',
        'latitude',
        'longitude',
        'description',
        'injurySeverity',
        'media',
        'entryDetails',
        'propertyOption',
        'suspectDescription',
        'hijackingType',
        'hijackingDescription',
        'hijackingRegistration',
        'suspiciousType'
      ]);

      for (var doc in query.docs) {
        final data = doc.data();

        rows.add([
          data['incidentId'],
          data['UserEmail'],
          data['incidentType'],
          data['date'],
          data['time'],
          data['resolved'],
          data['resolutionNote'],
          data['latitude'],
          data['longitude'],
          data['generalDescription'],
          data['injurySeverity'],
          data['media'],
          data['entryDetails'],
          data['propertyOption'],
          data['suspectDescription'],
          data['hijackingType'],
          data['hijackingDescription'],
          data['hijackingRegistration'],
          data['suspiciousType'],
        ]);
      }

      final csvData = const ListToCsvConverter().convert(rows);

      final dir = await Directory('/storage/emulated/0/Download');
      final file = File(p.join(dir.path, 'weekly_incident_report.csv'));
      await file.writeAsString(csvData);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Report saved to: ${file.path}")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Privacy & Security',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Change Password
            Card(
              child: ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('Change Password'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
                  );
                },
              ),
            ),

            // Change Username
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Change Username'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ChangeUsernamePage()),
                  );
                },
              ),
            ),

            const SilentPanicToggle(),

            if (isAdmin)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.download),
                  label: Text(
                    "Download Weekly Report",
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary
                    ),
                  ),
                  onPressed: () => _downloadWeeklyReport(context),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

            // Delete Account
            Card(
              child: ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text(
                  'Delete Account',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DeleteAccountPage()),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}