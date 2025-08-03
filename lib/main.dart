import 'package:mawela_security/auth/auth.dart';
import 'package:mawela_security/database/firebase_messaging.dart';
import 'package:mawela_security/database/storage.dart';
import 'package:mawela_security/firebase_options.dart';
import 'package:mawela_security/pages/navbar/about_page.dart';
import 'package:mawela_security/pages/navbar/contact_page.dart';
import 'package:mawela_security/auth/login_page.dart';
import 'package:mawela_security/auth/permissions_page.dart';
import 'package:mawela_security/pages/navbar/settings_page.dart';
import 'package:mawela_security/pages/module_page.dart';
import 'package:mawela_security/pages/navbar/home_page.dart';
import 'package:mawela_security/pages/incident/log_incident_page.dart';
import 'package:mawela_security/auth/terms_page.dart';
import 'package:mawela_security/pages/incident/view_incident_page.dart';
import 'package:mawela_security/providers/theme_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth/killswitch_page.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  //test@gmail.com
  //tester123
  //shorebird patch --platforms=android --release-version=2.2.0+1
  //shorebird release android --artifact apk
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await FirebaseMessaging.instance.subscribeToTopic('Incidents');
  await FirebaseMessaging.instance.subscribeToTopic('Comments');

  SharedPreferences prefs = await SharedPreferences.getInstance();
  prefs.setBool('subscribed_Incidents', true);
  prefs.setBool('subscribed_Comments', true);

  await FirebaseAPI().initNotifications();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => StorageService()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: Provider.of<ThemeProvider>(context).themeData,
      navigatorKey: navigatorKey,
      home: const AuthPage(),
      //home: const KillswitchPage(), //<--- KILLSWITCH
      routes: {
        '/ccreporting': (context) => const HomePage(),
        '/viewincident': (context) => const ViewIncident(),
        '/logincident': (context) => const LogIncident(),
        '/settings': (context) => const SettingsPage(),
        '/about': (context) => const AboutPage(),
        '/module': (context) => const ModulePage(),
        '/contact': (context) => const ContactPage(),
        '/permission': (context) => const PermissionsPage(),
        '/login': (context) => const LoginScreen(),
        '/terms': (context) => const TermsPage(),
      },
    );
  }
}
