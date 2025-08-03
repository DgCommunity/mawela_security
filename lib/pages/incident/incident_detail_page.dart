import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mawela_security/components/format_date_time.dart';
import 'package:mawela_security/database/firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../components/fullscreen_image.dart';
import '../../components/fullscreen_video.dart';
import '../../components/video_widget.dart';
import '../../database/storage.dart';

class IncidentDetailPage extends StatefulWidget {
  final Map<String, dynamic> incident;
  const IncidentDetailPage({super.key, required this.incident});

  @override
  State<IncidentDetailPage> createState() => _IncidentDetailPageState();
}

class _IncidentDetailPageState extends State<IncidentDetailPage> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();
  final FirestoreDatabase database = FirestoreDatabase();
  final FormatDateTime format = FormatDateTime();
  String? address;

  String? incID;

  @override
  void initState() {
    super.initState();
    final incidentID = widget.incident['incidentId'];
    setID(incidentID);
    fetchImages();
    fetchVideos();
    final double latitude = widget.incident['latitude'];
    final double longitude = widget.incident['longitude'];
    getAddressFromLatLng(latitude, longitude).then((result) {
      setState(() {
        address = result;
      });
    });
  }

  void setID(String iD) {
    incID = iD;
  }

  final String currentUserEmail = FirebaseAuth.instance.currentUser?.email ?? '';

  Future<void> fetchImages() async {
    await Provider.of<StorageService>(context, listen: false).fetchImages(incID!);
  }

  Future<void> fetchVideos() async {
    await Provider.of<StorageService>(context, listen: false).fetchVideos(incID!);
  }

  void postComment() {
    if (_commentController.text.isNotEmpty) {
      String comment = _commentController.text;
      database.addComment(comment, incID!);
    }
    _commentController.clear();
  }

  String formatTimestampToTime(Timestamp timestamp) {
    final dateTime = timestamp.toDate();
    return DateFormat('HH:mm').format(dateTime);
  }

  Future<String> getUsername(String email) async {
    final result = await FirebaseFirestore.instance
        .collection('Users')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();

    if (result.docs.isNotEmpty) {
      return result.docs.first['username'] ?? email;
    } else {
      return 'deleted user'; // fallback to email if no username found
    }
  }

  Widget _infoRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        "$label: ${value?.trim().isEmpty ?? true ? 'Not reported' : value}",
        style: const TextStyle(fontSize: 16),
      ),
    );
  }

  Future<String> getAddressFromLatLng(double latitude, double longitude) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(latitude, longitude);

      if (placemarks.isNotEmpty) {
        final Placemark place = placemarks.first;

        // Construct a readable address
        return '${place.street}, ${place.locality}, ${place.administrativeArea}, ${place.country}';
      } else {
        return 'Unknown location';
      }
    } catch (e) {
      debugPrint('Error in reverse geocoding: $e');
      return 'Error retrieving address';
    }
  }

  Future<void> _openMap(String address) async {
    final String googleUrl = 'https://www.google.com/maps/search/?api=1&query=$address';
    final String appleUrl = 'https://maps.apple.com/?q=$address';

    final Uri url = Uri.parse(Platform.isIOS ? appleUrl : googleUrl);

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      throw 'Could not launch map app';
    }
  }

  @override
  Widget build(BuildContext context) {
    final incident = widget.incident;
    final theme = Theme.of(context);

    // Extracting data
    final String incidentID = incident['incidentId'];
    final String userEmail = incident['UserEmail'];
    final String date = format.formatDateTime(incident['date'], null);
    final String time = incident['time'];
    final String type = incident['incidentType'];
    final String? media = incident['media'];
    final String? generalDescription = incident['generalDescription'];
    final String? suspectDescription = incident['suspectDescription'];
    final String? propertyOption = incident['propertyOption'];
    final String? severity = incident['injurySeverity'];
    final String? entry = incident['entryDetails'];
    final String? hijackingType = incident['hijackingType'];
    final String? hijackingDesc = incident['hijackingDescription'];
    final String? hijackingReg = incident['hijackingRegistration'];
    final String? suspiciousType = incident['suspiciousType'];

    setID(incidentID);

    return Consumer<StorageService>(
      builder: (context, storageService, _) {
        final List<String> imageUrls = storageService.imageUrls;
        final List<String> videoUrls = storageService.videoUrls;

        return GestureDetector(
          onTap: () => _commentFocusNode.unfocus(),
          child: Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  // Custom Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Incident Details',
                          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Incident Type
                          Text(type, style: theme.textTheme.headlineMedium),
                          const SizedBox(height: 16),

                          // Incident Details Card
                          Card(
                            elevation: 1,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            margin: const EdgeInsets.only(bottom: 16),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _infoRow("Description", generalDescription),
                                  _infoRow("Suspect Description", suspectDescription),

                                  if (type == 'Theft/Burglary') ...[
                                    _infoRow("Property Entered", propertyOption),
                                    _infoRow("Injury Severity", severity),
                                  ],
                                  if (type == 'Suspicious Activity') ...[
                                    _infoRow("Injury Severity", severity),
                                    _infoRow("Suspicious Type", suspiciousType),
                                  ],
                                  if (type == 'Land Invasion')
                                    _infoRow("Forced Entry", entry),
                                  if (type == 'Hi-Jacking') ...[
                                    _infoRow("Hijacking Type", hijackingType),
                                    _infoRow("Vehicle", hijackingDesc),
                                    _infoRow("Registration", hijackingReg),
                                  ],

                                  _infoRow("Location", address ?? 'Loading address...'),

                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                                    child: ElevatedButton.icon(
                                      onPressed: () => _openMap(address!),
                                      icon: Icon(Icons.map, color: Theme.of(context).colorScheme.onPrimary),
                                      label: Text(
                                        'Open in Maps',
                                        style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Theme.of(context).colorScheme.primary,
                                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Media Section
                          Text("Media Attachments", style: theme.textTheme.titleMedium),
                          const SizedBox(height: 8),
                          if (media == null || (media == 'Picture' && imageUrls.isEmpty) || (media == 'Video' && videoUrls.isEmpty))
                            const Text("No media to display.")
                          else
                            SizedBox(
                              height: 250,
                              child: storageService.isLoading
                                  ? const Center(child: CircularProgressIndicator())
                                  : ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: media == 'Picture' ? imageUrls.length : videoUrls.length,
                                separatorBuilder: (_, __) => const SizedBox(width: 12),
                                itemBuilder: (context, index) {
                                  return GestureDetector(
                                    onTap: () {
                                      if (media == 'Picture') {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => FullScreenImageView(imageUrl: imageUrls[index]),
                                          ),
                                        );
                                      } else {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => FullScreenVideoView(videoUrl: videoUrls[index]),
                                          ),
                                        );
                                      }
                                    },
                                    child: Card(
                                      elevation: 4,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                      clipBehavior: Clip.hardEdge,
                                      child: SizedBox(
                                        width: 300,
                                        child: media == 'Picture'
                                            ? Hero(
                                          tag: imageUrls[index],
                                          child: Image.network(
                                            imageUrls[index],
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                            const Center(child: Text('Image not available')),
                                          ),
                                        )
                                            : Hero(
                                          tag: videoUrls[index],
                                          child: VideoPlayerWidget(videoUrl: videoUrls[index]),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),

                          const SizedBox(height: 24),

                          // Reporter Info
                          Align(
                            alignment: Alignment.center,
                            child: Column(
                              children: [
                                FutureBuilder<String>(
                                  future: getUsername(userEmail),
                                  builder: (context, snapshot) {
                                    final displayName = snapshot.connectionState == ConnectionState.waiting
                                        ? 'loading...'
                                        : snapshot.hasError
                                        ? 'unknown'
                                        : snapshot.data ?? userEmail;
                                    return Text(
                                      'Reported by: $displayName at $time',
                                      style: const TextStyle(fontStyle: FontStyle.italic),
                                    );
                                  },
                                ),
                                Text('Date: $date', style: const TextStyle(fontStyle: FontStyle.italic)),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),
                          Text("Comments", style: theme.textTheme.headlineSmall),
                          const Divider(),

                          // Comments Section
                          StreamBuilder(
                            stream: database.getCommentsStream(incidentID),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return const Center(child: CircularProgressIndicator());
                              }
                              if (snapshot.data == null || snapshot.data!.docs.isEmpty) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 24.0),
                                  child: Center(child: Text("No comments...")),
                                );
                              }

                              final comments = snapshot.data!.docs;
                              return ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: comments.length,
                                itemBuilder: (context, index) {
                                  final comment = comments[index];
                                  final message = comment['Comment'];
                                  final commentUserEmail = comment['UserEmail'];
                                  final Timestamp timestamp = comment['TimeStamp'];
                                  final isCurrentUser = commentUserEmail == currentUserEmail;

                                  return FutureBuilder<String>(
                                    future: getUsername(commentUserEmail),
                                    builder: (context, snapshot) {
                                      final displayName = snapshot.connectionState == ConnectionState.waiting
                                          ? 'loading...'
                                          : snapshot.hasError
                                          ? 'unknown'
                                          : snapshot.data ?? commentUserEmail;

                                      return Align(
                                        alignment: isCurrentUser ? Alignment.centerRight : Alignment.centerLeft,
                                        child: Container(
                                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                                          margin: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 12.0),
                                          padding: const EdgeInsets.symmetric(vertical: 10.0, horizontal: 16.0),
                                          decoration: BoxDecoration(
                                            color: isCurrentUser
                                                ? theme.colorScheme.primary
                                                : theme.colorScheme.primary,
                                            borderRadius: BorderRadius.only(
                                              topLeft: const Radius.circular(16),
                                              topRight: const Radius.circular(16),
                                              bottomLeft: Radius.circular(isCurrentUser ? 16 : 0),
                                              bottomRight: Radius.circular(isCurrentUser ? 0 : 16),
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                            isCurrentUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                            children: [
                                              if (!isCurrentUser)
                                                Text(
                                                  displayName,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: theme.colorScheme.onSurfaceVariant,
                                                  ),
                                                ),
                                              Text(
                                                message,
                                                style: TextStyle(
                                                  color: isCurrentUser
                                                      ? theme.colorScheme.onPrimary
                                                      : theme.colorScheme.onSurfaceVariant,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                formatTimestampToTime(timestamp),
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: isCurrentUser
                                                      ? theme.colorScheme.onPrimary.withOpacity(0.8)
                                                      : theme.colorScheme.onSurfaceVariant.withOpacity(0.6),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Comment Input Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commentController,
                            focusNode: _commentFocusNode,
                            maxLines: null,
                            decoration: InputDecoration(
                              hintText: 'Add a comment...',
                              filled: true,
                              fillColor: theme.colorScheme.surface,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0)),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12.0),
                                borderSide: BorderSide(color: theme.colorScheme.primary),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: postComment,
                          icon: const Icon(Icons.send),
                          color: theme.colorScheme.onPrimary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

}
