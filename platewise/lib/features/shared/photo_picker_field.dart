import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// Picks a photo and stores a resized, metadata-free copy with the other meal
/// photos. Returns its path, or null when cancelled or saving failed (a
/// snackbar then explains).
Future<String?> pickAndSavePhoto(
    BuildContext context, WidgetRef ref, ImageSource source) async {
  final xfile = await ImagePicker().pickImage(source: source);
  if (xfile == null) return null;
  try {
    // Re-encodes rather than copies, which also strips location metadata.
    return await ref.read(imageServiceProvider).saveForHistory(
          File(xfile.path),
          filename: '${const Uuid().v4()}.jpg',
        );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context).captureUnexpectedError)));
    }
    return null;
  }
}

/// Tappable photo area with a camera / gallery menu.
class PhotoPickerField extends StatelessWidget {
  final String? path;
  final Future<void> Function(ImageSource) onPick;
  const PhotoPickerField({super.key, required this.path, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showPickerMenu(context),
      child: Container(
        height: 140,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.2), width: 1.5),
        ),
        child: path != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Image.file(
                  File(path!),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  cacheWidth: 800,
                  errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
                ))
            : const _PhotoPlaceholder(),
      ),
    );
  }

  void _showPickerMenu(BuildContext context) {
    final l = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: Text(l.captureTakePhoto),
              onTap: () {
                Navigator.pop(context);
                onPick(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(l.editorChooseGallery),
              onTap: () {
                Navigator.pop(context);
                onPick(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.add_photo_alternate_outlined,
            size: 36, color: AppColors.primary),
        const SizedBox(height: 8),
        Text(AppLocalizations.of(context).editorAddPhoto,
            style: const TextStyle(color: AppColors.subtle, fontSize: 13)),
      ],
    );
  }
}
