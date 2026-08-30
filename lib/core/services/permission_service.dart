import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../utils/logger.dart';

/// Centralized permission management with user-friendly explanations.
///
/// Design principle: Always explain WHY a permission is needed
/// before requesting it. This builds trust, especially with
/// accessibility app users who may be privacy-conscious.
class PermissionService {
  const PermissionService._();

  /// Permission explanations shown to the user before requesting.
  static final Map<Permission, PermissionInfo> _permissionInfo = {
    Permission.microphone: const PermissionInfo(
      title: 'Microphone Access',
      explanation:
          'Beyond Words needs microphone access to provide live speech '
          'recognition and captions. This helps deaf and hard of hearing '
          'users understand spoken conversations in real-time.',
      icon: Icons.mic_rounded,
    ),
    Permission.camera: const PermissionInfo(
      title: 'Camera Access',
      explanation:
          'Camera access allows you to capture text from documents, signs, '
          'and other printed materials for the Reading Assistant to process.',
      icon: Icons.camera_alt_rounded,
    ),
    Permission.notification: const PermissionInfo(
      title: 'Notification Access',
      explanation:
          'Notifications alert you when important sounds are detected '
          '(like fire alarms or doorbells) even when the app is in '
          'the background.',
      icon: Icons.notifications_rounded,
    ),
    Permission.storage: const PermissionInfo(
      title: 'Storage Access',
      explanation:
          'Storage access allows you to save captions, import images '
          'for text extraction, and export your data.',
      icon: Icons.folder_rounded,
    ),
  };

  /// Requests a permission with a pre-explanation dialog.
  ///
  /// Shows a dialog explaining why the permission is needed,
  /// then requests it from the system.
  ///
  /// Returns true if the permission was granted.
  static Future<bool> requestWithExplanation(
    BuildContext context,
    Permission permission,
  ) async {
    // Check if already granted.
    if (await permission.isGranted) {
      log.d('Permission ${permission.toString()} already granted');
      return true;
    }

    // Show explanation dialog.
    final info = _permissionInfo[permission];
    if (info != null && context.mounted) {
      final shouldRequest = await _showExplanationDialog(context, info);
      if (!shouldRequest) {
        log.i(
          'User declined permission explanation for ${permission.toString()}',
        );
        return false;
      }
    }

    // Request the permission.
    final status = await permission.request();
    log.i('Permission ${permission.toString()} status: $status');

    if (status.isPermanentlyDenied && context.mounted) {
      await _showSettingsDialog(context, info);
    }

    return status.isGranted;
  }

  /// Shows the pre-request explanation dialog.
  static Future<bool> _showExplanationDialog(
    BuildContext context,
    PermissionInfo info,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(info.icon, size: 48),
        title: Text(info.title),
        content: Text(
          info.explanation,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Not Now'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Shows a dialog directing the user to app settings
  /// when a permission is permanently denied.
  static Future<void> _showSettingsDialog(
    BuildContext context,
    PermissionInfo? info,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permission Required'),
        content: Text(
          'This permission was denied. Please enable '
          '"${info?.title ?? 'the permission'}" in your device settings '
          'to use this feature.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              openAppSettings();
              Navigator.of(context).pop();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  /// Checks if a permission is currently granted.
  static Future<bool> isGranted(Permission permission) async {
    return permission.isGranted;
  }

  /// Checks multiple permissions and returns a map of results.
  static Future<Map<Permission, bool>> checkPermissions(
    List<Permission> permissions,
  ) async {
    final results = <Permission, bool>{};
    for (final permission in permissions) {
      results[permission] = await permission.isGranted;
    }
    return results;
  }
}

/// Holds metadata about a permission for the explanation dialog.
class PermissionInfo {
  const PermissionInfo({
    required this.title,
    required this.explanation,
    required this.icon,
  });

  /// Short title (e.g., "Microphone Access").
  final String title;

  /// User-friendly explanation of why this permission is needed.
  final String explanation;

  /// Icon to display in the dialog.
  final IconData icon;
}
