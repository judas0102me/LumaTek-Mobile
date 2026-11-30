import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../theme.dart';

const termsRequiredMessage = 'Debes aceptar los Términos y Condiciones.';

/// Abre los Términos y Condiciones (la misma página que la web).
Future<bool> openTerms() =>
    launchUrl(Uri.parse(AppConfig.termsUrl), mode: LaunchMode.externalApplication);

/// Casilla obligatoria "Acepto los Términos y Condiciones" al crear la cuenta.
class TermsCheckbox extends StatefulWidget {
  const TermsCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? errorText;

  @override
  State<TermsCheckbox> createState() => _TermsCheckboxState();
}

class _TermsCheckboxState extends State<TermsCheckbox> {
  late final _link = TapGestureRecognizer()..onTap = openTerms;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Checkbox(
              value: widget.value,
              onChanged: (v) => widget.onChanged(v ?? false),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => widget.onChanged(!widget.value),
                child: Text.rich(
                  TextSpan(
                    text: 'Acepto los ',
                    style: theme.textTheme.bodyMedium,
                    children: [
                      TextSpan(
                        text: 'Términos y Condiciones',
                        recognizer: _link,
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (widget.errorText != null)
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              widget.errorText!,
              style: const TextStyle(color: LumaColors.critical, fontSize: 12),
            ),
          ),
      ],
    );
  }
}
