import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'help_section.dart';

/// Builds the view that shows a bundled help page. Widget tests replace it,
/// because a real WebView needs the platform.
typedef HelpViewBuilder = Widget Function(String asset, HelpSection? section);

final helpViewBuilderProvider = Provider<HelpViewBuilder>(
  (ref) =>
      (asset, section) => HelpWebView(asset: asset, section: section),
);

/// The help pages bundled from help/, shown offline (CR-10-A).
class HelpScreen extends ConsumerWidget {
  final HelpSection? section;
  const HelpScreen({super.key, this.section});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = helpLanguage(Localizations.localeOf(context));
    return Scaffold(
      appBar: AppBar(
        title: Text(l.helpTitle),
        leading: BackButton(onPressed: () => context.pop()),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_browser),
            tooltip: l.helpOpenInBrowser,
            onPressed: () => launchUrl(
              helpWebUrl(lang, section),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ],
      ),
      body: ref.watch(helpViewBuilderProvider)(helpAssetPath(lang), section),
    );
  }
}

class HelpWebView extends StatefulWidget {
  final String asset;
  final HelpSection? section;
  const HelpWebView({super.key, required this.asset, this.section});

  @override
  State<HelpWebView> createState() => _HelpWebViewState();
}

class _HelpWebViewState extends State<HelpWebView> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _failed = false;
  bool _sectionOpened = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.background)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigationRequest,
          onPageFinished: (_) => _onPageFinished(),
          onWebResourceError: (e) {
            if (e.isForMainFrame ?? true) setState(() => _failed = true);
          },
        ),
      )
      ..loadFlutterAsset(widget.asset);
  }

  /// Bundled pages stay in the WebView; everything else (the website, mail
  /// links) opens outside the app.
  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null || uri.scheme == 'file' || uri.scheme == 'about') {
      return NavigationDecision.navigate;
    }
    launchUrl(uri, mode: LaunchMode.externalApplication);
    return NavigationDecision.prevent;
  }

  Future<void> _onPageFinished() async {
    // The app has no dark theme, so the pages stay light inside it. The
    // section is opened only on the first load, not after a language switch.
    final section = _sectionOpened ? null : widget.section?.name;
    _sectionOpened = true;
    await _controller.runJavaScript(
      'window.Help && Help.open(${jsonEncode(section)}, "light");',
    );
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            AppLocalizations.of(context).helpLoadError,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _controller.canGoBack()) {
          await _controller.goBack();
        } else if (context.mounted) {
          context.pop();
        }
      },
      child: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
