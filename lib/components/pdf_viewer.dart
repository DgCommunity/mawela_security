import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';

class PdfViewerPage extends StatefulWidget {
  final String assetPath;

  const PdfViewerPage({Key? key, required this.assetPath}) : super(key: key);

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  String? localPath;

  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  Future<void> _loadPdf() async {
    final byteData = await rootBundle.load(widget.assetPath);
    final file = await _writeToFile(byteData);
    setState(() {
      localPath = file.path;
    });
  }

  Future<File> _writeToFile(ByteData data) async {
    final buffer = data.buffer.asUint8List();
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/terms_conditions.pdf');
    await file.writeAsBytes(buffer);
    return file;
  }

  Future<void> _downloadPdf() async {
    if (Platform.isAndroid) {
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permission denied. Unable to download the file.')),
        );
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: localPath == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // Custom Page Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: 8),
                Text(
                  'Terms & Conditions',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ],
            ),
          ),

          //PDF VIEWER
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                clipBehavior: Clip.antiAlias,
                child: PDFView(
                  filePath: localPath,
                  enableSwipe: true,         // Enables swipe navigation
                  swipeHorizontal: false,    // Vertical scroll/swipe
                  pageFling: true,           // Adds "snap" feel when changing pages
                  pageSnap: true,            // Snaps to a full page
                  autoSpacing: false,        // No spacing between pages
                  fitEachPage: true,         // Fit each page to the view
                  fitPolicy: FitPolicy.BOTH, // Fit both width and height
                  defaultPage: 0,
                  onRender: (_pages) {
                    setState(() {}); // Remove loading spinner when rendered
                  },
                  onError: (error) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error loading PDF: $error')),
                    );
                  },
                  onPageError: (page, error) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error on page $page: $error')),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
