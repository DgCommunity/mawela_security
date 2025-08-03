import 'package:flutter/material.dart';

class FullScreenImageView extends StatelessWidget {
  final String imageUrl;
  const FullScreenImageView({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      // Detect taps and vertical swipes anywhere
      body: GestureDetector(
        behavior: HitTestBehavior.opaque, // make sure blank space is tappable too
        onTap: () => Navigator.pop(context),
        onVerticalDragUpdate: (details) {
          // Swiping down: positive primaryDelta means downward swipe
          if (details.primaryDelta != null && details.primaryDelta! > 20) {
            Navigator.pop(context);
          }
        },
        child: Stack(
          children: [
            Center(
              child: Hero(
                tag: imageUrl,
                child: Image.network(imageUrl),
              ),
            ),
            // Close button on top right
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

