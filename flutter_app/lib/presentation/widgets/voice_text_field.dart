import 'package:flutter/material.dart';
import '../../core/services/voice_input_service.dart';
import '../../core/theme/app_theme.dart';

/// A [TextFormField] with a built-in microphone button that fills the field
/// using the device / browser's speech recognition engine (Arabic by default).
///
/// Usage:
/// ```dart
/// VoiceTextField(
///   controller: _nameCtrl,
///   label: 'اسم المصروف',
///   prefixIcon: Icons.label_outline,
/// )
/// ```
class VoiceTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final IconData? prefixIcon;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;
  final bool isNumberField;
  final Color? accentColor;
  final InputDecoration? decoration;
  final void Function(String)? onVoiceResult;

  const VoiceTextField({
    super.key,
    required this.controller,
    required this.label,
    this.prefixIcon,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.maxLines = 1,
    this.isNumberField = false,
    this.accentColor,
    this.decoration,
    this.onVoiceResult,
  });

  @override
  State<VoiceTextField> createState() => _VoiceTextFieldState();
}

class _VoiceTextFieldState extends State<VoiceTextField>
    with SingleTickerProviderStateMixin {
  final _voice = VoiceInputService();
  bool _listening = false;
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _pulseCtrl.stop();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_listening) {
      await _voice.stopListening();
      setState(() => _listening = false);
      _pulseCtrl.stop();
      return;
    }

    setState(() => _listening = true);
    _pulseCtrl.repeat(reverse: true);

    await _voice.startListening(
      localeId: 'ar-SA',
      onResult: (text) {
        if (widget.isNumberField) {
          final num = VoiceInputService.parseSpokenNumber(text);
          if (num != null) {
            widget.controller.text =
                num % 1 == 0 ? num.toStringAsFixed(0) : num.toStringAsFixed(2);
          } else {
            // just put raw text so user can see what was heard
            widget.controller.text = text;
          }
        } else {
          widget.controller.text = text;
        }
        widget.controller.selection = TextSelection.fromPosition(
          TextPosition(offset: widget.controller.text.length),
        );
        widget.onVoiceResult?.call(text);
      },
      onFinal: (_) {
        if (mounted) {
          setState(() => _listening = false);
          _pulseCtrl.stop();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.accentColor ?? AppColors.primary;

    final micButton = ScaleTransition(
      scale: _listening ? _pulseAnim : const AlwaysStoppedAnimation(1.0),
      child: IconButton(
        onPressed: _toggleListening,
        tooltip: _listening ? 'إيقاف الاستماع' : 'إدخال صوتي',
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Icon(
            _listening ? Icons.mic : Icons.mic_none_outlined,
            key: ValueKey(_listening),
            color: _listening ? Colors.redAccent : color,
            size: 22,
          ),
        ),
      ),
    );

    // Build decoration
    final base = widget.decoration ??
        InputDecoration(
          labelText: widget.label,
          prefixIcon:
              widget.prefixIcon != null ? Icon(widget.prefixIcon) : null,
        );

    final decorated = base.copyWith(
      suffixIcon: micButton,
      labelText: base.labelText ?? widget.label,
    );

    return TextFormField(
      controller: widget.controller,
      keyboardType: widget.keyboardType,
      validator: widget.validator,
      maxLines: widget.maxLines,
      decoration: decorated,
    );
  }
}

/// A compact mic-only icon button to embed anywhere.
class VoiceMicButton extends StatefulWidget {
  final void Function(String text) onResult;
  final Color? color;
  final bool isNumberField;

  const VoiceMicButton({
    super.key,
    required this.onResult,
    this.color,
    this.isNumberField = false,
  });

  @override
  State<VoiceMicButton> createState() => _VoiceMicButtonState();
}

class _VoiceMicButtonState extends State<VoiceMicButton>
    with SingleTickerProviderStateMixin {
  final _voice = VoiceInputService();
  bool _listening = false;
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
    _ctrl.stop();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_listening) {
      await _voice.stopListening();
      setState(() => _listening = false);
      _ctrl.stop();
      return;
    }
    setState(() => _listening = true);
    _ctrl.repeat(reverse: true);
    await _voice.startListening(
      localeId: 'ar-SA',
      onResult: widget.onResult,
      onFinal: (_) {
        if (mounted) {
          setState(() => _listening = false);
          _ctrl.stop();
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? AppColors.primary;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Transform.scale(
        scale: _listening ? (0.85 + _ctrl.value * 0.15) : 1.0,
        child: child,
      ),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: _listening
              ? Colors.red.withValues(alpha: 0.12)
              : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _listening
                ? Colors.redAccent.withValues(alpha: 0.5)
                : color.withValues(alpha: 0.3),
          ),
        ),
        child: IconButton(
          padding: EdgeInsets.zero,
          onPressed: _toggle,
          tooltip: _listening ? 'إيقاف الاستماع' : 'إدخال صوتي',
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Icon(
              _listening ? Icons.mic : Icons.mic_none_outlined,
              key: ValueKey(_listening),
              color: _listening ? Colors.redAccent : color,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}
