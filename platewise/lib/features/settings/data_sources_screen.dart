import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'app_version_line.dart';

/// The bundled BLS file's stored citation and DOI (from `meta`).
final blsMetaProvider = FutureProvider<Map<String, String>>(
    (ref) => ref.watch(blsServiceProvider).meta());

/// Settings > Data sources (CR-11-D): every food database the app uses, with
/// the credit and licence each one asks for. Source names, citations and
/// licence names stay in their original wording in both languages.
class DataSourcesScreen extends ConsumerWidget {
  const DataSourcesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final bls = ref.watch(blsMetaProvider).value ?? const {};
    final blsDoi = bls['doi'];
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsDataSources)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l.sourcesIntro),
          const SizedBox(height: 16),
          _SourceCard(
            title: 'Bundeslebensmittelschlüssel (BLS)'
                '${bls['source_version'] == null ? '' : ' ${bls['source_version']}'}',
            use: l.sourcesBlsUse,
            credit: [
              bls['citation'] ??
                  'Max Rubner-Institut: Bundeslebensmittelschlüssel (BLS).',
              if (blsDoi != null) 'DOI: $blsDoi',
            ].join(' '),
            adapted: true,
            links: [
              _Link(l.sourcesWebsite, 'https://www.blsdb.de'),
              if (blsDoi != null) _Link('DOI', 'https://doi.org/$blsDoi'),
              const _Link('CC BY 4.0',
                  'https://creativecommons.org/licenses/by/4.0/'),
            ],
          ),
          _SourceCard(
            title: 'USDA FoodData Central (SR Legacy)',
            use: l.sourcesUsdaUse,
            credit: 'U.S. Department of Agriculture, Agricultural Research '
                'Service. FoodData Central.',
            adapted: true,
            links: [
              _Link(l.sourcesWebsite, 'https://fdc.nal.usda.gov'),
              const _Link('CC0 1.0',
                  'https://creativecommons.org/publicdomain/zero/1.0/'),
            ],
          ),
          _SourceCard(
            title: 'Schweizer Nährwertdatenbank',
            use: l.sourcesSfcdUse,
            credit: 'Swiss Food Composition Database, Federal Food Safety and '
                'Veterinary Office (FSVO), naehrwertdaten.ch',
            adapted: true,
            links: [
              _Link(l.sourcesWebsite, 'https://naehrwertdaten.ch'),
              const _Link('opendata.swiss BY',
                  'https://opendata.swiss/en/terms-of-use'),
            ],
          ),
          _SourceCard(
            title: 'Open Food Facts',
            use: l.sourcesOffUse,
            credit: 'Product data from Open Food Facts (openfoodfacts.org), '
                'available under the Open Database License.',
            adapted: false,
            links: [
              _Link(l.sourcesWebsite, 'https://world.openfoodfacts.org'),
              const _Link('ODbL 1.0',
                  'https://opendatacommons.org/licenses/odbl/1-0/'),
            ],
          ),
          const SizedBox(height: 16),
          const AppVersionLine(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _Link {
  final String label;
  final String url;
  const _Link(this.label, this.url);
}

class _SourceCard extends StatelessWidget {
  final String title;
  final String use;
  final String credit;
  final bool adapted;
  final List<_Link> links;

  const _SourceCard({
    required this.title,
    required this.use,
    required this.credit,
    required this.adapted,
    required this.links,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final small = Theme.of(context).textTheme.bodySmall;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(use),
            const SizedBox(height: 8),
            SelectableText(credit,
                style: small?.copyWith(color: AppColors.subtle)),
            if (adapted) ...[
              const SizedBox(height: 4),
              Text(l.sourcesAdapted,
                  style: small?.copyWith(color: AppColors.subtle)),
            ],
            Wrap(
              spacing: 4,
              children: [
                for (final link in links)
                  TextButton(
                    onPressed: () => launchUrl(Uri.parse(link.url),
                        mode: LaunchMode.externalApplication),
                    child: Text(link.label),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
