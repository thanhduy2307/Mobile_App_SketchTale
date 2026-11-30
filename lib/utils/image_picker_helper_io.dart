import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'image_picker_helper.dart';

const MethodChannel _kImagePickerChannel = MethodChannel(
  'sketchtale/image_picker',
);

/// Mở trực tiếp Thư viện ảnh / Trình chọn tệp của thiết bị (Android & Windows)
Future<PickedImageFile?> pickImageFromDeviceImpl({
  BuildContext? context,
}) async {
  // 1. Trên Windows Desktop: Mở trực tiếp hộp thoại chọn ảnh của Windows
  if (Platform.isWindows) {
    return _pickImageOnWindows();
  }

  // 2. Trên Android: Mở trực tiếp Thư viện ảnh / Trình chọn tệp của hệ điều hành Android
  if (Platform.isAndroid) {
    try {
      final result = await _kImagePickerChannel.invokeMethod<dynamic>(
        'pickImage',
      );
      if (result is Map) {
        final rawBytes = result['bytes'];
        final fileName = (result['fileName'] ?? 'tranh_cua_be.png').toString();
        if (rawBytes is Uint8List && rawBytes.isNotEmpty) {
          return PickedImageFile(bytes: rawBytes, fileName: fileName);
        } else if (rawBytes is List<int> && rawBytes.isNotEmpty) {
          return PickedImageFile(
            bytes: Uint8List.fromList(rawBytes),
            fileName: fileName,
          );
        }
      }
      return null;
    } on MissingPluginException {
      // Trường hợp người dùng mới nhấn Hot Reload (r) mà chưa chạy lại flutter run để nạp MainActivity.kt:
      // Mở trực tiếp lưới Thư viện ảnh của máy ảo (quét từ Pictures / DCIM / Download)
      if (context != null && context.mounted) {
        return _SimpleDeviceGallerySheet.show(context);
      }
    } catch (_) {}
  }

  return null;
}

Future<PickedImageFile?> _pickImageOnWindows() async {
  try {
    const psScript = '''
Add-Type -AssemblyName System.Windows.Forms
\$dlg = New-Object System.Windows.Forms.OpenFileDialog
\$dlg.Title = "Chon anh tu thu vien"
\$dlg.Filter = "Image Files (*.png;*.jpg;*.jpeg;*.webp;*.bmp)|*.png;*.jpg;*.jpeg;*.webp;*.bmp|All Files (*.*)|*.*"
if (\$dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
  Write-Output \$dlg.FileName
}
''';
    final res = await Process.run('powershell', [
      '-NoProfile',
      '-STA',
      '-Command',
      psScript,
    ]);
    final path = res.stdout.toString().trim();
    if (path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        if (bytes.isNotEmpty) {
          final name = path.split(RegExp(r'[\\/]')).last;
          return PickedImageFile(bytes: bytes, fileName: name);
        }
      }
    }
  } catch (_) {}
  return null;
}

/// Bảng Thư viện ảnh đơn giản (chỉ hiển thị ảnh trong máy để chọn, không có URL hay chọn nhanh phức tạp)
/// Dùng làm dự phòng tức thời khi máy ảo chưa khởi động lại để nạp MethodChannel native.
class _SimpleDeviceGallerySheet extends StatefulWidget {
  const _SimpleDeviceGallerySheet();

  static Future<PickedImageFile?> show(BuildContext context) {
    return showDialog<PickedImageFile>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const _SimpleDeviceGallerySheet(),
    );
  }

  @override
  State<_SimpleDeviceGallerySheet> createState() =>
      _SimpleDeviceGallerySheetState();
}

class _SimpleDeviceGallerySheetState extends State<_SimpleDeviceGallerySheet> {
  List<File> _galleryFiles = [];
  bool _isScanning = true;

  @override
  void initState() {
    super.initState();
    _loadGalleryImages();
  }

  Future<void> _loadGalleryImages() async {
    final found = <File>[];
    final seenPaths = <String>{};
    final dirs = <String>[
      '/storage/emulated/0/Pictures',
      '/storage/emulated/0/DCIM/Camera',
      '/storage/emulated/0/DCIM',
      '/storage/emulated/0/Download',
      '/sdcard/Pictures',
      '/sdcard/DCIM/Camera',
      '/sdcard/Download',
    ];

    for (final path in dirs) {
      try {
        final dir = Directory(path);
        if (await dir.exists()) {
          await for (final entity in dir.list(followLinks: false)) {
            if (entity is File) {
              final lower = entity.path.toLowerCase();
              if (lower.endsWith('.png') ||
                  lower.endsWith('.jpg') ||
                  lower.endsWith('.jpeg') ||
                  lower.endsWith('.webp')) {
                if (seenPaths.add(entity.path)) {
                  found.add(entity);
                }
              }
            }
          }
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _galleryFiles = found;
        _isScanning = false;
      });
    }
  }

  Future<void> _selectFile(File file) async {
    try {
      final bytes = await file.readAsBytes();
      if (bytes.isNotEmpty && mounted) {
        final name = file.path.split(RegExp(r'[\\/]')).last;
        Navigator.of(context).pop(
          PickedImageFile(bytes: bytes, fileName: name),
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 540),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFDF8),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFFCD34D), width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x28001050),
                offset: Offset(0, 10),
                blurRadius: 26,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE0F2FE),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.photo_library_rounded,
                          color: Color(0xFF0284C7),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Thư Viện Ảnh',
                        style: AppTypography.headlineSm(
                          color: AppColors.onSurface,
                        ).copyWith(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: _isScanning
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    : _galleryFiles.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 28,
                              horizontal: 12,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.photo_album_outlined,
                                  size: 48,
                                  color: Color(0xFF0284C7),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Chưa có ảnh trong Thư viện máy ảo',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.onSurface,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Bạn hãy khởi động lại lệnh flutter run một lần để mở trình chọn tệp gốc của Android, hoặc kéo thả file ảnh từ máy tính vào cửa sổ máy ảo nhé.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.onSurfaceVariant,
                                    height: 1.45,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : GridView.builder(
                            shrinkWrap: true,
                            physics: const BouncingScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                ),
                            itemCount: _galleryFiles.length,
                            itemBuilder: (context, index) {
                              final file = _galleryFiles[index];
                              return GestureDetector(
                                onTap: () => _selectFile(file),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(
                                        color: const Color(0xFFBAE6FD),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Image.file(
                                      file,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
