import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/rtmp_config.dart';
import '../models/live_status.dart';

class LiveStreamState {
  final LiveStatus status;
  final String? errorMessage;
  final Set<int> remoteUids;
  final bool isInitialized;
  final bool isHost;

  const LiveStreamState({
    this.status = LiveStatus.idle,
    this.errorMessage,
    this.remoteUids = const {},
    this.isInitialized = false,
    this.isHost = false,
  });

  LiveStreamState copyWith({
    LiveStatus? status,
    String? errorMessage,
    Set<int>? remoteUids,
    bool? isInitialized,
    bool? isHost,
    bool clearError = false,
  }) {
    return LiveStreamState(
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      remoteUids: remoteUids ?? this.remoteUids,
      isInitialized: isInitialized ?? this.isInitialized,
      isHost: isHost ?? this.isHost,
    );
  }
}

class LiveStreamNotifier extends Notifier<LiveStreamState> {
  RtcEngine? _engine;

  RtcEngine? get engine => _engine;

  @override
  LiveStreamState build() {
    ref.onDispose(_cleanup);
    return const LiveStreamState();
  }

  void _cleanup() {
    final engine = _engine;
    _engine = null;
    engine?.leaveChannel();
    Future.delayed(const Duration(milliseconds: 200)).then((_) {
      engine?.release();
    });
  }

  Future<void> initialize() async {
    if (state.isInitialized) return;

    final cameraOk = await Permission.camera.request();
    final micOk = await Permission.microphone.request();

    if (!cameraOk.isGranted || !micOk.isGranted) {
      state = state.copyWith(
        status: LiveStatus.error,
        errorMessage: 'Camera and microphone permissions required.',
      );
      return;
    }

    final appId = dotenv.env['AGORA_APP_ID']?.trim() ?? '';
    if (appId.isEmpty) {
      state = state.copyWith(
        status: LiveStatus.error,
        errorMessage: 'AGORA_APP_ID not set in .env',
      );
      return;
    }

    _engine = createAgoraRtcEngine();
    await _engine!.initialize(RtcEngineContext(appId: appId));

    _engine!.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          state = state.copyWith(
            status: LiveStatus.liveStarted,
            clearError: true,
          );
        },
        onLeaveChannel: (connection, stats) {
          state = state.copyWith(
            status: LiveStatus.liveEnded,
            remoteUids: {},
            clearError: true,
          );
        },
        onUserJoined: (connection, remoteUid, elapsed) {
          state = state.copyWith(remoteUids: {...state.remoteUids, remoteUid});
        },
        onUserOffline: (connection, remoteUid, reason) {
          final updated = Set<int>.from(state.remoteUids)..remove(remoteUid);
          state = state.copyWith(remoteUids: updated);
        },
        onError: (err, msg) {
          state = state.copyWith(
            status: LiveStatus.error,
            errorMessage: 'Agora error: $msg',
          );
        },
      ),
    );

    await _engine!.enableVideo();
    await _engine!.setChannelProfile(
      ChannelProfileType.channelProfileLiveBroadcasting,
    );

    state = state.copyWith(isInitialized: true);
  }

  Future<void> joinAsHost() async {
    if (!state.isInitialized) await initialize();
    if (state.status == LiveStatus.error) return;

    state = state.copyWith(status: LiveStatus.joining, isHost: true);

    final token = dotenv.env['AGORA_TOKEN']?.trim() ?? '';
    final channelId = dotenv.env['AGORA_CHANNEL_NAME']?.trim() ?? 'test_live';

    await _engine!.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
    await _engine!.startPreview();
    await _engine!.joinChannel(
      token: token,
      channelId: channelId,
      uid: 0,
      options: const ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
      ),
    );
  }

  Future<void> joinAsAudience() async {
    if (!state.isInitialized) await initialize();
    if (state.status == LiveStatus.error) return;

    state = state.copyWith(status: LiveStatus.joining, isHost: false);

    final token = dotenv.env['AGORA_TOKEN']?.trim() ?? '';
    final channelId = dotenv.env['AGORA_CHANNEL_NAME']?.trim() ?? 'test_live';

    await _engine!.setClientRole(role: ClientRoleType.clientRoleAudience);
    await _engine!.joinChannel(
      token: token,
      channelId: channelId,
      uid: 0,
      options: const ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        clientRoleType: ClientRoleType.clientRoleAudience,
      ),
    );
  }

  Future<void> startRtmpPush(RtmpConfig config) async {
    state = state.copyWith(
      status: LiveStatus.crossLiveConnecting,
      clearError: true,
    );
    // Simulated RTMP push for POC
    await Future.delayed(const Duration(seconds: 2));
    state = state.copyWith(status: LiveStatus.crossLiveConnected);
  }

  Future<void> stopRtmpPush() async {
    if (state.status == LiveStatus.crossLiveConnected ||
        state.status == LiveStatus.crossLiveConnecting) {
      state = state.copyWith(status: LiveStatus.liveStarted);
    }
  }

  Future<void> endLive() async {
    await stopRtmpPush();
    await _engine?.leaveChannel();
  }

  Future<void> leaveChannel() async {
    await _engine?.leaveChannel();
  }
}

final liveStreamProvider =
    NotifierProvider.autoDispose<LiveStreamNotifier, LiveStreamState>(
      LiveStreamNotifier.new,
    );
