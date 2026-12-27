import 'dart:io';

import 'package:flutter/services.dart' show Clipboard;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/services/providers.dart';
import '../../core/services/recipe_import_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_prefs_provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cookbook_recipe.dart';
import '../help/help_button.dart';
import '../help/help_section.dart';

enum ImportMode { url, photo, text }

/// Imports a recipe from a link, photos or pasted text, then opens the result
/// in the recipe editor for review (CR-06-C).
class RecipeImportScreen extends ConsumerStatefulWidget {
  final ImportMode mode;
  const RecipeImportScreen({super.key, required this.mode});

  @override
  ConsumerState<RecipeImportScreen> createState() => _RecipeImportScreenState();
}

class _RecipeImportScreenState extends ConsumerState<RecipeImportScreen> {
  static const _maxImages = 4;

  late ImportMode _mode = widget.mode;
  final _urlCtrl = TextEditingController();
  final _textCtrl = TextEditingController();
  final List<File> _images = [];
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_mode == ImportMode.url) _prefillFromClipboard();
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _prefillFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    final uri = Uri.tryParse(text);
    if (mounted &&
        _urlCtrl.text.isEmpty &&
        uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty) {
      setState(() => _urlCtrl.text = text);
    }
  }

  Future<void> _addImages(ImageSource source) async {
    final picker = ImagePicker();
    final picked = source == ImageSource.camera
        ? [?await picker.pickImage(source: source)]
        : await picker.pickMultiImage(limit: _maxImages);
    if (!mounted) return;
    setState(() {
      for (final x in picked) {
        if (_images.length < _maxImages) _images.add(File(x.path));
      }
    });
  }

  bool get _canImport => switch (_mode) {
        ImportMode.url => _urlCtrl.text.trim().isNotEmpty,
        ImportMode.photo => _images.isNotEmpty,
        ImportMode.text => _textCtrl.text.trim().length >= 20,
      };

  Future<void> _import() async {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final service = ref.read(recipeImportServiceProvider);
    final measures = ref.read(unitPrefsProvider).kitchenMeasures;

    if (_mode == ImportMode.url) {
      final existing = await ref
          .read(cookbookRepositoryProvider)
          .findBySourceUrl(_urlCtrl.text.trim());
      if (existing != null && mounted) {
        final openExisting = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l.importDuplicateTitle),
            content: Text(l.importDuplicateBody),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(l.importAgain)),
              FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: Text(l.importOpenExisting)),
            ],
          ),
        );
        if (!mounted || openExisting == null) return;
        if (openExisting) {
          context.pushReplacement('/cookbook/$existing');
          return;
        }
      }
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final CookbookRecipe draft = switch (_mode) {
        ImportMode.url => await service.fromUrl(_urlCtrl.text.trim(),
            languageCode: lang, kitchenMeasures: measures),
        ImportMode.photo => await service.fromImages(_images,
            languageCode: lang, kitchenMeasures: measures),
        ImportMode.text => await service.fromText(_textCtrl.text.trim(),
            languageCode: lang, kitchenMeasures: measures),
      };
      if (!mounted) return;
      context.pushReplacement('/cookbook/new', extra: draft);
    } on RecipeImportException catch (e) {
      if (!mounted) return;
      setState(() => _error = switch (e.failure) {
            RecipeImportFailure.network => l.importErrorNetwork,
            RecipeImportFailure.noRecipe => _mode == ImportMode.photo
                ? l.importErrorNoRecipePhoto
                : l.importErrorNoRecipe,
            RecipeImportFailure.noApiKey => l.importErrorNoKey,
            RecipeImportFailure.ai => l.importErrorAi,
          });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (_mode) {
          ImportMode.url => l.cookbookImportLink,
          ImportMode.photo => l.cookbookImportPhoto,
          ImportMode.text => l.cookbookImportText,
        }),
        leading: BackButton(onPressed: () => context.pop()),
        actions: const [HelpButton(HelpSection.cookbook)],
      ),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ...switch (_mode) {
              ImportMode.url => _urlInput(l),
              ImportMode.photo => _photoInput(l),
              ImportMode.text => _textInput(l),
            },
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_error!, style: const TextStyle(color: AppColors.error)),
              ),
              if (_mode == ImportMode.url)
                TextButton.icon(
                  onPressed: () => setState(() {
                    _mode = ImportMode.text;
                    _error = null;
                  }),
                  icon: const Icon(Icons.content_paste),
                  label: Text(l.importPasteInstead),
                ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _busy || !_canImport ? null : _import,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.download),
              label: Text(_busy ? l.importReading : l.importButton),
            ),
            if (_busy) ...[
              const SizedBox(height: 12),
              Text(l.importReadingHint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.subtle)),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _urlInput(AppLocalizations l) => [
        Text(l.importLinkHint, style: const TextStyle(color: AppColors.subtle)),
        const SizedBox(height: 12),
        TextField(
          controller: _urlCtrl,
          keyboardType: TextInputType.url,
          autocorrect: false,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: l.importLinkLabel,
            prefixIcon: const Icon(Icons.link),
            hintText: 'https://',
          ),
        ),
      ];

  List<Widget> _photoInput(AppLocalizations l) => [
        Text(l.importPhotoHint(_maxImages),
            style: const TextStyle(color: AppColors.subtle)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < _images.length; i++)
            Stack(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(_images[i],
                    width: 96, height: 96, fit: BoxFit.cover, cacheWidth: 200),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: IconButton.filled(
                  visualDensity: VisualDensity.compact,
                  iconSize: 16,
                  onPressed: () => setState(() => _images.removeAt(i)),
                  icon: const Icon(Icons.close),
                ),
              ),
            ]),
        ]),
        if (_images.length < _maxImages) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _addImages(ImageSource.camera),
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text(l.captureTakePhoto),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _addImages(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(l.editorChooseGallery),
          ),
        ],
      ];

  List<Widget> _textInput(AppLocalizations l) => [
        Text(l.importTextHint, style: const TextStyle(color: AppColors.subtle)),
        const SizedBox(height: 12),
        TextField(
          controller: _textCtrl,
          minLines: 10,
          maxLines: 20,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: l.importTextPlaceholder,
            border: const OutlineInputBorder(),
          ),
        ),
      ];
}
