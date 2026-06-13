class RtmpConfig {
  final String platformName;
  final String rtmpUrl;
  final String streamKey;

  const RtmpConfig({
    required this.platformName,
    required this.rtmpUrl,
    required this.streamKey,
  });

  bool get isValid =>
      platformName.trim().isNotEmpty &&
      (rtmpUrl.startsWith('rtmp://') || rtmpUrl.startsWith('rtmps://')) &&
      streamKey.trim().length > 3;

  RtmpConfig copyWith({String? platformName, String? rtmpUrl, String? streamKey}) =>
      RtmpConfig(
        platformName: platformName ?? this.platformName,
        rtmpUrl: rtmpUrl ?? this.rtmpUrl,
        streamKey: streamKey ?? this.streamKey,
      );

  Map<String, String> toMap() => {
        'platformName': platformName,
        'rtmpUrl': rtmpUrl,
        'streamKey': streamKey,
      };

  factory RtmpConfig.fromMap(Map<String, String> map) => RtmpConfig(
        platformName: map['platformName'] ?? '',
        rtmpUrl: map['rtmpUrl'] ?? '',
        streamKey: map['streamKey'] ?? '',
      );
}
