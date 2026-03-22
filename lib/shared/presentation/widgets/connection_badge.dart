import 'package:flutter/material.dart';

import '../../../app/theme.dart';

class ConnectionBadge extends StatefulWidget {
  const ConnectionBadge({
    super.key,
    required this.status,
  });

  final String status;

  @override
  State<ConnectionBadge> createState() => _ConnectionBadgeState();
}

class _ConnectionBadgeState extends State<ConnectionBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = switch (widget.status) {
      'connected' => AppColors.profit,
      'syncing' => AppColors.warning,
      _ => AppColors.loss,
    };

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final pulse = widget.status == 'connected'
            ? 0.9
            : widget.status == 'syncing'
                ? 0.55 + (_controller.value * 0.45)
                : 1.0;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08 + (widget.status == 'syncing' ? 0.08 * _controller.value : 0)),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: color.withValues(alpha: 0.28)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: pulse),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.status.toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
