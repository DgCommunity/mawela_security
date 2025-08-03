import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserDetailPage extends StatefulWidget {
  final String userEmail;
  const UserDetailPage({super.key, required this.userEmail});

  @override
  State<UserDetailPage> createState() => _UserDetailPageState();
}

class _UserDetailPageState extends State<UserDetailPage> {
  late TextEditingController _panicNumberController;
  Map<String, dynamic>? userData;

  Future<void> fetchUserData() async {
    final doc = await FirebaseFirestore.instance.collection('Users').doc(widget.userEmail).get();
    final data = doc.data();
    if (data != null) {
      setState(() {
        userData = data;
        _panicNumberController = TextEditingController(text: data['panicNumber'] ?? '');
      });
    }
  }

  Future<void> updatePermissions() async {
    final number = _panicNumberController.text.trim();

    if (number.length != 10 || !RegExp(r'^\d{10}$').hasMatch(number)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid 10-digit panic number.")),
      );
      return;
    }

    await FirebaseFirestore.instance.collection('Users').doc(widget.userEmail).update({
      'canReport': userData!['canReport'],
      'canPanic': userData!['canPanic'],
      'canMedia': userData!['canMedia'],
      'panicNumber': number,
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Updated permissions.")),
    );
  }

  Future<void> deleteUser() async {
    await FirebaseFirestore.instance.collection('Users').doc(widget.userEmail).delete();
    final incidents = await FirebaseFirestore.instance.collection('Incidents')
        .where('user', isEqualTo: widget.userEmail).get();

    for (final doc in incidents.docs) {
      await doc.reference.delete();
    }

    if (context.mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("User and incidents deleted.")));
    }
  }

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  @override
  void dispose() {
    _panicNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (userData == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text("User Details"),
        backgroundColor: colorScheme.surfaceContainerHighest,
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque, // Important!
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Name: ${userData!['name']} ${userData!['surname']}"),
              const SizedBox(height: 4),
              Text("Email: ${widget.userEmail}"),
              const SizedBox(height: 4),
              Text("Username: ${userData!['username']}"),
              const SizedBox(height: 16),
              TextField(
                controller: _panicNumberController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: "Panic Number",
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text("Can Report"),
                value: userData!['canReport'],
                onChanged: (val) => setState(() => userData!['canReport'] = val),
              ),
              SwitchListTile(
                title: const Text("Can Panic"),
                value: userData!['canPanic'],
                onChanged: (val) => setState(() => userData!['canPanic'] = val),
              ),
              SwitchListTile(
                title: const Text("Can Use Media"),
                value: userData!['canMedia'],
                onChanged: (val) => setState(() => userData!['canMedia'] = val),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text("Confirm Deletion"),
                          content: const Text("Are you sure you want to delete this user and all their incidents?"),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
                            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Delete")),
                          ],
                        ),
                      );
                      if (confirmed == true) deleteUser();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.red,
                    ),
                    child: const Text("Delete User"),
                  ),
                  const SizedBox(width: 85),
                  ElevatedButton(
                    onPressed: updatePermissions,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 3,
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    child: const Text("Save Changes"),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}