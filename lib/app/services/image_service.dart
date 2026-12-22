import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

class ImageService {
  final _picker = ImagePicker();

  /// Returns null when the user cancels.
  Future<File?> pick(ImageSource source, {bool crop = false}) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 2000,
      maxHeight: 2000,
    );
    if (picked == null) return null;
    return crop ? _crop(picked.path) : File(picked.path);
  }

  /// Android may kill the app while the camera is open; this recovers the
  /// photo on the next launch.
  Future<File?> recoverLost() async {
    if (!Platform.isAndroid) return null;
    final file = (await _picker.retrieveLostData()).file;
    return file == null ? null : File(file.path);
  }

  Future<File?> _crop(String path) async {
    final cropped = await ImageCropper().cropImage(
      sourcePath: path,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop your list',
          toolbarColor: Get.theme.primaryColor,
          toolbarWidgetColor: Colors.white,
          lockAspectRatio: false,
        ),
        IOSUiSettings(title: 'Crop your list'),
      ],
    );
    return cropped == null ? null : File(cropped.path);
  }
}
