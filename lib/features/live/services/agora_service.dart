import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/live_models.dart';

typedef AgoraCallback = void Function();
typedef AgoraUidCallback = void Function(int uid);
typedef AgoraErrorCallback = void Function(String message);
typedef AgoraRtmpStateCallback = void Function(RtmpStreamPublishState state);

class AgoraService {
  RtcEngine? _engine;

  AgoraCallback? onJoinSuccess;
  AgoraCallback? onLeaveChannel;
  AgoraUidCallback? onUserJoined;
  AgoraUidCallback? onUserLeft;
  AgoraErrorCallback? onError;
  AgoraRtmpStateCallback? onRtmpStateChanged;

  // Completer used to resolve startCrossLivePush when first state arrives
  Completer<bool>? _rtmpCompleter;
  int _localUid = 0;

  RtcEngine? get engine => _engine;

  Future<void> initialize() async {
    final camera = await Permission.camera.request();
    final mic = await Permission.microphone.request();

    if (!camera.isGranted || !mic.isGranted) {
      onError?.call('Camera and microphone permissions required.');
      return;
    }

    final appId = dotenv.env['AGORA_APP_ID']?.trim() ?? '';
    if (appId.isEmpty) {
      onError?.call('AGORA_APP_ID not set in .env');
      return;
    }

    _engine = createAgoraRtcEngine();
    await _engine!.initialize(RtcEngineContext(appId: appId));

    _engine!.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          _localUid = connection.localUid ?? 0;
          onJoinSuccess?.call();
        },
        onLeaveChannel: (connection, stats) => onLeaveChannel?.call(),
        onUserJoined: (connection, uid, elapsed) => onUserJoined?.call(uid),
        onUserOffline: (connection, uid, reason) => onUserLeft?.call(uid),
        onError: (err, msg) => onError?.call(msg),
        onRtmpStreamingStateChanged: (url, state, reason) {
          final running =
              state == RtmpStreamPublishState.rtmpStreamPublishStateRunning;
          final failed =
              state == RtmpStreamPublishState.rtmpStreamPublishStateFailure;

          // Resolve the pending push attempt
          if (_rtmpCompleter != null && !_rtmpCompleter!.isCompleted) {
            if (running || failed) {
              _rtmpCompleter!.complete(running);
              _rtmpCompleter = null;
            }
          }

          // Notify notifier of ongoing state changes (e.g. mid-stream failure)
          onRtmpStateChanged?.call(state);
        },
      ),
    );

    await _engine!.enableVideo();
    await _engine!.setChannelProfile(
      ChannelProfileType.channelProfileLiveBroadcasting,
    );
  }

  Future<void> joinAsHost() async {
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

  Future<bool> startCrossLivePush(RtmpConfig config) async {
    if (_engine == null || !config.isValid) return false;

    try {
      final transcoding = LiveTranscoding(
        width: 720,
        height: 1280,
        videoBitrate: 1500,
        videoFramerate: 30,
        audioSampleRate: AudioSampleRateType.audioSampleRate44100,
        audioBitrate: 128,
        audioChannels: 2,
        transcodingUsers: [
          TranscodingUser(
            uid: _localUid,
            x: 0,
            y: 0,
            width: 720,
            height: 1280,
            zOrder: 1,
            alpha: 1.0,
          ),
        ],
      );

      _rtmpCompleter = Completer<bool>();

      await _engine!.startRtmpStreamWithTranscoding(
        url: config.fullPushUrl,
        transcoding: transcoding,
      );

      // Wait for Agora to confirm running or failure (timeout after 15s)
      return await _rtmpCompleter!.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          _rtmpCompleter = null;
          return false;
        },
      );
    } catch (e) {
      _rtmpCompleter = null;
      return false;
    }
  }

  Future<void> leaveChannel() async {
    await _engine?.leaveChannel();
  }

  Future<void> dispose() async {
    await _engine?.release();
    _engine = null;
  }
}
