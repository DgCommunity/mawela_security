import 'package:flutter/material.dart';
import '../../components/video_widget.dart';

class FullScreenVideoView extends StatelessWidget {
  final String videoUrl;
  const FullScreenVideoView({super.key, required this.videoUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => Navigator.pop(context),
        onVerticalDragUpdate: (details) {
          if (details.primaryDelta != null && details.primaryDelta! > 20) {
            Navigator.pop(context);
          }
        },
        child: Stack(
          children: [
            Center(
              child: Hero(
                tag: videoUrl,
                child: VideoPlayerWidget(videoUrl: videoUrl),
              ),
            ),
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
