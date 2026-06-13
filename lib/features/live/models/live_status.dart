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

extension LiveStatusLabel on LiveStatus {
  String get label {
    switch (this) {
      case LiveStatus.idle:
        return 'Idle';
      case LiveStatus.joining:
        return 'Joining...';
      case LiveStatus.liveStarted:
        return 'Live';
      case LiveStatus.crossLiveConnecting:
        return 'Connecting RTMP...';
      case LiveStatus.crossLiveConnected:
        return 'Cross-Live Connected';
      case LiveStatus.crossLiveFailed:
        return 'Cross-Live Failed';
      case LiveStatus.liveEnded:
        return 'Live Ended';
      case LiveStatus.error:
        return 'Error';
    }
  }
}
