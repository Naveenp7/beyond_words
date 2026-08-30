import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';

part 'image_picker_service.g.dart';

/// Service class for choosing images from the camera or system gallery.
class ImagePickerService {
  ImagePickerService();

  final ImagePicker _picker = ImagePicker();

  /// Captures a new image from the device camera.
  Future<Result<File>> pickImageFromCamera() async {
    try {
      log.i('Launching camera to capture image...');
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );

      if (photo == null) {
        log.d('User cancelled camera capture.');
        return const Result.failure('Camera capture cancelled by user.');
      }

      return Result.success(File(photo.path));
    } catch (e, stack) {
      log.e('Failed to capture image from camera', error: e, stackTrace: stack);
      return Result.failure('Camera access failed: $e', exception: e, stackTrace: stack);
    }
  }

  /// Selects an existing image from the system library.
  Future<Result<File>> pickImageFromGallery() async {
    try {
      log.i('Launching gallery picker...');
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (image == null) {
        log.d('User cancelled gallery selection.');
        return const Result.failure('Gallery selection cancelled by user.');
      }

      return Result.success(File(image.path));
    } catch (e, stack) {
      log.e('Failed to select image from gallery', error: e, stackTrace: stack);
      return Result.failure('Gallery access failed: $e', exception: e, stackTrace: stack);
    }
  }
}

@riverpod
ImagePickerService imagePickerService(ImagePickerServiceRef ref) {
  return ImagePickerService();
}
