import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/live_models.dart';
import '../providers/live_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _platformController;
  late final TextEditingController _urlController;
  late final TextEditingController _streamKeyController;

  @override
  void initState() {
    super.initState();
    final state = ref.read(liveStreamProvider);
    _platformController = TextEditingController(
      text: state.rtmpConfig?.platformName ?? '',
    );
    _urlController = TextEditingController(
      text: state.rtmpConfig?.rtmpUrl ?? '',
    );
    _streamKeyController = TextEditingController(
      text: state.rtmpConfig?.streamKey ?? '',
    );
  }

  @override
  void dispose() {
    _platformController.dispose();
    _urlController.dispose();
    _streamKeyController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final config = RtmpConfig(
      platformName: _platformController.text.trim(),
      rtmpUrl: _urlController.text.trim(),
      streamKey: _streamKeyController.text.trim(),
    );

    ref.read(liveStreamProvider.notifier).saveRtmpConfig(config);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('RTMP configuration saved.')));
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(liveStreamProvider).rtmpConfig;

    return Scaffold(
      appBar: AppBar(title: const Text('RTMP Settings')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Configure where the host stream should be pushed.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _platformController,
                  decoration: const InputDecoration(
                    labelText: 'Platform Name',
                    hintText: 'YouTube Live',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Enter a platform name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _urlController,
                  decoration: const InputDecoration(
                    labelText: 'RTMP URL',
                    hintText: 'rtmp://a.rtmp.youtube.com/live2',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (text.isEmpty) {
                      return 'Enter an RTMP URL';
                    }
                    if (!text.startsWith('rtmp://') &&
                        !text.startsWith('rtmps://')) {
                      return 'URL must start with rtmp:// or rtmps://';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _streamKeyController,
                  decoration: const InputDecoration(
                    labelText: 'Stream Key',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Enter a stream key';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _save,
                    child: const Text('Save Configuration'),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      config == null
                          ? 'No RTMP config saved yet.'
                          : 'Current target: ${config.platformName}\nPush URL: ${config.fullPushUrl}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
