import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme.dart';

class PriceFlashText extends StatefulWidget {
  const PriceFlashText({
    super.key,
    required this.value,
    required this.text,
    this.style,
    this.textAlign,
  });

  final double value;
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  State<PriceFlashText> createState() => _PriceFlashTextState();
}

class _PriceFlashTextState extends State<PriceFlashText> {
  double? _previousValue;
  Color _flashColor = Colors.transparent;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _previousValue = widget.value;
  }

  @override
  void didUpdateWidget(covariant PriceFlashText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_previousValue == null || widget.value == _previousValue) return;

    _flashColor = widget.value > _previousValue! ? AppColors.profit : AppColors.loss;
    _previousValue = widget.value;
    _timer?.cancel();
    setState(() {});
    _timer = Timer(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      setState(() {
        _flashColor = Colors.transparent;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: _flashColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        widget.text,
        textAlign: widget.textAlign,
        style: widget.style,
      ),
    );
  }
}
