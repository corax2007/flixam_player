import 'dart:async';
import 'package:flutter/material.dart';
import 'tv_theme.dart';

/// Oben rechts schwebende Status-Pillen (WireGuard / Trakt / Uhrzeit).
/// Zeigt nur vorhandene Zustaende - keine eigenen Service-Abfragen.
class FlixamStatusPillBar extends StatefulWidget {
  final bool vpnActive;
  final String? traktStatus;
  const FlixamStatusPillBar({
    super.key,
    required this.vpnActive,
    required this.traktStatus,
  });

  @override
  State<FlixamStatusPillBar> createState() => _FlixamStatusPillBarState();
}

class _FlixamStatusPillBarState extends State<FlixamStatusPillBar> {
  late DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _clock =>
      '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _pill(
          'WG0 • ${widget.vpnActive ? 'AKTIV' : 'AUS'}',
          widget.vpnActive ? FlixamTvTheme.wireguard : FlixamTvTheme.textSecondary,
        ),
        const SizedBox(width: 8),
        _pill(
          'TRAKT • ${widget.traktStatus ?? 'N/A'}',
          widget.traktStatus == null
              ? FlixamTvTheme.textSecondary
              : FlixamTvTheme.cyan,
        ),
        const SizedBox(width: 8),
        _pill(_clock, FlixamTvTheme.textPrimary),
      ],
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: FlixamTvTheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
