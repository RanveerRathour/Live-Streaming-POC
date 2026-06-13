import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/rtmp_config.dart';

class RtmpConfigNotifier extends AsyncNotifier<RtmpConfig> {
  static const _kPlatformName = 'rtmp_platform_name';
  static const _kRtmpUrl = 'rtmp_url';
  static const _kStreamKey = 'rtmp_stream_key';

  @override
  Future<RtmpConfig> build() async {
    final prefs = await SharedPreferences.getInstance();
    return RtmpConfig(
      platformName: prefs.getString(_kPlatformName) ?? '',
      rtmpUrl: prefs.getString(_kRtmpUrl) ?? '',
      streamKey: prefs.getString(_kStreamKey) ?? '',
    );
  }

  Future<void> save(RtmpConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPlatformName, config.platformName);
    await prefs.setString(_kRtmpUrl, config.rtmpUrl);
    await prefs.setString(_kStreamKey, config.streamKey);
    state = AsyncData(config);
  }
}

final rtmpConfigProvider =
    AsyncNotifierProvider<RtmpConfigNotifier, RtmpConfig>(
      RtmpConfigNotifier.new,
    );
