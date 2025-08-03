import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class StorageService with ChangeNotifier {
  final firebaseStorage = FirebaseStorage.instance;

  List<String> _imageUrls = [];
  List<String> _videoUrls = [];

  bool _isLoading = false;
  bool _isUploading = false;

  List<String> get imageUrls => _imageUrls;
  List<String> get videoUrls => _videoUrls;
  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;

  Future<void> fetchImages(String uid) async {
    _isLoading = true;

    final ListResult result = await firebaseStorage.ref('uploaded_images/$uid/').list();
    final urls = await Future.wait(result.items.map((ref) => ref.getDownloadURL()));
    _imageUrls = urls;
    _isLoading = false;

    notifyListeners();
  }

  Future<void> fetchVideos(String uid) async {
    _isLoading = true;

    final ListResult result = await firebaseStorage.ref('uploaded_videos/$uid/').list();
    final urls = await Future.wait(result.items.map((ref) => ref.getDownloadURL()));
    _videoUrls = urls;
    _isLoading = false;

    notifyListeners();
  }

  Future<void> deleteImages(String imageUrl) async {
    try {
      _imageUrls.remove(imageUrl);

      final String path = extractPathFromUrl(imageUrl);
      await firebaseStorage.ref(path).delete();
    }
    catch (e) {
      print('Error deleting $e');
    }
    notifyListeners();
  }

  String extractPathFromUrl(String url) {
    Uri uri = Uri.parse(url);

    String encodedPath = uri.pathSegments.last;

    return Uri.decodeComponent(encodedPath);
  }

  Future<void> uploadImage(String uid) async{
    _isUploading = true;

    notifyListeners();

    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if(image == null) return;

    File file = File(image.path);
    try {
      String filePath = 'uploaded_images/$uid/${DateTime.now()}';

      await firebaseStorage.ref(filePath).putFile(file);

      String downloadUrl = await firebaseStorage.ref(filePath).getDownloadURL();
      _imageUrls.add(downloadUrl);

      notifyListeners();
    }
    catch (e) {
      print('Error uploading $e');
    }
    finally {
      _isUploading = false;
      notifyListeners();
    }
  }

  Future<void> uploadVideo(String uid) async{
    _isUploading = true;

    notifyListeners();

    final ImagePicker picker = ImagePicker();
    final XFile? video = await picker.pickVideo(source: ImageSource.gallery);

    if(video == null) return;

    File file = File(video.path);
    try {
      String filePath = 'uploaded_videos/$uid/${DateTime.now()}';

      await firebaseStorage.ref(filePath).putFile(file);

      String downloadUrl = await firebaseStorage.ref(filePath).getDownloadURL();
      _videoUrls.add(downloadUrl);

      notifyListeners();
    }
    catch (e) {
      print('Error uploading $e');
    }
    finally {
      _isUploading = false;
      notifyListeners();
    }
  }
}
