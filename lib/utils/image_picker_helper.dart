import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';

import 'image_picker_helper_stub.dart'
    if (dart.library.html) 'image_picker_helper_web.dart'
    if (dart.library.io) 'image_picker_helper_io.dart';

class PickedImageFile {
  final Uint8List bytes;
  final String fileName;

  const PickedImageFile({
    required this.bytes,
    required this.fileName,
  });
}

/// Mở hộp thoại chọn file ảnh từ máy tính / thiết bị (Android, Windows, Web)
Future<PickedImageFile?> pickImageFromDevice({BuildContext? context}) =>
    pickImageFromDeviceImpl(context: context);
