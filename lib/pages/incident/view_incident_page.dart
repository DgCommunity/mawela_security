import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../components/format_date_time.dart';
import '../../database/firestore.dart';
import 'incident_detail_page.dart';

class ViewIncident extends StatefulWidget {
  const ViewIncident({super.key});

  @override
  State<ViewIncident> createState() => _ViewIncidentState();
}

class _ViewIncidentState extends State<ViewIncident> {
  DateTimeRange? _selectedDateRange;
  bool _onlyMyIncidents = false;
  bool _onlyUnresolved = false;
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
          .doc(user.email) // ✅ Use email, not uid
          .get();

      if (userDoc.exists) {
        setState(() {
          isAdmin = userDoc.data()?['admin'] == true;
        });
      }
    }
  }

  final FirestoreDatabase database = FirestoreDatabase();
  FormatDateTime format = FormatDateTime();
  final String? currentUserEmail = FirebaseAuth.instance.currentUser?.email;

  Future<void> _showDateRangePickerDialog(BuildContext context) async {
    final theme = Theme.of(context);

    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      initialDateRange: _selectedDateRange,
      helpText: 'Select Incident Date Range',
      saveText: 'Apply',
      cancelText: 'Cancel',
      builder: (context, child) {
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: theme.colorScheme.primary,
              onPrimary: theme.colorScheme.onPrimary,
              surface: theme.colorScheme.surface,
              onSurface: theme.colorScheme.onSurface,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.primary,
              ),
            ),
            dialogTheme:
                DialogThemeData(backgroundColor: theme.colorScheme.surface),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDateRange) {
      setState(() {
        _selectedDateRange = picked;
      });
    }
  }

  Future<String> getUsername(String email) async {
    final result = await FirebaseFirestore.instance
        .collection('Users')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();

    return result.docs.first['username'] ?? email;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      Navigator.pushReplacementNamed(context, '/ccreporting');
                    },
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Reported Incidents',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // Date Range Filter
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                color: theme.colorScheme.surface,
                child: Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                  ),
                  child: ExpansionTile(
                    title: Text(
                      'Filter',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: const Icon(Icons.expand_more),
                    childrenPadding: const EdgeInsets.all(16),
                    children: [
                      if (_selectedDateRange != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            '${format.formatDateTime(_selectedDateRange!.start.toIso8601String(), null)} - '
                                '${format.formatDateTime(_selectedDateRange!.end.toIso8601String(), null)}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              icon: const Icon(Icons.date_range),
                              onPressed: () => _showDateRangePickerDialog(context),
                              label: const Text('Pick Date Range'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton.tonalIcon(
                            icon: const Icon(Icons.refresh),
                            onPressed: () {
                              setState(() {
                                _selectedDateRange = null;
                                _onlyMyIncidents = false;
                                _onlyUnresolved = false;
                              });
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: theme.colorScheme.error,
                              foregroundColor: theme.colorScheme.onError,
                            ),
                            label: const Text('Reset'),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      SwitchListTile(
                        title: const Text('My incidents'),
                        value: _onlyMyIncidents,
                        onChanged: (value) {
                          setState(() => _onlyMyIncidents = value);
                        },
                        secondary: const Icon(Icons.person),
                      ),
                      SwitchListTile(
                        title: const Text('Unresolved incidents'),
                        value: _onlyUnresolved,
                        onChanged: (value) {
                          setState(() => _onlyUnresolved = value);
                        },
                        secondary: const Icon(Icons.error_outline),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Incident Stream
            Expanded(
              child: StreamBuilder(
                stream: database.getIncidentsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final incidents = snapshot.data!.docs;

                  final filteredIncidents = incidents.where((incident) {
                    final data = incident.data() as Map<String, dynamic>;

                    // Check if not removed
                    final bool isNotRemoved = data['removed'] == null || data['removed'] == false;

                    // Check date range
                    bool isInDateRange = true;
                    if (_selectedDateRange != null) {
                      final DateTime incidentDate = DateTime.parse(data['date']);
                      isInDateRange = incidentDate.isAfter(_selectedDateRange!.start) &&
                          incidentDate.isBefore(_selectedDateRange!.end);
                    }

                    // Check if it's the current user's incident
                    bool isMyIncident = true;
                    if (_onlyMyIncidents) {
                      isMyIncident = data['UserEmail'] == currentUserEmail;
                    }

                    // Check if unresolved
                    bool isUnresolved = true;
                    if (_onlyUnresolved) {
                      isUnresolved = data['resolved'] == false;
                    }

                    return isNotRemoved && isInDateRange && isMyIncident && isUnresolved;
                  }).toList();

                  if (filteredIncidents.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(25),
                        child: Text("No Incidents..."),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: filteredIncidents.length,
                    padding: const EdgeInsets.only(bottom: 16),
                    itemBuilder: (context, index) {
                      final incident = filteredIncidents[index];

                      final String formatdate =
                      format.formatDateTime(incident['date'], null);

                      final bool isCurrentUser = incident['UserEmail'] == currentUserEmail;
                      final bool isResolved = incident['resolved'] == true;

                      final Map<String, dynamic> incidentData = {
                        'incidentId': incident['incidentId'],
                        'UserEmail': incident['UserEmail'],
                        'removed': false,
                        'resolved': isResolved,
                        'date': incident['date'],
                        'time': incident['time'],
                        'incidentType': incident['incidentType'],
                        'media': incident['media'],
                        'generalDescription': incident['generalDescription'],
                        'suspectDescription': incident['suspectDescription'],
                        'propertyOption': incident['propertyOption'],
                        'injurySeverity': incident['injurySeverity'],
                        'entryDetails': incident['entryDetails'],
                        'hijackingType': incident['hijackingType'],
                        'hijackingDescription': incident['hijackingDescription'],
                        'hijackingRegistration': incident['hijackingRegistration'],
                        'suspiciousType': incident['suspiciousType'],
                        'latitude': incident['latitude'],
                        'longitude': incident['longitude'],
                      };

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          color: Theme.of(context).colorScheme.primary, // Soft red/green background
                          child: ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            title: Text(
                              '${incident['incidentType']} at ${incident['time']}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.secondary,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: FutureBuilder<String>(
                                future: isCurrentUser
                                    ? Future.value("me")
                                    : getUsername(incident['UserEmail']),
                                builder: (context, snapshot) {
                                  final String reporter = snapshot.connectionState ==
                                      ConnectionState.waiting
                                      ? "loading..."
                                      : snapshot.hasError
                                      ? "deleted user"
                                      : snapshot.data ?? "deleted user";

                                  return Text(
                                    '$formatdate by $reporter',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.secondary,
                                    ),
                                  );
                                },
                              ),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  isResolved ? Icons.check_circle : Icons.error,
                                  color: isResolved ? Colors.green : Colors.redAccent,
                                ),
                                Text(
                                  isResolved ? 'Resolved' : 'Pending',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: isResolved ? Colors.green : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      IncidentDetailPage(incident: incidentData),
                                ),
                              );
                            },
                            onLongPress: isCurrentUser || isAdmin
                                ? () => showModalBottomSheet(
                              context: context,
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                              ),
                              builder: (context) {
                                return SafeArea(
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 12.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (!isResolved)
                                          ListTile(
                                            leading: const Icon(Icons.check_circle_outline),
                                            title: const Text('Resolve Incident'),
                                            onTap: () async {
                                              Navigator.pop(context); // Close bottom sheet

                                              final TextEditingController resolutionController = TextEditingController();

                                              final result = await showDialog<String>(
                                                context: context,
                                                builder: (context) {
                                                  String? errorText;

                                                  return StatefulBuilder(
                                                    builder: (context, setState) {
                                                      return AlertDialog(
                                                        shape: RoundedRectangleBorder(
                                                          borderRadius: BorderRadius.circular(12),
                                                        ),
                                                        title: const Text('Resolve Incident'),
                                                        content: SizedBox(
                                                          width: 350,
                                                          child: Padding(
                                                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                                            child: Column(
                                                              mainAxisSize: MainAxisSize.min,
                                                              children: [
                                                                const Align(
                                                                  alignment: Alignment.centerLeft,
                                                                  child: Text('How was this incident resolved?'),
                                                                ),
                                                                const SizedBox(height: 16),
                                                                TextField(
                                                                  controller: resolutionController,
                                                                  decoration: InputDecoration(
                                                                    labelText: 'Resolution Details',
                                                                    errorText: errorText,
                                                                    border: OutlineInputBorder(
                                                                      borderRadius: BorderRadius.circular(16),
                                                                    ),
                                                                  ),
                                                                  maxLines: 3,
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ),
                                                        actions: [
                                                          TextButton(
                                                            onPressed: () => Navigator.pop(context),
                                                            child: const Text('Cancel'),
                                                          ),
                                                          FilledButton(
                                                            onPressed: () {
                                                              final text = resolutionController.text.trim();
                                                              if (text.isEmpty) {
                                                                setState(() => errorText = 'Resolution is required.');
                                                                return;
                                                              }
                                                              Navigator.pop(context, text);
                                                            },
                                                            child: const Text('Confirm'),
                                                          ),
                                                        ],
                                                      );
                                                    },
                                                  );
                                                },
                                              );

                                              if (result != null && result.isNotEmpty) {
                                                await FirebaseFirestore.instance
                                                    .collection("Incidents")
                                                    .doc(incident.id)
                                                    .update({
                                                  "resolved": true,
                                                  "resolutionNote": result,
                                                });
                                              }
                                            },
                                          ),

                                        if (isAdmin)
                                          ListTile(
                                            leading: const Icon(Icons.delete_outline),
                                            title: const Text('Delete Incident'),
                                            onTap: () async {
                                              Navigator.pop(context);
                                              final confirm = await showDialog(
                                                context: context,
                                                builder: (context) => AlertDialog(
                                                  title: const Text("Confirm Delete"),
                                                  content: const Text("Are you sure you want to delete this incident?"),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () => Navigator.of(context).pop(false),
                                                      child: const Text("Cancel"),
                                                    ),
                                                    TextButton(
                                                      onPressed: () => Navigator.of(context).pop(true),
                                                      child: const Text("Delete"),
                                                    ),
                                                  ],
                                                ),
                                              );
                                              if (confirm == true) {
                                                await FirebaseFirestore.instance
                                                    .collection("Incidents")
                                                    .doc(incident.id)
                                                    .update({"removed": true});
                                              }
                                            },
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            )
                                : null,
                          ),
                        ),
                      );
                    },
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
