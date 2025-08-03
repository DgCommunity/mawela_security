import 'package:flutter/material.dart';

import '../pages/navbar/about_page.dart';
import '../pages/navbar/contact_page.dart';
import '../pages/navbar/home_page.dart';
import '../pages/navbar/settings_page.dart';

class CreateRoute {
  Route createRoute(String routeName, double rl) {
    final routes = {
      '/ccreporting': const HomePage(),
      '/settings': const SettingsPage(),
      '/about': const AboutPage(),
      '/contact': const ContactPage(),
    };

    final page = routes[routeName];

    if (page == null) {
      throw Exception('Route $routeName not found');
    }

    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        var begin = Offset(rl, 0.0);
        const end = Offset.zero;
        const curve = Curves.ease;

        var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));

        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
    );
  }
}