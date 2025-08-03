import 'package:mawela_security/auth/login_page.dart';
import 'package:mawela_security/pages/navbar/home_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthPage extends StatelessWidget {
  const AuthPage({super.key});

  Future<void> _updateFcmToken(User user) async {
    final fcmToken = await FirebaseMessaging.instance.getToken();
    if (fcmToken != null) {
      await FirebaseFirestore.instance.collection('Users').doc(user.email).update({
        'fcmToken': fcmToken,
      });
    }

    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      await FirebaseFirestore.instance.collection('Users').doc(user.email).update({
        'fcmToken': newToken,
      });
    });

    final userinstance = FirebaseAuth.instance.currentUser;

    if (userinstance != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(user.email)
          .get();

      if (userDoc.exists && userDoc.data()?['admin'] == true) {
        await FirebaseMessaging.instance.subscribeToTopic('PanicEvents');
        SharedPreferences prefs = await SharedPreferences.getInstance();
        prefs.setBool('subscribed_PanicEvents', true);
      }
    }

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            Future.microtask(() => _updateFcmToken(snapshot.data!));
            return const HomePage();
          } else {
            return const LoginScreen();
          }
        },
      ),
    );
  }
}