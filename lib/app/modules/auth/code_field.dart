import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// One box per digit. A single invisible text field on top does the work, so
/// pasting and filling in the code from an SMS keep working.
class CodeField extends StatefulWidget {
  const CodeField({
    super.key,
    required this.controller,
    required this.length,
    required this.onChanged,
  });

  final TextEditingController controller;
  final int length;
  final ValueChanged<String> onChanged;

  @override
  State<CodeField> createState() => _CodeFieldState();
}

class _CodeFieldState extends State<CodeField> {
  static const _height = 58.0;

  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _height,
    child: Stack(
      children: [
        ExcludeSemantics(
          child: ListenableBuilder(
            listenable: Listenable.merge([widget.controller, _focus]),
            builder: (context, _) => _buildBoxes(context),
          ),
        ),
        Positioned.fill(
          child: TextField(
            controller: widget.controller,
            focusNode: _focus,
            autofocus: true,
            autofillHints: const [AutofillHints.oneTimeCode],
            keyboardType: TextInputType.number,
            showCursor: false,
            style: const TextStyle(color: Colors.transparent),
            decoration: const InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(widget.length),
            ],
            onChanged: widget.onChanged,
          ),
        ),
      ],
    ),
  );

  Widget _buildBoxes(BuildContext context) {
    final theme = Theme.of(context);
    final code = widget.controller.text;
    return Row(
      spacing: 8,
      children: [
        for (var i = 0; i < widget.length; i++)
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              height: _height,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  width: 1.5,
                  color:
                      i < code.length || (_focus.hasFocus && i == code.length)
                          ? theme.primaryColor
                          : theme.dividerColor,
                ),
              ),
              child: Text(
                i < code.length ? code[i] : '',
                style: theme.textTheme.headlineMedium,
                textScaler: TextScaler.noScaling,
              ),
            ),
          ),
      ],
    );
  }
}
