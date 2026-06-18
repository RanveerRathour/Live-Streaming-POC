import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../models/live_models.dart';
import '../services/agora_service.dart';

final agoraServiceProvider = Provider<AgoraService>((ref) {
  return AgoraService();
});

final liveStreamProvider = NotifierProvider<LiveStreamNotifier, LiveState>(
  LiveStreamNotifier.new,
);

class LiveStreamNotifier extends Notifier<LiveState> {
  late final AgoraService _service;

  RtcEngine? get engine => _service.engine;

  @override
  LiveState build() {
    _service = ref.read(agoraServiceProvider);

    _service.onJoinSuccess = () {
      state = state.copyWith(status: LiveStatus.liveStarted, isInChannel: true);
      if (state.role == UserRole.host && state.rtmpConfig != null) {
        unawaited(_startRtmpPush());
      }
    };

    _service.onLeaveChannel = () {
      state = state.copyWith(
        status: LiveStatus.liveEnded,
        isInChannel: false,
        isCrossLiveActive: false,
        remoteUserJoined: false,
        clearRemoteUid: true,
        clearError: true,
      );
    };

    _service.onUserJoined = (uid) {
      state = state.copyWith(
        remoteUserJoined: true,
        remoteUid: uid,
        audienceJoinCount: state.audienceJoinCount + 1,
      );
    };

    _service.onUserLeft = (uid) {
      state = state.copyWith(remoteUserJoined: false, clearRemoteUid: true);
    };

    _service.onError = (msg, [bool permanentlyDenied = false]) {
      state = state.copyWith(
        status: LiveStatus.error,
        errorMessage: msg,
        permissionsBlocked: permanentlyDenied,
      );
    };

    _service.onRtmpStateChanged = (rtmpState) {
      if (rtmpState == RtmpStreamPublishState.rtmpStreamPublishStateFailure) {
        state = state.copyWith(
          status: LiveStatus.crossLiveFailed,
          isCrossLiveActive: false,
          errorMessage: 'RTMP push failed. Check URL, stream key, and that Media Push is enabled in Agora Console.',
        );
      } else if (rtmpState == RtmpStreamPublishState.rtmpStreamPublishStateRunning) {
        state = state.copyWith(
          status: LiveStatus.crossLiveConnected,
          isCrossLiveActive: true,
        );
      }
    };

    unawaited(_service.initialize());

    ref.onDispose(() {
      unawaited(_service.dispose());
    });

    return LiveState.initial();
  }

  void saveRtmpConfig(RtmpConfig config) {
    state = state.copyWith(rtmpConfig: config, clearError: true);

    // If host is already live (or a previous push failed) and RTMP is not
    // currently running, start the push now. Without this, saving the config
    // after "Go Live" would never trigger a push.
    final canStartNow = state.role == UserRole.host &&
        state.isInChannel &&
        !state.isCrossLiveActive &&
        state.status != LiveStatus.crossLiveConnecting;
    if (canStartNow) {
      unawaited(_startRtmpPush());
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  Future<void> startHostLive() async {
    if (_service.engine == null) {
      state = state.copyWith(
        status: LiveStatus.error,
        errorMessage: 'Agora not ready. Check permissions and App ID.',
      );
      return;
    }

    state = state.copyWith(
      status: LiveStatus.joining,
      role: UserRole.host,
      clearError: true,
    );

    try {
      await _service.joinAsHost();
      // State transitions handled in onJoinSuccess callback
      // Timeout guard: if neither onJoinSuccess nor onError fires, unblock UI
      Future.delayed(const Duration(seconds: 15), () {
        if (state.status == LiveStatus.joining) {
          state = state.copyWith(
            status: LiveStatus.error,
            errorMessage: 'Join timed out. Token may be expired or invalid.',
          );
        }
      });
    } catch (e) {
      state = state.copyWith(
        status: LiveStatus.error,
        errorMessage: 'Failed to start live stream.',
      );
    }
  }

  Future<void> joinAudience() async {
    if (_service.engine == null) {
      state = state.copyWith(
        status: LiveStatus.error,
        errorMessage: 'Agora not ready. Check permissions and App ID.',
      );
      return;
    }

    state = state.copyWith(
      status: LiveStatus.joining,
      role: UserRole.audience,
      clearError: true,
    );

    try {
      await _service.joinAsAudience();
      // State transitions handled in onJoinSuccess / onUserJoined callbacks
    } catch (e) {
      state = state.copyWith(
        status: LiveStatus.error,
        errorMessage: 'Unable to join live stream.',
      );
    }
  }

  Future<void> endLive() async {
    await _service.leaveChannel();
    // State transitions handled in onLeaveChannel callback
  }

  Future<void> resetToIdle() async {
    state = LiveState.initial().copyWith(rtmpConfig: state.rtmpConfig);
  }

  Future<void> _startRtmpPush() async {
    final config = state.rtmpConfig;
    if (config == null || !config.isValid) return;
    state = state.copyWith(status: LiveStatus.crossLiveConnecting);

    final didConnect = await _service.startCrossLivePush(config);

    state = state.copyWith(
      status:
          didConnect ? LiveStatus.crossLiveConnected : LiveStatus.crossLiveFailed,
      isCrossLiveActive: didConnect,
      errorMessage:
          didConnect ? null : 'Cross-live push failed. Check URL and key.',
    );
  }
}
