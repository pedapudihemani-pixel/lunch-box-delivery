import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';

class OtpInputRow extends StatefulWidget {
  const OtpInputRow({
    super.key,
    required this.onChanged,
    this.onSubmitted,
    this.initialValue = '',
    this.autofocus = true,
  });

  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final String initialValue;
  final bool autofocus;

  @override
  State<OtpInputRow> createState() => _OtpInputRowState();
}

class _OtpInputRowState extends State<OtpInputRow> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(4, (index) {
      final char = index < widget.initialValue.length
          ? widget.initialValue[index]
          : '';
      return TextEditingController(text: char);
    });
    _focusNodes = List.generate(4, (_) => FocusNode());
    if (widget.autofocus && widget.initialValue.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusNodes[0].requestFocus();
      });
    }
  }

  @override
  void didUpdateWidget(covariant OtpInputRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue &&
        widget.initialValue != _currentCode) {
      for (var i = 0; i < 4; i++) {
        _controllers[i].text =
            i < widget.initialValue.length ? widget.initialValue[i] : '';
      }
      if (widget.initialValue.length == 4) {
        _focusNodes[3].unfocus();
      }
      setState(() {});
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _currentCode => _controllers.map((e) => e.text.trim()).join();

  void _emit() {
    final code = _currentCode;
    widget.onChanged(code);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(4, (index) {
        final filled = _controllers[index].text.isNotEmpty;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: index == 0 ? 0 : 6,
              right: index == 3 ? 0 : 6,
            ),
            child: SizedBox(
              height: 60,
              child: TextField(
                controller: _controllers[index],
                focusNode: _focusNodes[index],
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 1,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                decoration: InputDecoration(
                  counterText: '',
                  filled: true,
                  fillColor: filled
                      ? AppColors.primarySoft.withValues(alpha: 0.45)
                      : AppColors.background,
                  contentPadding: EdgeInsets.zero,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(
                      color: filled ? AppColors.primary : AppColors.border,
                      width: filled ? 1.6 : 1.1,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 2.0,
                    ),
                  ),
                ),
                onChanged: (value) {
                  if (value.isNotEmpty) {
                    if (index < 3) {
                      _focusNodes[index + 1].requestFocus();
                    } else {
                      _focusNodes[index].unfocus();
                    }
                  } else if (index > 0) {
                    _focusNodes[index - 1].requestFocus();
                  }
                  _emit();
                },
                onSubmitted: (_) {
                  if (index == 3) {
                    widget.onSubmitted?.call(_currentCode);
                  }
                },
              ),
            ),
          ),
        );
      }),
    );
  }
}
