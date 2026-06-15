enum LiveStatus {
  idle,
  joining,
  liveStarted,
  crossLiveConnecting,
  crossLiveConnected,
  crossLiveFailed,
  liveEnded,
  error,
}

enum UserRole { host, audience }

class RtmpConfig {
  const RtmpConfig({
    required this.platformName,
    required this.rtmpUrl,
    required this.streamKey,
  });

  final String platformName;
  final String rtmpUrl;
  final String streamKey;

  bool get isValidUrl {
    return rtmpUrl.startsWith('rtmp://') || rtmpUrl.startsWith('rtmps://');
  }

  bool get hasValidKey => streamKey.trim().isNotEmpty;

  bool get isValid =>
      platformName.trim().isNotEmpty && isValidUrl && hasValidKey;

  String get fullPushUrl => '${rtmpUrl.trim()}/${streamKey.trim()}';

  RtmpConfig copyWith({
    String? platformName,
    String? rtmpUrl,
    String? streamKey,
  }) {
    return RtmpConfig(
      platformName: platformName ?? this.platformName,
      rtmpUrl: rtmpUrl ?? this.rtmpUrl,
      streamKey: streamKey ?? this.streamKey,
    );
  }
}

class LiveState {
  const LiveState({
    required this.status,
    this.role,
    required this.isInChannel,
    required this.isCrossLiveActive,
    required this.remoteUserJoined,
    this.remoteUid,
    this.errorMessage,
    this.rtmpConfig,
    required this.audienceJoinCount,
    this.permissionsBlocked = false,
  });

  final LiveStatus status;
  final UserRole? role;
  final bool isInChannel;
  final bool isCrossLiveActive;
  final bool remoteUserJoined;
  final int? remoteUid;
  final String? errorMessage;
  final RtmpConfig? rtmpConfig;
  final int audienceJoinCount;
  final bool permissionsBlocked;

  factory LiveState.initial() {
    return const LiveState(
      status: LiveStatus.idle,
      isInChannel: false,
      isCrossLiveActive: false,
      remoteUserJoined: false,
      audienceJoinCount: 0,
    );
  }

  LiveState copyWith({
    LiveStatus? status,
    UserRole? role,
    bool clearRole = false,
    bool? isInChannel,
    bool? isCrossLiveActive,
    bool? remoteUserJoined,
    int? remoteUid,
    bool clearRemoteUid = false,
    String? errorMessage,
    bool clearError = false,
    RtmpConfig? rtmpConfig,
    int? audienceJoinCount,
    bool? permissionsBlocked,
  }) {
    return LiveState(
      status: status ?? this.status,
      role: clearRole ? null : (role ?? this.role),
      isInChannel: isInChannel ?? this.isInChannel,
      isCrossLiveActive: isCrossLiveActive ?? this.isCrossLiveActive,
      remoteUserJoined: remoteUserJoined ?? this.remoteUserJoined,
      remoteUid: clearRemoteUid ? null : (remoteUid ?? this.remoteUid),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      rtmpConfig: rtmpConfig ?? this.rtmpConfig,
      audienceJoinCount: audienceJoinCount ?? this.audienceJoinCount,
      permissionsBlocked: permissionsBlocked ?? this.permissionsBlocked,
    );
  }
}
