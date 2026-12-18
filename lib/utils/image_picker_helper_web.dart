// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'image_picker_helper.dart';

Future<PickedImageFile?> pickImageFromDeviceImpl({
  BuildContext? context,
}) async {
  final completer = Completer<PickedImageFile?>();
  final uploadInput = html.FileUploadInputElement()..accept = 'image/*';
  bool changeFired = false;

  late StreamSubscription<html.Event> focusSub;
  focusSub = html.window.onFocus.listen((_) {
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!changeFired && !completer.isCompleted) {
        focusSub.cancel();
        completer.complete(null);
      }
    });
  });

  uploadInput.onChange.listen((e) {
    changeFired = true;
    focusSub.cancel();
    final files = uploadInput.files;
    if (files != null && files.isNotEmpty) {
      final file = files[0];
      final reader = html.FileReader();
      reader.onLoadEnd.listen((e) {
        if (reader.result != null) {
          final bytes = reader.result as Uint8List;
          if (!completer.isCompleted) {
            completer.complete(
              PickedImageFile(bytes: bytes, fileName: file.name),
            );
          }
        } else {
          if (!completer.isCompleted) completer.complete(null);
        }
      });
      reader.readAsArrayBuffer(file);
    } else {
      if (!completer.isCompleted) completer.complete(null);
    }
  });

  uploadInput.click();
  return completer.future;
}
