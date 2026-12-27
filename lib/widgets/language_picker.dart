import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_strings.dart';
import '../core/theme.dart';
import '../data/app_store.dart';

/// Opens a clean bottom sheet listing all supported languages.
Future<void> showLanguagePickerSheet(BuildContext context) async {
  AppStore? store;
  try {
    store = context.read<AppStore>();
  } catch (_) {
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetCtx) {
      final active = store!.language;
      final strings = AppStrings(active);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.chooseLanguage,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                strings.chooseLanguageSub,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.inkSecondary,
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: AppLanguage.values.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (_, i) {
                    final lang = AppLanguage.values[i];
                    final selected = lang == active;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        store!.setLanguage(lang);
                        Navigator.of(sheetCtx).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? AppTheme.infoBg : AppTheme.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? AppTheme.ownerAccent
                                : AppTheme.border,
                            width: selected ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lang.nativeName,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? AppTheme.ownerAccent
                                          : AppTheme.ink,
                                    ),
                                  ),
                                  if (lang.nativeName != lang.englishName)
                                    Text(
                                      lang.englishName,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppTheme.inkSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (selected)
                              const Icon(
                                Icons.check_circle_rounded,
                                color: AppTheme.ownerAccent,
                                size: 22,
                              )
                            else
                              const Icon(
                                Icons.circle_outlined,
                                color: AppTheme.borderStrong,
                                size: 20,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Compact top-right corner language switcher button for AppBars on every screen.
class LanguageCornerButton extends StatelessWidget {
  const LanguageCornerButton({super.key});

  @override
  Widget build(BuildContext context) {
    AppLanguage lang = AppLanguage.en;
    try {
      lang = context.watch<AppStore>().language;
    } catch (_) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: TextButton.icon(
        onPressed: () => showLanguagePickerSheet(context),
        style: TextButton.styleFrom(
          foregroundColor: AppTheme.ink,
          backgroundColor: AppTheme.canvas,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          minimumSize: const Size(0, 36),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppTheme.border),
          ),
        ),
        icon: const Icon(Icons.translate_rounded, size: 16),
        label: Text(
          lang.code.toUpperCase(),
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

/// Inline language selector card shown on Login screens (English | हिन्दी | More).
class InlineLanguageSelector extends StatelessWidget {
  const InlineLanguageSelector({super.key});

  @override
  Widget build(BuildContext context) {
    AppStore? store;
    try {
      store = context.watch<AppStore>();
    } catch (_) {
      return const SizedBox.shrink();
    }
    final active = store.language;
    final strings = AppStrings(active);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.translate_rounded,
                  size: 16, color: AppTheme.inkSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  strings.language,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.inkSecondary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => showLanguagePickerSheet(context),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(
                  '+${AppLanguage.values.length - 2} More',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _LangPill(
                  label: 'English',
                  selected: active == AppLanguage.en,
                  onTap: () => store!.setLanguage(AppLanguage.en),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _LangPill(
                  label: 'हिन्दी',
                  selected: active == AppLanguage.hi,
                  onTap: () => store!.setLanguage(AppLanguage.hi),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LangPill extends StatelessWidget {
  const _LangPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : AppTheme.canvas,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.borderStrong,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppTheme.ink,
          ),
        ),
      ),
    );
  }
}
