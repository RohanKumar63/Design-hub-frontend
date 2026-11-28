import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/config/auth_config.dart';

/// Six boxes driven by one invisible text field, so keyboard input, delete,
/// paste and SMS autofill all work.
class OtpBoxes extends StatefulWidget {
  const OtpBoxes({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hasError,
    required this.onChanged,
    required this.onCompleted,
    this.enabled = true,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final VoidCallback onCompleted;

  /// `false` locks the boxes (e.g. while checking, or after a lockout).
  final bool enabled;

  @override
  State<OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<OtpBoxes> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    widget.focusNode.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    widget.focusNode.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});

  void _focusAndShowKeyboard() {
    if (!widget.enabled) return;
    if (!widget.focusNode.hasFocus) {
      widget.focusNode.requestFocus();
    }
    SystemChannels.textInput.invokeMethod<void>('TextInput.show');
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    final focused = widget.focusNode.hasFocus;
    final active = text.length.clamp(0, AuthConfig.otpLength - 1);
    return Semantics(
      label: 'One-time password, ${AuthConfig.otpLength} digits',
      textField: true,
      child: GestureDetector(
        onTap: widget.enabled ? _focusAndShowKeyboard : null,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Boxes shrink to fit narrow phones (50 px wide at most).
            LayoutBuilder(
              builder: (context, box) {
                const gap = 8.0;
                final size =
                    ((box.maxWidth - gap * (AuthConfig.otpLength - 1)) /
                            AuthConfig.otpLength)
                        .clamp(36.0, 50.0);
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < AuthConfig.otpLength; i++) ...[
                      if (i > 0) const SizedBox(width: gap),
                      _Box(
                        width: size,
                        char: i < text.length ? text[i] : '',
                        highlighted: widget.enabled && focused && i == active,
                        error: widget.hasError,
                      ),
                    ],
                  ],
                );
              },
            ),
            // Invisible field that actually receives the input.
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  enabled: widget.enabled,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  maxLength: AuthConfig.otpLength,
                  showCursor: false,
                  enableInteractiveSelection: false,
                  onTap: _focusAndShowKeyboard,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                  ),
                  onChanged: (v) {
                    widget.onChanged(v);
                    if (v.length == AuthConfig.otpLength) widget.onCompleted();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.width,
    required this.char,
    required this.highlighted,
    required this.error,
  });

  final double width;
  final String char;
  final bool highlighted;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: width + 8,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.authBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: error
              ? AppColors.error
              : highlighted
              ? AppColors.primary
              : AppColors.border,
          width: highlighted ? 1.5 : 1,
        ),
      ),
      child: Text(
        char,
        style: AppText.heading(
          size: 22,
          weight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
