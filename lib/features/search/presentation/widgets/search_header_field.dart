import 'package:flutter/material.dart';

import '../../../../core/app_theme.dart';
import 'search_logic.dart';

class SearchHeaderField extends StatelessWidget {
  const SearchHeaderField({
    required this.controller,
    required this.focusNode,
    required this.hasText,
    required this.onBack,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    this.bottom,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasText;
  final VoidCallback onBack;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: SearchPalette.headerBg,
      border: Border(bottom: BorderSide(color: SearchPalette.headerBorder)),
    ),
    child: SafeArea(
      bottom: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
            child: Row(
              children: [
                Semantics(
                  button: true,
                  label: 'Back',
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      tooltip: 'Back',
                      onPressed: onBack,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppTheme.foreground,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onChanged: onChanged,
                      onSubmitted: onSubmitted,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppTheme.foreground,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search titles, authors, chapters...',
                        hintStyle: const TextStyle(
                          fontSize: 14,
                          color: SearchPalette.muted,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: SearchPalette.muted,
                        ),
                        suffixIcon: hasText
                            ? Semantics(
                                button: true,
                                label: 'Clear search',
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: IconButton(
                                    tooltip: 'Clear search',
                                    onPressed: onClear,
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 19,
                                      color: SearchPalette.muted,
                                    ),
                                  ),
                                ),
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppTheme.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppTheme.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: SearchPalette.buttonFill,
                            width: 1.8,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          ?bottom,
        ],
      ),
    ),
  );
}
