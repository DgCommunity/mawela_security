import 'package:mawela_security/pages/navbar/home_page.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionsPage extends StatefulWidget {
  const PermissionsPage({super.key});

  @override
  State<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends State<PermissionsPage> {
  bool _cameraAccepted = false;
  bool _microphoneAccepted = false;
  bool _locationAccepted = false;
  bool _notificationsAccepted = false;
  bool _submissionSuccessful = false;

  Future<void> _requestPermission(Permission permission) async {
    final status = await permission.request();
    if (status.isGranted) {
      setState(() {
        if (permission == Permission.camera) _cameraAccepted = true;
        if (permission == Permission.microphone) _microphoneAccepted = true;
        if (permission == Permission.location) _locationAccepted = true;
        if (permission == Permission.notification) _notificationsAccepted = true;
      });
    } else if (status.isDenied || status.isPermanentlyDenied) {
      openAppSettings();
    }
  }

  void _onSubmit() async {
    if (_cameraAccepted &&
        _microphoneAccepted &&
        _locationAccepted &&
        _notificationsAccepted) {
      await Future.wait([
        Permission.camera.request(),
        Permission.microphone.request(),
        Permission.location.request(),
        Permission.notification.request(),
      ]);

      setState(() => _submissionSuccessful = true);

      await Future.delayed(const Duration(seconds: 2));

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please accept all terms and conditions',
            style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Permissions',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please grant the following permissions to continue:',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 14),
              Center(
                child: TextButton(
                  onPressed: () async {
                    final camera = await Permission.camera.request();
                    final mic = await Permission.microphone.request();
                    final location = await Permission.location.request();
                    final notif = await Permission.notification.request();

                    setState(() {
                      _cameraAccepted = camera.isGranted;
                      _microphoneAccepted = mic.isGranted;
                      _locationAccepted = location.isGranted;
                      _notificationsAccepted = notif.isGranted;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    minimumSize: const Size.fromHeight(40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Accept All'),
                ),
              ),
              const SizedBox(height: 24),
              if (!_submissionSuccessful) ...[
                _buildPermissionButton(
                  'Camera Access',
                  'Allow access to your camera.',
                  _cameraAccepted,
                  Permission.camera,
                ),
                _buildPermissionButton(
                  'Microphone Access',
                  'Allow access to your microphone.',
                  _microphoneAccepted,
                  Permission.microphone,
                ),
                _buildPermissionButton(
                  'Location Access',
                  'Allow access to your location.',
                  _locationAccepted,
                  Permission.location,
                ),
                _buildPermissionButton(
                  'Notification Access',
                  'Allow notifications from this app.',
                  _notificationsAccepted,
                  Permission.notification,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _onSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Submit'),
                ),
              ] else ...[
                Text(
                  'Success! All permissions have been granted. Welcome to Mawela Security!',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.green[700],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionButton(
      String title, String subtitle, bool accepted, Permission permission) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 2,
      color: colorScheme.primary,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        title: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        trailing: ElevatedButton(
          onPressed: () => _requestPermission(permission),
          style: ElevatedButton.styleFrom(
            backgroundColor: accepted ? Colors.green : colorScheme.surface,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(accepted ? 'Accepted' : 'Request'),
        ),
      ),
    );
  }
}