import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/constants/app_colors.dart';

class LiveBadge extends StatefulWidget {
  final String text;
  final bool isAnimated;

  const LiveBadge({
    super.key,
    this.text = 'LIVE',
    this.isAnimated = true,
  });

  @override
  State<LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<LiveBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _opacityAnimation =
        Tween<double>(begin: 0.3, end: 1.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.liveRed.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.liveRed.withOpacity(0.4), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.isAnimated)
            FadeTransition(
              opacity: _opacityAnimation,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: colors.liveRed,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: colors.liveRed,
                      blurRadius: 4,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: colors.liveRed,
                shape: BoxShape.circle,
              ),
            ),
          const SizedBox(width: 5),
          Text(
            widget.text,
            style: GoogleFonts.outfit(
              color: colors.liveRed,
              fontWeight: FontWeight.w800,
              fontSize: 11,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}
