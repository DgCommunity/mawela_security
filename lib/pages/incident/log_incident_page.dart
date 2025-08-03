import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mawela_security/database/storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:uuid/uuid.dart';
import '../../database/firestore.dart';

class LogIncident extends StatefulWidget {
  const LogIncident({super.key});

  @override
  State<LogIncident> createState() => _LogIncidentState();
}

class _LogIncidentState extends State<LogIncident>
    with SingleTickerProviderStateMixin {
  String? selectedIncident;
  String? selectedInjuryOption;
  String? selectedHijackingOption;
  String? selectedMediaOption;
  String? selectedPropertyOption;
  String? selectedSuspectDescriptionOption;
  String? selectedInjurySeverityOption;
  String? selectedActivityOption;
  String? entryOption;
  String uniqueId = '';
  int imageCount = 5;
  int videoCount = 1;
  int audioCount = 3;
  bool audioBool = false, videoBool = false, picBool = false;
  bool UcanMedia = false;
  bool UcanPanic = false;
  bool UcanReport = false;
  String UpanicNumber = "0815718654";
  double? selectedLatitude;
  double? selectedLongitude;

  bool isDateTimeInvalid = false;
  bool isLocationInvalid = false;

  final FocusNode generalDescriptionFocusNode = FocusNode();
  final FocusNode suspectDescriptionFocusNode = FocusNode();

  final TextEditingController generalDescriptionController =
      TextEditingController();
  final TextEditingController hijackingDescriptionController =
      TextEditingController();
  final TextEditingController suspectDescriptionController =
      TextEditingController();
  final TextEditingController hijackingRegController = TextEditingController();

  DateTime? selectedDate;
  TimeOfDay? selectedTime;

  final List<String> incidentTypes = [
    'Theft/Burglary',
    'Hi-Jacking',
    'Suspicious Activity',
    'Land Invasion',
  ];
  final List<String> yesNoOptions = ['Yes', 'No'];
  final List<String> injuryOptions = ['Yes', 'No', 'Unsure'];
  final List<String> hijackingOptions = ['Attempted Hijacking', 'Hijacking'];
  final List<String> mediaOptions = ['Picture', 'Video', 'Audio'];
  final List<String> injurySeverityOptions = ['Mild', 'Moderate', 'Severe'];
  final List<String> activityOptions = [
    'Potential Theft/Burglary',
    'Watching houses',
    'Following vehicles',
    'Loitering around the area'
  ];

  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    generateUID();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    imageCount = 5;
    videoCount = 1;
    audioCount = 3;

    User? currentUser = FirebaseAuth.instance.currentUser;  // currentUser is of type User?
    if (currentUser != null) {
      getUserDocument(currentUser);  // Pass User object, not UserCredential
    }
  }

  Future<void> _pickDateTime() async {
    DateTime? date = await showDatePicker(
      builder: (context, child) {
        return Theme(
          data: Theme.of(context),
          child: child!,
        );
      },
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (date != null) {
      TimeOfDay? time = await showTimePicker(
        builder: (context, child) {
          return Theme(
            data: Theme.of(context),
            child: child!,
          );
        },
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (time != null) {
        setState(() {
          selectedDate = date;
          selectedTime = time;
        });
      }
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

  setUserVars(bool canReport, bool canPanic, bool canMedia, String panicNumber) {
    UcanMedia = canMedia;
    UcanPanic = canPanic;
    UcanReport = canReport;
    UpanicNumber = panicNumber;
  }

  void generateUID() {
    const uuid = Uuid();
    uniqueId = uuid.v4();
  }

  bool _validateFields() {
    setState(() {
      isDateTimeInvalid = selectedDate == null || selectedTime == null;
    });

    // Trigger animation if fields are invalid
    if (isDateTimeInvalid || isLocationInvalid) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }

    return selectedIncident != null && !isDateTimeInvalid && !isLocationInvalid;
  }

  final FirestoreDatabase database = FirestoreDatabase();
  User? user = FirebaseAuth.instance.currentUser;

  void _reportIncident() async {
    showDialog(
      context: context,
      barrierDismissible: false, // Prevent closing the dialog
      builder: (context) {
        return const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Expanded(child: Text("Getting your location...")),
            ],
          ),
        );
      },
    );

    await _selectLocation();

    Navigator.of(context).pop();

    if (!_validateFields()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all mandatory fields.')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirm Report"),
        content: const Text("Are you sure you want to report this incident?"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: Text(
              "No",
              style: TextStyle(
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              final dateTime = DateTime(
                selectedDate?.year ?? DateTime.now().year,
                selectedDate?.month ?? DateTime.now().month,
                selectedDate?.day ?? DateTime.now().day,
                selectedTime?.hour ?? 0,
                selectedTime?.minute ?? 0,
              );

              final Map<String, dynamic> incidentData = {
                'incidentId': uniqueId,
                'UserEmail': user!.email,
                'removed': false,
                'resolved' : false,
                'resolutionNote': '',
                'date': dateTime.toIso8601String(),
                'time': selectedTime?.format(context),
                'timestamp': FieldValue.serverTimestamp(),
                'incidentType': selectedIncident,
                'media': selectedMediaOption,
                'generalDescription': generalDescriptionController.text,
                'suspectDescription': suspectDescriptionController.text,
                'injurySeverity': selectedInjurySeverityOption,
                'entryDetails': entryOption,
                'propertyOption': selectedPropertyOption,
                'hijackingType': selectedHijackingOption,
                'hijackingDescription': hijackingDescriptionController.text,
                'hijackingRegistration': hijackingRegController.text,
                'suspiciousType': selectedActivityOption,
                'latitude': selectedLatitude,
                'longitude': selectedLongitude,
              };

              database.addIncident(incidentData);
              Navigator.of(context).pop(); // Close confirm dialog
              _showSuccessDialog();
            },
            child: Text(
              "Yes",
              style: TextStyle(
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Report Successful"),
        content: const Text(
            "Your incident has been reported successfully. Do you want to report another incident?"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.pushReplacementNamed(context, '/ccreporting');
              setState(() {
                selectedIncident = null;
                entryOption = null;
                selectedInjuryOption = null;
                selectedPropertyOption = null;
                selectedMediaOption = null;
                selectedSuspectDescriptionOption = null;
                selectedInjurySeverityOption = null;
                generalDescriptionController.clear();
                suspectDescriptionController.clear();
                selectedDate = null;
                selectedTime = null;
                selectedLatitude = null;
                selectedLongitude = null;
              });
            },
            child: Text(
              "No",
              style: TextStyle(
                  color: Theme.of(context).textTheme.bodySmall?.color),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() {
                selectedIncident = null;
                selectedInjuryOption = null;
                selectedMediaOption = null;
                selectedSuspectDescriptionOption = null;
                selectedPropertyOption = null;
                selectedInjurySeverityOption = null;
                entryOption = null;
                generalDescriptionController.clear();
                suspectDescriptionController.clear();
                selectedDate = null;
                selectedTime = null;
                selectedLatitude = null;
                selectedLongitude = null;
                imageCount = 5;
              });
            },
            child: Text(
              "Yes",
              style: TextStyle(
                  color: Theme.of(context).textTheme.bodySmall?.color),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    generalDescriptionFocusNode.dispose();
    suspectDescriptionFocusNode.dispose();
    generalDescriptionController.dispose();
    suspectDescriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location services are disabled.')),
      );
      return;
    }

    // Check permission
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission denied.')),
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Location permissions are permanently denied. Please enable them in settings.')),
      );
      return;
    }

    // Get current location
    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    setState(() {
      selectedLatitude = position.latitude;
      selectedLongitude = position.longitude;
      isLocationInvalid = false;
    });
  }

  StorageService storageService = StorageService();

  void _uploadMedia() {
    if (imageCount > 0) {
      storageService.uploadImage(uniqueId);
    }
  }

  void _uploadVideo() {
    if (videoCount > 0) {
      storageService.uploadVideo(uniqueId);
    }
  }

  void _uploadAudio() {
    if (audioCount > 0) {
      //LOGIC
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () {
        generalDescriptionFocusNode.unfocus();
        suspectDescriptionFocusNode.unfocus();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              // Header with back button and title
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
                      'Log an Incident',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              // Body content
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  children: [
                    // Incident Type Dropdown
                    DropdownButtonFormField<String>(
                      value: selectedIncident,
                      hint: const Text("Select Incident Type"),
                      onChanged: (value) {
                        setState(() {
                          selectedIncident = value;
                        });
                      },
                      items: incidentTypes.map((type) {
                        return DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        );
                      }).toList(),
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Further fields only if incident is selected
                    if (selectedIncident != null) ...[
                      // Date & Time Picker
                      ElevatedButton(
                        onPressed: _pickDateTime,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                          side: BorderSide(
                            color: isDateTimeInvalid ? Colors.red : Colors.transparent,
                            width: 2.0,
                          ),
                        ),
                        child: Text(
                          selectedDate != null && selectedTime != null
                              ? 'Date: ${selectedDate.toString().split(' ')[0]}, Time: ${selectedTime!.format(context)}'
                              : 'Select Date and Time *',
                        ),
                      ),

                      const SizedBox(height: 16),
                      if (selectedIncident == 'Theft/Burglary') ...[
                        TextField(
                          controller: generalDescriptionController,
                          focusNode: generalDescriptionFocusNode,
                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                  color: Theme.of(context).colorScheme.secondary),
                            ),
                            labelStyle: TextStyle(
                                color: Theme.of(context).textTheme.labelSmall?.color),
                            labelText: "Enter a concise description of the theft",
                          ),
                          maxLines: null,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Provide as much detail as possible.",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: selectedPropertyOption,
                          hint: const Text("Did the suspect(s) enter your property?"),
                          onChanged: (value) {
                            setState(() {
                              selectedPropertyOption = value;
                            });
                          },
                          items: yesNoOptions.map((option) {
                            return DropdownMenuItem(
                              value: option,
                              child: Text(option),
                            );
                          }).toList(),
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: isDateTimeInvalid
                                    ? Colors.red
                                    : Colors.transparent,
                                width: 2.0,
                              ),
                            ),
                            contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Select if suspect(s) breached property.",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: selectedInjuryOption,
                          hint: const Text("Was anyone injured?"),
                          onChanged: (value) {
                            setState(() {
                              selectedInjuryOption = value;
                            });
                          },
                          items: injuryOptions.map((option) {
                            return DropdownMenuItem(
                              value: option,
                              child: Text(option),
                            );
                          }).toList(),
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: isDateTimeInvalid
                                    ? Colors.red
                                    : Colors.transparent,
                                width: 2.0,
                              ),
                            ),
                            contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Select if there were any injuries.",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        if (selectedInjuryOption == 'Yes') ...[
                          DropdownButtonFormField<String>(
                            value: selectedInjurySeverityOption,
                            hint: const Text("Select current state of injuries."),
                            onChanged: (value) {
                              setState(() {
                                selectedInjurySeverityOption = value;
                              });
                            },
                            items: injurySeverityOptions.map((option) {
                              return DropdownMenuItem(
                                value: option,
                                child: Text(option),
                              );
                            }).toList(),
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: isDateTimeInvalid
                                      ? Colors.red
                                      : Colors.transparent,
                                  width: 2.0,
                                ),
                              ),
                              contentPadding:
                              const EdgeInsets.symmetric(horizontal: 16),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Specify the severity of the injury.",
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ] else if (selectedIncident == 'Hi-Jacking') ...[
                        TextField(
                          controller: generalDescriptionController,
                          focusNode: generalDescriptionFocusNode,
                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                  color: Theme.of(context).colorScheme.secondary),
                            ),
                            labelStyle: TextStyle(
                                color: Theme.of(context).textTheme.labelSmall?.color),
                            labelText: "Enter a concise description of the hijacking",
                          ),
                          maxLines: null,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Provide as much detail as possible.",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: selectedHijackingOption,
                          hint: const Text("Specify the hijacking details"),
                          onChanged: (value) {
                            setState(() {
                              selectedHijackingOption = value;
                            });
                          },
                          items: hijackingOptions.map((option) {
                            return DropdownMenuItem(
                              value: option,
                              child: Text(option),
                            );
                          }).toList(),
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: isDateTimeInvalid
                                    ? Colors.red
                                    : Colors.transparent,
                                width: 2.0,
                              ),
                            ),
                            contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Select attempted or successful hijack.",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        if (selectedHijackingOption == 'Hijacking') ...[
                          TextField(
                            controller: hijackingDescriptionController,
                            focusNode: generalDescriptionFocusNode,
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                    color: Theme.of(context).colorScheme.secondary),
                              ),
                              labelStyle: TextStyle(
                                  color:
                                  Theme.of(context).textTheme.labelSmall?.color),
                              labelText: "What vehicle were you driving?",
                            ),
                            maxLines: null,
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Specify make/model/colour/stand-out features.",
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: hijackingRegController,
                            focusNode: generalDescriptionFocusNode,
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                    color: Theme.of(context).colorScheme.secondary),
                              ),
                              labelStyle: TextStyle(
                                  color:
                                  Theme.of(context).textTheme.labelSmall?.color),
                              labelText: "What is your vehicle registration?",
                            ),
                            maxLines: null,
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Specify number plate.",
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ] else if (selectedIncident == 'Suspicious Activity') ...[
                        TextField(
                          controller: generalDescriptionController,
                          focusNode: generalDescriptionFocusNode,
                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                  color: Theme.of(context).colorScheme.secondary),
                            ),
                            labelStyle: TextStyle(
                                color: Theme.of(context).textTheme.labelSmall?.color),
                            labelText: "Enter a concise description of the activity",
                          ),
                          maxLines: null,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Provide as much detail as possible.",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: selectedActivityOption,
                          hint: const Text("Specify the suspicious activity details"),
                          onChanged: (value) {
                            setState(() {
                              selectedActivityOption = value;
                            });
                          },
                          items: activityOptions.map((option) {
                            return DropdownMenuItem(
                              value: option,
                              child: Text(option),
                            );
                          }).toList(),
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: isDateTimeInvalid
                                    ? Colors.red
                                    : Colors.transparent,
                                width: 2.0,
                              ),
                            ),
                            contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Specify type of suspicious activity.",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 8),
                      ] else if (selectedIncident == 'Land Invasion') ...[
                        TextField(
                          controller: generalDescriptionController,
                          focusNode: generalDescriptionFocusNode,
                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                  color: Theme.of(context).colorScheme.secondary),
                            ),
                            labelStyle: TextStyle(
                                color: Theme.of(context).textTheme.labelSmall?.color),
                            labelText: "Enter a concise description of the invasion",
                          ),
                          maxLines: null,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Provide as much detail as possible.",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: entryOption,
                          hint: const Text("Did the suspect(s) enter by force?"),
                          onChanged: (value) {
                            setState(() {
                              entryOption = value;
                            });
                          },
                          items: yesNoOptions.map((option) {
                            return DropdownMenuItem(
                              value: option,
                              child: Text(option),
                            );
                          }).toList(),
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: isDateTimeInvalid
                                    ? Colors.red
                                    : Colors.transparent,
                                width: 2.0,
                              ),
                            ),
                            contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Specify community entry and exit.",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: selectedInjuryOption,
                          hint: const Text("Was anyone injured?"),
                          onChanged: (value) {
                            setState(() {
                              selectedInjuryOption = value;
                            });
                          },
                          items: injuryOptions.map((option) {
                            return DropdownMenuItem(
                              value: option,
                              child: Text(option),
                            );
                          }).toList(),
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: isDateTimeInvalid
                                    ? Colors.red
                                    : Colors.transparent,
                                width: 2.0,
                              ),
                            ),
                            contentPadding:
                            const EdgeInsets.symmetric(horizontal: 16),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Specify severity of injury.",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        if (selectedInjuryOption == 'Yes') ...[
                          DropdownButtonFormField<String>(
                            value: selectedInjurySeverityOption,
                            hint: const Text("Select current state of injuries."),
                            onChanged: (value) {
                              setState(() {
                                selectedInjurySeverityOption = value;
                              });
                            },
                            items: injurySeverityOptions.map((option) {
                              return DropdownMenuItem(
                                value: option,
                                child: Text(option),
                              );
                            }).toList(),
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: isDateTimeInvalid
                                      ? Colors.red
                                      : Colors.transparent,
                                  width: 2.0,
                                ),
                              ),
                              contentPadding:
                              const EdgeInsets.symmetric(horizontal: 16),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Specify the severity of the injury.",
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],

                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: selectedMediaOption,
                        hint: const Text("Do you have any media to attach?"),
                        onChanged: (value) {
                          setState(() {
                            selectedMediaOption = value;
                          });
                        },
                        items: mediaOptions.map((option) {
                          return DropdownMenuItem(
                            value: option,
                            child: Text(option),
                          );
                        }).toList(),
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Select if you have any media (picture/video/audio) to attach.",
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      if (selectedMediaOption == 'Picture') ...[
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: picBool ? Colors.red : Colors.transparent,
                              width: 2.3,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: ElevatedButton(
                            onPressed: () {
                              if (UcanMedia == true) {
                                _uploadMedia();
                                setState(() {
                                  imageCount--;
                                  if (imageCount < 0) {
                                    imageCount = 0;
                                    picBool = true;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Maximum uploads exceeded.')),
                                    );
                                  }
                                });
                              } else {
                                showDialog(
                                  context: context,
                                  builder: (BuildContext context) {
                                    return AlertDialog(
                                      title: const Text('Permission Denied'),
                                      content: const Text('You no longer have permission to upload media, please contact admin for support'),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.of(context).pop(); // Close the dialog
                                          },
                                          child: const Text('OK'),
                                        ),
                                      ],
                                    );
                                  },
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              foregroundColor: Theme.of(context).textTheme.bodySmall?.color,
                            ),
                            child: const Text("Upload Photos"),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Uploads left: $imageCount",
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ] else if (selectedMediaOption == 'Video') ...[
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: videoBool ? Colors.red : Colors.transparent,
                              width: 2.3,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: ElevatedButton(
                            onPressed: () {
                              if (UcanMedia == true) {
                                _uploadVideo();
                                setState(() {
                                  videoCount--;
                                  if (videoCount < 0) {
                                    videoCount = 0;
                                    videoBool = true;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Maximum uploads exceeded.')),
                                    );
                                  }
                                });
                              } else {
                                showDialog(
                                  context: context,
                                  builder: (BuildContext context) {
                                    return AlertDialog(
                                      title: const Text('Permission Denied'),
                                      content: const Text('You no longer have permission upload media, please contact admin for support'),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.of(context).pop(); // Close the dialog
                                          },
                                          child: const Text('OK'),
                                        ),
                                      ],
                                    );
                                  },
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              foregroundColor: Theme.of(context).textTheme.bodySmall?.color,
                            ),
                            child: const Text("Upload Video"),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Uploads left: $videoCount",
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ] else if (selectedMediaOption == 'Audio') ...[
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: audioBool ? Colors.red : Colors.transparent,
                              width: 2.3,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: ElevatedButton(
                            onPressed: () {
                              if (UcanMedia == true) {
                                _uploadAudio();
                                setState(() {
                                  audioCount--;
                                  if (audioCount < 0) {
                                    audioCount = 0;
                                    audioBool = true;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Maximum uploads exceeded.')),
                                    );
                                  }
                                });
                              } else {
                                showDialog(
                                  context: context,
                                  builder: (BuildContext context) {
                                    return AlertDialog(
                                      title: const Text('Permission Denied'),
                                      content: const Text('You no longer have permission to upload media, please contact admin for support'),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.of(context).pop(); // Close the dialog
                                          },
                                          child: const Text('OK'),
                                        ),
                                      ],
                                    );
                                  },
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              foregroundColor: Theme.of(context).textTheme.bodySmall?.color,
                            ),
                            child: const Text("Upload Audio"),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Uploads left: $audioCount",
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: selectedSuspectDescriptionOption,
                        hint: const Text("Do you have suspect(s) descriptions?"),
                        onChanged: (value) {
                          setState(() {
                            selectedSuspectDescriptionOption = value;
                          });
                        },
                        items: yesNoOptions.map((option) {
                          return DropdownMenuItem(
                            value: option,
                            child: Text(option),
                          );
                        }).toList(),
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Select if you have descriptions of suspect(s).",
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      if (selectedSuspectDescriptionOption == 'Yes') ...[
                        TextField(
                          controller: suspectDescriptionController,
                          focusNode: suspectDescriptionFocusNode,
                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                  color: Theme.of(context).colorScheme.secondary),
                            ),
                            labelStyle: TextStyle(
                                color: Theme.of(context).textTheme.labelSmall?.color),
                            labelText: "Enter a concise description of suspect(s)",
                          ),
                          maxLines: null,
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "Provide any available descriptions of suspect(s).",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _reportIncident,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor:
                          Theme.of(context).textTheme.bodySmall?.color,
                        ),
                        child: const Text("Report Incident"),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
