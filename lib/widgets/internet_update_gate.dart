import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/app_strings.dart';
import '../core/theme.dart';
import '../services/firestore_service.dart';
import '../services/update_service.dart';
import 'common_widgets.dart';
import 'language_picker.dart';

/// Wraps every Visor Factory app to strictly enforce:
/// 1. **Internet-only access** (blocks usage immediately if offline).
/// 2. **Automatic update check** on launch, every resume, and periodically.
class InternetAndUpdateGate extends StatefulWidget {
  const InternetAndUpdateGate({
    super.key,
    required this.target,
    required this.child,
    this.bypassForTest = false,
  });

  final AppTarget target;
  final Widget child;
  final bool bypassForTest;

  @override
  State<InternetAndUpdateGate> createState() => _InternetAndUpdateGateState();
}

class _InternetAndUpdateGateState extends State<InternetAndUpdateGate>
    with WidgetsBindingObserver {
  GateCheckStatus _status = GateCheckStatus.onlineUpToDate;
  UpdateManifest? _manifest;
  bool _initialChecking = false;
  bool _checkingNow = false;
  bool _downloading = false;
  double _downloadProgress = 0;
  String _downloadLabel = '';
  String? _error;
  Timer? _pollTimer;

  bool get _enabled => !widget.bypassForTest && FirestoreService.instance.isReady;

  @override
  void initState() {
    super.initState();
    if (_enabled) {
      WidgetsBinding.instance.addObserver(this);
      _initialChecking = true;
      _runCheck(isBackground: false);
      // Periodic internet + update verification every 20 seconds while active.
      _pollTimer = Timer.periodic(
        const Duration(seconds: 20),
        (_) => _runCheck(isBackground: true),
      );
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    if (_enabled) {
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_enabled || _downloading) return;
    if (state == AppLifecycleState.resumed) {
      // Check internet & search for update EVERY time the user reopens the app!
      _runCheck(isBackground: false);
    }
  }

  Future<void> _runCheck({required bool isBackground}) async {
    if (_checkingNow || _downloading) return;
    _checkingNow = true;
    if (!isBackground && mounted && _status != GateCheckStatus.onlineUpToDate) {
      setState(() => _error = null);
    }

    final result = await UpdateService.instance.checkInternetAndUpdate();
    _checkingNow = false;
    if (!mounted) return;
    setState(() {
      _initialChecking = false;
      _status = result.status;
      _manifest = result.manifest;
      if (result.status == GateCheckStatus.onlineUpToDate) {
        _error = null;
      }
    });
  }

  Future<void> _startUpdate() async {
    final manifest = _manifest;
    if (manifest == null || _downloading) return;
    setState(() {
      _downloading = true;
      _downloadProgress = 0;
      _downloadLabel = 'Starting download...';
      _error = null;
    });
    try {
      await UpdateService.instance.downloadAndInstallApk(
        manifest: manifest,
        target: widget.target,
        onProgress: (p, label) {
          if (!mounted) return;
          setState(() {
            _downloadProgress = p;
            _downloadLabel = label;
          });
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _downloading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled) return widget.child;
    final s = AppStrings.of(context);

    if (_initialChecking) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  s.checkingInternet,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_status == GateCheckStatus.offline) {
      return Scaffold(
        appBar: AppBar(actions: const [LanguageCornerButton()]),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SurfaceCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTheme.dangerBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.wifi_off_rounded,
                        size: 30,
                        color: AppTheme.danger,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.internetRequired,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.internetRequiredSub,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.inkSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => _runCheck(isBackground: false),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(s.retryConnection),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (_status == GateCheckStatus.updateRequired && _manifest != null) {
      final m = _manifest!;
      return Scaffold(
        appBar: AppBar(actions: const [LanguageCornerButton()]),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SurfaceCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTheme.infoBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.system_update_rounded,
                        size: 30,
                        color: AppTheme.ownerAccent,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.updateAvailable,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Version ${m.version} (Build ${m.buildNumber}) is ready.\nInstalled: ${UpdateService.currentVersion} (Build ${UpdateService.currentBuildNumber})',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.inkSecondary,
                        height: 1.4,
                      ),
                    ),
                    if (m.notes.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.canvas,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Text(
                          m.notes.trim(),
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.inkSecondary,
                          ),
                        ),
                      ),
                    ],
                    if (_downloading) ...[
                      const SizedBox(height: 18),
                      LinearProgressIndicator(
                        value: _downloadProgress > 0 ? _downloadProgress : null,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _downloadLabel,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkSecondary,
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.dangerBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.danger,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: _downloading
                          ? null
                          : () {
                              if (kIsWeb) {
                                _runCheck(isBackground: false);
                              } else {
                                _startUpdate();
                              }
                            },
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: Text(
                        kIsWeb
                            ? 'Refresh Browser to Update'
                            : (_downloading
                                ? 'Updating...'
                                : s.downloadInstall),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return widget.child;
  }
}
