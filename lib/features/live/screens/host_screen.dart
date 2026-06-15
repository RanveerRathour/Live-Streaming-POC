import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/live_models.dart';
import '../providers/live_provider.dart';
import 'settings_screen.dart';

class HostScreen extends ConsumerWidget {
  const HostScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(liveStreamProvider);
    final notifier = ref.read(liveStreamProvider.notifier);
    final engine = notifier.engine;

    final isLive = state.status == LiveStatus.liveStarted ||
        state.status == LiveStatus.crossLiveConnecting ||
        state.status == LiveStatus.crossLiveConnected ||
        state.status == LiveStatus.crossLiveFailed;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Local camera preview
          if (engine != null && isLive)
            AgoraVideoView(
              controller: VideoViewController(
                rtcEngine: engine,
                canvas: const VideoCanvas(uid: 0),
              ),
            )
          else
            Container(
              color: Colors.black87,
              child: const Center(
                child: Icon(Icons.videocam_off, color: Colors.white24, size: 80),
              ),
            ),

          SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      if (isLive && state.audienceJoinCount > 0)
                        _JoinCountBadge(count: state.audienceJoinCount),
                      const SizedBox(width: 8),
                      _StatusBadge(state: state),
                      IconButton(
                        icon: const Icon(Icons.settings, color: Colors.white),
                        tooltip: 'RTMP Settings',
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SettingsScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Controls
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  child: _buildControls(context, state, notifier),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls(
    BuildContext context,
    LiveState state,
    LiveStreamNotifier notifier,
  ) {
    if (state.status == LiveStatus.idle ||
        state.status == LiveStatus.liveEnded) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: () => notifier.startHostLive(),
          icon: const Icon(Icons.videocam),
          label: const Text('Go Live'),
        ),
      );
    }

    if (state.status == LiveStatus.joining) {
      return const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2,
            ),
          ),
          SizedBox(width: 12),
          Text('Joining...', style: TextStyle(color: Colors.white)),
        ],
      );
    }

    if (state.status == LiveStatus.error) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            state.errorMessage ?? 'An error occurred.',
            style: const TextStyle(color: Colors.redAccent),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          if (state.permissionsBlocked)
            FilledButton.icon(
              onPressed: () => openAppSettings(),
              icon: const Icon(Icons.settings),
              label: const Text('Open Settings'),
            )
          else
            FilledButton(
              onPressed: () => notifier.resetToIdle(),
              child: const Text('Try Again'),
            ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (state.status == LiveStatus.crossLiveConnecting)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  'Connecting RTMP...',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => notifier.endLive(),
            icon: const Icon(Icons.stop),
            label: const Text('End Live'),
          ),
        ),
      ],
    );
  }
}

class _JoinCountBadge extends StatelessWidget {
  const _JoinCountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.person, color: Colors.white70, size: 14),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.state});

  final LiveState state;

  Color get _color {
    switch (state.status) {
      case LiveStatus.idle:
      case LiveStatus.liveEnded:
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
      case LiveStatus.error:
        return Colors.red;
    }
  }

  String get _label {
    switch (state.status) {
      case LiveStatus.idle:
        return 'Idle';
      case LiveStatus.joining:
        return 'Joining';
      case LiveStatus.liveStarted:
        return 'Live';
      case LiveStatus.crossLiveConnecting:
        return 'Connecting RTMP';
      case LiveStatus.crossLiveConnected:
        return 'Cross-Live';
      case LiveStatus.crossLiveFailed:
        return 'RTMP Failed';
      case LiveStatus.liveEnded:
        return 'Ended';
      case LiveStatus.error:
        return 'Error';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _color.withAlpha(50),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            _label,
            style: TextStyle(
              color: _color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
