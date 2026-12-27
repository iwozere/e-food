import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/food_synonyms.dart';
import '../../core/services/pantry_ai_prompt.dart';
import '../../core/services/pantry_matching.dart';
import '../../core/services/providers.dart';
import '../../core/services/recipe_import_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../core/units/units.dart';
import '../../core/util/decimal_input_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../../models/pantry_item.dart';
import 'fridge_view.dart';
import '../help/help_button.dart';
import '../help/help_section.dart';

/// A detected product on the review list.
class _Row {
  bool checked;
  final TextEditingController name;
  final TextEditingController grams;
  PantryLocation location;
  final bool alreadyHave;

  /// The units [grams] was written in, so it is read back the same way.
  final UnitFormatter units;

  _Row(ScannedPantryItem s, {required this.alreadyHave, required this.units})
      : checked = s.isConfident && !alreadyHave,
        name = TextEditingController(text: s.name),
        grams = TextEditingController(
            text: s.grams == null ? '' : units.weightValue(s.grams!)),
        location = s.location;

  void dispose() {
    name.dispose();
    grams.dispose();
  }
}

/// "Scan photo" (CR-07-B.1): photos → products the model saw → the user
/// checks the list → added to the fridge. Nothing is saved before the review.
class FridgeScanPhotoScreen extends ConsumerStatefulWidget {
  const FridgeScanPhotoScreen({super.key});

  @override
  ConsumerState<FridgeScanPhotoScreen> createState() =>
      _FridgeScanPhotoScreenState();
}

class _FridgeScanPhotoScreenState extends ConsumerState<FridgeScanPhotoScreen> {
  static const _maxImages = 4;
  final _images = <File>[];
  List<_Row>? _rows;
  bool _working = false;
  String? _error;

  @override
  void dispose() {
    for (final r in _rows ?? const <_Row>[]) {
      r.dispose();
    }
    super.dispose();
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

  Future<void> _scan() async {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      final found = await ref
          .read(pantryAiServiceProvider)
          .scan(_images, languageCode: lang);
      final existing = await ref.read(pantryRepositoryProvider).getAll();
      if (!mounted) return;
      setState(() {
        _rows = [
          for (final s in found)
            _Row(s,
                units: context.units,
                alreadyHave: findPantryMatch(s.name, existing) != null ||
                    findPantryMatch(s.nameEn, existing) != null),
        ];
        if (found.isEmpty) _error = l.fridgeScanNothing;
      });
    } on RecipeImportException catch (e) {
      if (!mounted) return;
      setState(() => _error = switch (e.failure) {
            RecipeImportFailure.network => l.importErrorNetwork,
            RecipeImportFailure.noApiKey => l.importErrorNoKey,
            _ => l.importErrorAi,
          });
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _addSelected() async {
    final rows = _rows!.where((r) => r.checked && r.name.text.trim().isNotEmpty);
    final repo = ref.read(pantryRepositoryProvider);
    final now = DateTime.now();
    var n = 0;
    for (final r in rows) {
      final name = r.name.text.trim();
      final g = r.units.parser.weight(r.grams.text);
      await repo.addOrMerge(PantryItem(
        name: name,
        matchKey: normaliseFoodName(name),
        quantityG: g != null && g > 0 ? g : null,
        location: r.location,
        source: PantrySource.photo,
        addedAt: now,
        updatedAt: now,
      ));
      n++;
    }
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l.fridgeAdded(n))));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rows = _rows;
    final hasKey = ref.watch(pantryAiServiceProvider).hasApiKey;
    return Scaffold(
      appBar: AppBar(
        title: Text(rows == null || rows.isEmpty
            ? l.fridgeScanPhotoTitle
            : l.fridgeScanReviewTitle),
        leading: BackButton(onPressed: () => context.pop()),
        actions: const [HelpButton(HelpSection.fridge)],
      ),
      body: !hasKey
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(l.fridgeNeedsApiKey, textAlign: TextAlign.center),
              ),
            )
          : rows != null && rows.isNotEmpty
              ? _review(l, rows)
              : _picker(l),
    );
  }

  Widget _picker(AppLocalizations l) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l.fridgeScanPhotoHint,
            style: const TextStyle(color: AppColors.subtle)),
        const SizedBox(height: 16),
        if (_images.isNotEmpty)
          SizedBox(
            height: 110,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (var i = 0; i < _images.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Stack(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(_images[i],
                            width: 110,
                            height: 110,
                            fit: BoxFit.cover,
                            cacheWidth: 220),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: _working
                              ? null
                              : () => setState(() => _images.removeAt(i)),
                        ),
                      ),
                    ]),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _working || _images.length >= _maxImages
              ? null
              : () => _addImages(ImageSource.camera),
          icon: const Icon(Icons.camera_alt_outlined),
          label: Text(l.captureTakePhoto),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _working || _images.length >= _maxImages
              ? null
              : () => _addImages(ImageSource.gallery),
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(l.editorChooseGallery),
        ),
        const SizedBox(height: 20),
        if (_error != null) ...[
          Text(_error!, style: TextStyle(color: Colors.red.shade700)),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
          onPressed: _images.isEmpty || _working ? null : _scan,
          icon: _working
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2))
              : const Icon(Icons.auto_awesome),
          label: Text(_working ? l.fridgeScanPhotoWorking : l.fridgeScanPhotoButton),
        ),
      ],
    );
  }

  Widget _review(AppLocalizations l, List<_Row> rows) {
    final count = rows.where((r) => r.checked).length;
    return Column(children: [
      Expanded(
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: rows.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final r = rows[i];
            return Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
              child: Row(children: [
                Checkbox(
                  value: r.checked,
                  onChanged: (v) => setState(() => r.checked = v ?? false),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: r.name,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: l.fridgeItemName,
                          helperText:
                              r.alreadyHave ? l.fridgeAlreadyInFridge : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(children: [
                        SizedBox(
                          width: 96,
                          child: TextField(
                            controller: r.grams,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            inputFormatters: const [DecimalInputFormatter()],
                            decoration: InputDecoration(
                                isDense: true, suffixText: r.units.weightUnit),
                          ),
                        ),
                        const SizedBox(width: 12),
                        DropdownButton<PantryLocation>(
                          value: r.location,
                          underline: const SizedBox.shrink(),
                          items: [
                            for (final p in PantryLocation.values)
                              DropdownMenuItem(
                                value: p,
                                child: Text(pantryLocationLabel(l, p)),
                              ),
                          ],
                          onChanged: (p) =>
                              setState(() => r.location = p ?? r.location),
                        ),
                      ]),
                    ],
                  ),
                ),
              ]),
            );
          },
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: count == 0 ? null : _addSelected,
              icon: const Icon(Icons.add),
              label: Text(l.fridgeAddCount(count)),
            ),
          ),
        ),
      ),
    ]);
  }
}
