import 'package:flutter/material.dart';

import '../models/live_status.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status, this.errorMessage});

  final LiveStatus status;
  final String? errorMessage;

  Color _color() {
    switch (status) {
      case LiveStatus.idle:
        return Colors.grey;
      case LiveStatus.joining:
        return Colors.orange;
      case LiveStatus.liveStarted:
        return Colors.green;
      case LiveStatus.crossLiveConnecting:
        return Colors.blue;
      case LiveStatus.crossLiveConnected:
        return Colors.teal;
      case LiveStatus.crossLiveFailed:
        return Colors.red;
      case LiveStatus.liveEnded:
        return Colors.grey;
      case LiveStatus.error:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: color.withAlpha(38),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                status.label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: 4),
          Text(
            errorMessage!,
            style: const TextStyle(color: Colors.redAccent, fontSize: 11),
            textAlign: TextAlign.end,
          ),
        ],
      ],
    );
  }
}
