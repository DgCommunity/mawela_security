import 'package:flutter/material.dart';

class CustomLoadingScreen extends StatelessWidget {
  final String loadingText;

  const CustomLoadingScreen({this.loadingText = 'Loading...'});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,  // background color of the screen
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Replace with your own custom loading icon
            Image.asset(
              'assets/your_custom_icon.png',  // Ensure you add this asset to pubspec.yaml
              width: 100,  // Adjust size as needed
            ),
            const SizedBox(height: 20),  // Space between icon and text
            Text(
              loadingText,
              style: const TextStyle(
                fontSize: 20,  // Font size for the loading text
                fontWeight: FontWeight.bold,
                color: Colors.black,  // Text color
              ),
            ),
          ],
        ),
      ),
    );
  }
}
