import 'dart:async';
import 'dart:developer' as dev;

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/live_models.dart';

void _log(String msg) {
  if (kDebugMode) dev.log(msg, name: 'AgoraService');
}

typedef AgoraCallback = void Function();
typedef AgoraUidCallback = void Function(int uid);
typedef AgoraErrorCallback = void Function(String message, [bool permanentlyDenied]);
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
    _log('initialize: requesting permissions');
    final camera = await Permission.camera.request();
    final mic = await Permission.microphone.request();
    _log('initialize: camera=${camera.name} mic=${mic.name}');

    if (!camera.isGranted || !mic.isGranted) {
      final isPermanent = camera.isPermanentlyDenied || mic.isPermanentlyDenied;
      _log('initialize: permissions denied (permanent=$isPermanent)');
      onError?.call(
        isPermanent
            ? 'Camera/microphone access blocked. Open Settings to enable.'
            : 'Camera and microphone permissions required.',
        isPermanent,
      );
      return;
    }

    final appId = dotenv.env['AGORA_APP_ID']?.trim() ?? '';
    if (appId.isEmpty) {
      _log('initialize: AGORA_APP_ID missing');
      onError?.call('AGORA_APP_ID not set in .env');
      return;
    }
    _log('initialize: appId=${appId.substring(0, 6)}… token=${dotenv.env['AGORA_TOKEN']?.isEmpty == true ? "EMPTY" : "SET"} channel=${dotenv.env['AGORA_CHANNEL_NAME']}');

    _engine = createAgoraRtcEngine();
    await _engine!.initialize(RtcEngineContext(appId: appId));
    _log('initialize: engine ready');

    _engine!.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          _localUid = connection.localUid ?? 0;
          _log('onJoinChannelSuccess: uid=$_localUid channel=${connection.channelId} elapsed=${elapsed}ms');
          onJoinSuccess?.call();
        },
        onLeaveChannel: (connection, stats) {
          _log('onLeaveChannel: channel=${connection.channelId}');
          onLeaveChannel?.call();
        },
        onUserJoined: (connection, uid, elapsed) {
          _log('onUserJoined: uid=$uid');
          onUserJoined?.call(uid);
        },
        onUserOffline: (connection, uid, reason) {
          _log('onUserOffline: uid=$uid reason=${reason.name}');
          onUserLeft?.call(uid);
        },
        onError: (err, msg) {
          _log('onError: code=${err.name} msg=$msg');
          onError?.call(msg);
        },
        onRtmpStreamingStateChanged: (url, state, reason) {
          _log('onRtmpStreamingStateChanged: state=${state.name} reason=${reason.name} url=$url');
          final running =
              state == RtmpStreamPublishState.rtmpStreamPublishStateRunning;
          final failed =
              state == RtmpStreamPublishState.rtmpStreamPublishStateFailure;

          if (_rtmpCompleter != null && !_rtmpCompleter!.isCompleted) {
            if (running || failed) {
              _rtmpCompleter!.complete(running);
              _rtmpCompleter = null;
            }
          }

          onRtmpStateChanged?.call(state);
        },
      ),
    );

    await _engine!.enableVideo();
    await _engine!.setChannelProfile(
      ChannelProfileType.channelProfileLiveBroadcasting,
    );
    _log('initialize: done');
  }

  Future<void> joinAsHost() async {
    final token = dotenv.env['AGORA_TOKEN']?.trim() ?? '';
    final channelId = dotenv.env['AGORA_CHANNEL_NAME']?.trim() ?? 'test_live';
    _log('joinAsHost: channel=$channelId token=${token.isEmpty ? "EMPTY" : "SET"}');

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
    _log('joinAsAudience: channel=$channelId token=${token.isEmpty ? "EMPTY" : "SET"}');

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
    _log('startCrossLivePush: url=${config.fullPushUrl} valid=${config.isValid}');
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
      _log('startCrossLivePush: calling startRtmpStreamWithTranscoding');

      await _engine!.startRtmpStreamWithTranscoding(
        url: config.fullPushUrl,
        transcoding: transcoding,
      );

      final result = await _rtmpCompleter!.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          _log('startCrossLivePush: timed out after 15s');
          _rtmpCompleter = null;
          return false;
        },
      );
      _log('startCrossLivePush: result=$result');
      return result;
    } catch (e) {
      _log('startCrossLivePush: exception=$e');
      _rtmpCompleter = null;
      return false;
    }
  }

  Future<void> leaveChannel() async {
    _log('leaveChannel');
    await _engine?.leaveChannel();
  }

  Future<void> dispose() async {
    _log('dispose');
    await _engine?.release();
    _engine = null;
  }
}
