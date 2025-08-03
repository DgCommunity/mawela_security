import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mawela_security/components/create_route.dart';
import '../../components/incident_dashboard.dart';
import '../../database/firestore.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  bool UcanReport = false;
  bool UcanPanic = false;
  bool UcanMedia = false;
  String UpanicNumber = "0815718654";

  final FirestoreDatabase firestoreDatabase = FirestoreDatabase();

  @override
  void initState() {
    super.initState();

    // Fetch user document when the page opens
    User? currentUser = FirebaseAuth.instance.currentUser;  // currentUser is of type User?
    if (currentUser != null) {
      getUserDocument(currentUser);  // Pass User object, not UserCredential
    }
  }

  Future<void> getUserDocument(User? user) async {
    if (user != null) {
      // Fetch the document from Firestore using the user's email as the document ID
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection("Users")
          .doc(user.email) // Accessing the email from the User object
          .get();

      // Check if the document exists
      if (userDoc.exists) {
        // Extract the data from the document snapshot
        bool canReport = userDoc.get('canReport');
        bool canPanic = userDoc.get('canPanic');
        bool canMedia = userDoc.get('canMedia');
        String panicNumber = userDoc.get('panicNumber') ?? "0815718654";

        setUserVars(canReport, canPanic, canMedia, panicNumber);
      } else {
        print('Document does not exist!');
      }
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });

    CreateRoute route = CreateRoute();

    switch (index) {
      case 0:
        break;
      case 1:
        Navigator.of(context).pushReplacement(route.createRoute('/contact', 1.0));
        break;
      case 2:
        Navigator.of(context).pushReplacement(route.createRoute('/about', 1.0));
        break;
      case 3:
        Navigator.of(context).pushReplacement(route.createRoute('/settings', 1.0));
        break;
    }
  }

  setUserVars(bool canReport, bool canPanic, bool canMedia, String panicNumber) {
    UcanMedia = canMedia;
    UcanPanic = canPanic;
    UcanReport = canReport;
    UpanicNumber = panicNumber;
  }

  // void _showAnnouncementDialog(BuildContext context) {
  //   showDialog(
  //     context: context,
  //     builder: (BuildContext context) {
  //       return StreamBuilder<QuerySnapshot>(
  //         stream: FirebaseFirestore.instance
  //             .collection('Announcements')
  //             .snapshots(),
  //         builder: (context, snapshot) {
  //           if (snapshot.connectionState == ConnectionState.waiting) {
  //             return const AlertDialog(
  //               title: Text('Announcement'),
  //               content: Center(child: CircularProgressIndicator()), // Loading indicator
  //             );
  //           }
  //
  //           if (snapshot.hasError) {
  //             return const AlertDialog(
  //               title: Text('Announcement'),
  //               content: Text('Error loading announcement.'),
  //             );
  //           }
  //
  //           if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
  //             return const AlertDialog(
  //               title: Text('Announcement'),
  //               content: Text('No announcement available.'),
  //             );
  //           }
  //
  //           // Get the announcement text from the document
  //           String announcementText = snapshot.data!.docs.first['Announcement'];
  //
  //           return AlertDialog(
  //             title: const Text('Announcement'),
  //             content: Text(announcementText), // Display the fetched announcement text
  //             actions: <Widget>[
  //               TextButton(
  //                 onPressed: () {
  //                   Navigator.of(context).pop(); // Close the dialog
  //                 },
  //                 child: const Text('OK'),
  //               ),
  //             ],
  //           );
  //         },
  //       );
  //     },
  //   );
  // }

  Widget _buildMenuItem(
      BuildContext context, {
        required String title,
        required IconData icon,
        required VoidCallback onTap,
      }) {
    return Card(
      color: Theme.of(context).colorScheme.primary,
      elevation: 3,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 90,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.onSurface),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.start,
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, size: 18, color: Colors.blueGrey),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool isOverlayVisible = false;

  Future<void> _blinkAndPlaySoundThenCall(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final isSilent = prefs.getBool('silentPanic') ?? false;

    _logPanicInBackground(); // Always log/report

    if (isSilent) {
      // ✅ Silent Panic confirmation dialog
      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber, color: Colors.red),
              SizedBox(width: 8),
              Text('Silent Panic Sent'),
            ],
          ),
          content: const Text(
            'Your panic alert was sent silently',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    if (isOverlayVisible) return;
    isOverlayVisible = true;

    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) {
        return _BlinkingRedOverlay(
          onFinish: () async {
            overlayEntry.remove();
            isOverlayVisible = false;

            final Uri url = Uri(scheme: 'tel', path: UpanicNumber);
            if (await canLaunchUrl(url)) {
              await launchUrl(url, mode: LaunchMode.externalApplication);
            } else {
              debugPrint('Could not launch dialer for $UpanicNumber');
            }
          },
        );
      },
    );

    overlay.insert(overlayEntry);
    await _playAlertMultipleTimes(3);
  }

  Future<void> _logPanicInBackground() async {
    double? latitude;
    double? longitude;

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      LocationPermission permission = await Geolocator.checkPermission();

      if (!serviceEnabled) {
        debugPrint('Location services disabled.');
      } else if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        Position position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);
        latitude = position.latitude;
        longitude = position.longitude;
      } else {
        debugPrint('Location permission not granted.');
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
    }

    await firestoreDatabase.logPanicEvent(
      latitude: latitude,
      longitude: longitude,
    );
  }

  Future<void> _playAlertMultipleTimes(int repeatCount) async {
    final player = AudioPlayer();

    for (int i = 0; i < repeatCount; i++) {
      await player.play(AssetSource('audio/alert.mp3'));
      await player.onPlayerComplete.first; // Wait for current playback to finish
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Replaces the AppBar with an in-body title
                Text(
                  "Mawela Security",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),

                // Panic Button at top right
                Align(
                  alignment: Alignment.topRight,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 145),
                    child: GestureDetector( // 🔁 Wrap the entire Container
                      onTap: () {
                        if (UcanPanic == true) {
                          _blinkAndPlaySoundThenCall(context);
                        } else {
                          showDialog(
                            context: context,
                            builder: (BuildContext context) {
                              return AlertDialog(
                                title: const Text('Permission Denied'),
                                content: const Text('You no longer have permission to use the panic button. Please contact admin for support.'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(),
                                    child: const Text('OK'),
                                  ),
                                ],
                              );
                            },
                          );
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.green[700],
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              color: Color.fromRGBO(144, 238, 144, 0.4),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        margin: const EdgeInsets.only(bottom: 16, right: 8),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.warning, color: Colors.white, size: 20),
                                SizedBox(width: 8),
                                Text(
                                  'Panic',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 8),
                            Text(
                              "Urgent Assist",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                Text(
                  "What would you like to do?",
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: _buildMenuItem(
                        context,
                        title: "Report Incidents",
                        icon: Icons.wysiwyg,
                        onTap: () {
                          if (UcanReport == true) {
                            Navigator.pushNamed(context, '/logincident');
                          } else {
                            showDialog(
                              context: context,
                              builder: (BuildContext context) {
                                return AlertDialog(
                                  title: const Text('Permission Denied'),
                                  content: const Text('You no longer have permission to report, please contact admin for support.'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.of(context).pop(),
                                      child: const Text('OK'),
                                    ),
                                  ],
                                );
                              },
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: _buildMenuItem(
                        context,
                        title: "View Incidents",
                        icon: Icons.visibility_rounded,
                        onTap: () {
                          Navigator.pushNamed(context, '/viewincident');
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),
                Text(
                  "Incident Dashboard",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),

                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 3,
                  color: Theme.of(context).colorScheme.primary,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: IncidentDashboard(
                      totalIncidents: firestoreDatabase.getTotalReportedIncidents(),
                      todayIncidents: firestoreDatabase.getIncidentsStream(),
                    ),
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
      // floatingActionButton: FloatingActionButton(
      //   onPressed: () {
      //     _showAnnouncementDialog(context);
      //   },
      //   backgroundColor: colorScheme.onSurface,
      //   child: Icon(
      //       Icons.campaign,
      //       color: colorScheme.surface,
      //   ),
      // ),
      // floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

}

class _BlinkingRedOverlay extends StatefulWidget {
  final VoidCallback onFinish;

  const _BlinkingRedOverlay({required this.onFinish});

  @override
  _BlinkingRedOverlayState createState() => _BlinkingRedOverlayState();
}

class _BlinkingRedOverlayState extends State<_BlinkingRedOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.0, end: 0.8).animate(_controller);

    // Start a timer to stop blinking after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      widget.onFinish(); // Notify parent
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            return Container(
              color: Colors.red.withOpacity(_animation.value),
            );
          },
        ),
      ),
    );
  }
}