import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';

class LanguageOption {
  final String name;
  final String nativeName;
  final String code;

  const LanguageOption({
    required this.name,
    required this.nativeName,
    required this.code,
  });
}

class LanguageButton extends StatelessWidget {
  final Color? color;

  const LanguageButton({super.key, this.color});

  static const List<LanguageOption> options = [
    LanguageOption(name: 'English', nativeName: 'English', code: 'EN'),
    LanguageOption(name: 'Hindi', nativeName: 'हिन्दी', code: 'HI'),
    LanguageOption(name: 'Marathi', nativeName: 'मराठी', code: 'MR'),
    LanguageOption(name: 'Gujarati', nativeName: 'ગુજરાતી', code: 'GU'),
    LanguageOption(name: 'Kannada', nativeName: 'ಕನ್ನಡ', code: 'KN'),
    LanguageOption(name: 'Tamil', nativeName: 'தமிழ்', code: 'TA'),
    LanguageOption(name: 'Telugu', nativeName: 'తెలుగు', code: 'TE'),
    LanguageOption(name: 'Punjabi', nativeName: 'ਪੰਜਾਬੀ', code: 'PA'),
  ];

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final current = state.selectedLanguage;
    final currentOption = options.firstWhere(
      (o) => o.name == current,
      orElse: () => options.first,
    );
    final fg = color ?? AppColors.maroon;

    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: PopupMenuThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.line),
          ),
        ),
      ),
      child: PopupMenuButton<String>(
        tooltip: 'Change language',
        initialValue: current,
        onSelected: (lang) => state.setLanguage(lang),
        offset: const Offset(0, 42),
        itemBuilder: (context) => [
          for (final opt in options)
            PopupMenuItem<String>(
              value: opt.name,
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: current == opt.name ? AppColors.maroon : AppColors.blush,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      opt.code,
                      style: TextStyle(
                        color: current == opt.name ? Colors.white : AppColors.maroon,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          opt.name,
                          style: TextStyle(
                            fontWeight: current == opt.name ? FontWeight.w800 : FontWeight.w600,
                            color: current == opt.name ? AppColors.maroon : AppColors.ink,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          opt.nativeName,
                          style: TextStyle(
                            fontSize: 12,
                            color: current == opt.name ? AppColors.maroonLight : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (current == opt.name)
                    const Icon(Icons.check_rounded, color: AppColors.maroon, size: 20),
                ],
              ),
            ),
        ],
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: fg.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: fg.withValues(alpha: 0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.translate_rounded, size: 17, color: fg),
              const SizedBox(width: 5),
              Text(
                currentOption.code,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.arrow_drop_down_rounded, size: 18, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}
