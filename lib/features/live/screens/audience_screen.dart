import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/live_models.dart';
import '../providers/live_provider.dart';

class AudienceScreen extends ConsumerWidget {
  const AudienceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(liveStreamProvider);
    final notifier = ref.read(liveStreamProvider.notifier);
    final engine = notifier.engine;
    final channelId =
        dotenv.env['AGORA_CHANNEL_NAME']?.trim() ?? 'test_live';

    final showRemoteVideo =
        engine != null && state.remoteUserJoined && state.remoteUid != null;

    Future<void> leaveAndPop() async {
      if (state.isInChannel) await notifier.endLive();
      if (context.mounted) Navigator.of(context).pop();
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await leaveAndPop();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            if (showRemoteVideo)
              AgoraVideoView(
                controller: VideoViewController.remote(
                  rtcEngine: engine,
                  canvas: VideoCanvas(uid: state.remoteUid!),
                  connection: RtcConnection(channelId: channelId),
                ),
              )
            else
              Container(
                color: Colors.black87,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        state.status == LiveStatus.joining
                            ? Icons.hourglass_empty
                            : Icons.live_tv,
                        color: Colors.white24,
                        size: 80,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _placeholderText(state.status),
                        style: const TextStyle(color: Colors.white38),
                      ),
                    ],
                  ),
                ),
              ),

            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          onPressed: leaveAndPop,
                        ),
                        const Spacer(),
                        _buildStatusChip(state),
                      ],
                    ),
                  ),

                  const Spacer(),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    child: _buildControls(state, notifier),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _placeholderText(LiveStatus status) {
    switch (status) {
      case LiveStatus.joining:
        return 'Joining...';
      case LiveStatus.liveStarted:
        return 'Waiting for host...';
      case LiveStatus.liveEnded:
        return 'Stream ended';
      case LiveStatus.error:
        return 'Connection error';
      default:
        return 'Press Join to watch the stream';
    }
  }

  Widget _buildControls(LiveState state, LiveStreamNotifier notifier) {
    if (state.status == LiveStatus.idle ||
        state.status == LiveStatus.liveEnded ||
        state.status == LiveStatus.error) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: () => notifier.joinAudience(),
          icon: const Icon(Icons.live_tv),
          label: const Text('Join Live'),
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

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
        onPressed: () => notifier.endLive(),
        icon: const Icon(Icons.exit_to_app),
        label: const Text('Leave'),
      ),
    );
  }

  Widget _buildStatusChip(LiveState state) {
    Color color;
    String label;

    switch (state.status) {
      case LiveStatus.idle:
      case LiveStatus.liveEnded:
        color = Colors.grey;
        label = state.status == LiveStatus.liveEnded ? 'Ended' : 'Idle';
      case LiveStatus.joining:
        color = Colors.orange;
        label = 'Joining';
      case LiveStatus.liveStarted:
        color = state.remoteUserJoined ? Colors.green : Colors.orange;
        label = state.remoteUserJoined ? 'Watching' : 'Waiting';
      case LiveStatus.error:
        color = Colors.red;
        label = 'Error';
      default:
        color = Colors.grey;
        label = '';
    }

    if (label.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(50),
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
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
