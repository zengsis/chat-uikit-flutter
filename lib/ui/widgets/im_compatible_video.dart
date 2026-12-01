import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_vlc_player/flutter_vlc_player.dart';
import '../utils/logger.dart';
import '../utils/media_message_metadata.dart';

VlcPlayerController createCompatibleVideoController(String source) {
  final options = VlcPlayerOptions(advanced: VlcAdvancedOptions(['--quiet']));
  return MediaMessageMetadata.remoteUrl(source) != null
      ? VlcPlayerController.network(source,
          hwAcc: HwAcc.disabled,
          autoPlay: false,
          allowBackgroundPlayback: false,
          options: options)
      : VlcPlayerController.file(File(source),
          hwAcc: HwAcc.disabled,
          autoPlay: false,
          allowBackgroundPlayback: false,
          options: options);
}

/// VLC 播放结束后会发送 stopped 并将位置清零，重播必须重置原生播放状态。
Future<void> toggleCompatibleVideo(VlcPlayerController player) async {
  final state = player.value;
  if (state.isPlaying) {
    await player.pause();
    return;
  }
  if (state.isEnded ||
      state.playingState == PlayingState.stopped ||
      (state.duration > Duration.zero && state.position >= state.duration)) {
    await player.stop();
  }
  await player.play();
}

/// 仅在 Android 系统解码失败后复用 VLC 软件解码，不修改或转码原文件。
class IMCompatibleVideo extends StatefulWidget {
  const IMCompatibleVideo(
      {super.key,
      required this.source,
      required this.onError,
      required this.onSave,
      required this.saving});
  final String source;
  final VoidCallback onError;
  final Future<void> Function() onSave;
  final bool saving;
  @override
  State<IMCompatibleVideo> createState() => _IMCompatibleVideoState();
}

class _IMCompatibleVideoState extends State<IMCompatibleVideo>
    with WidgetsBindingObserver {
  late final VlcPlayerController _player;
  Timer? _watchdog, _controlTimeout;
  bool? _requestedPlaying;
  bool _failed = false, _reportedReady = false, _changingPlayback = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _player = createCompatibleVideoController(widget.source);
    _player.addListener(_changed);
    _watchdog = Timer(const Duration(seconds: 20), () {
      if (!_reportedReady) _fail();
    });
  }

  void _changed() {
    if (!mounted || _failed) return;
    if (_player.value.hasError) {
      _fail();
      return;
    }
    if (!_reportedReady &&
        _player.value.isInitialized &&
        _player.value.size.width > 0 &&
        _player.value.size.height > 0 &&
        _player.value.duration > Duration.zero &&
        _player.value.playingState == PlayingState.paused) {
      _reportedReady = true;
      _watchdog?.cancel();
      outputLogger.i('scope=im.media event=compatible_playback_ready');
    }
    if (_requestedPlaying != null &&
        _player.value.isPlaying == _requestedPlaying) {
      _requestedPlaying = null;
      _changingPlayback = false;
      _controlTimeout?.cancel();
    }
    setState(() {});
  }

  void _fail() {
    if (!mounted || _failed) return;
    _failed = true;
    outputLogger.i('scope=im.media event=compatible_playback_failed');
    // 控制器通知可能发生在原生视图构建期间，延后交给父组件移除播放器。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onError();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _act(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      _fail();
    }
  }

  Future<void> _playPause() async {
    if (_changingPlayback) return;
    _requestedPlaying = !_player.value.isPlaying;
    setState(() => _changingPlayback = true);
    // 指令已发送不代表原生已切换状态；等待回声，避免连点反复重置播放。
    _controlTimeout = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      _requestedPlaying = null;
      setState(() => _changingPlayback = false);
    });
    await _act(() => toggleCompatibleVideo(_player));
    if (mounted) _changed();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_player.value.isInitialized) return;
    if (state != AppLifecycleState.resumed) {
      unawaited(_act(_player.pause));
    } else if (!_reportedReady) {
      unawaited(_act(_player.play));
    }
  }

  String _time(Duration value) =>
      MediaMessageMetadata.formatDuration(value.inMilliseconds / 1000);

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(
            child: Stack(alignment: Alignment.center, children: [
          Center(
              child: Opacity(
                  opacity: _reportedReady ? 1 : 0,
                  child: VlcPlayer(
                      controller: _player,
                      aspectRatio: _player.value.aspectRatio,
                      placeholder: const SizedBox.shrink()))),
          if (!_reportedReady)
            const CircularProgressIndicator(color: Color(0xFF2176F6)),
        ])),
        _controls(),
      ]);

  Widget _controls() {
    final state = _player.value;
    final total = state.duration.inMilliseconds.toDouble();
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Slider(
              activeColor: const Color(0xFF2176F6),
              inactiveColor: Colors.white24,
              min: 0,
              max: total > 0 ? total : 1,
              value: state.position.inMilliseconds
                  .toDouble()
                  .clamp(0, total > 0 ? total : 1),
              onChanged: total <= 0
                  ? null
                  : (value) => unawaited(_act(() =>
                      _player.seekTo(Duration(milliseconds: value.round()))))),
          Row(children: [
            IconButton(
                color: Colors.white,
                icon: Icon(state.isPlaying ? Icons.pause : Icons.play_arrow),
                onPressed: !_reportedReady || _changingPlayback
                    ? null
                    : () => unawaited(_playPause())),
            Expanded(
                child: Text(
                    _reportedReady
                        ? _reportedReady
                            ? '${_time(state.position)} / ${_time(state.duration)}'
                            : '--:-- / --:--'
                        : '--:-- / --:--',
                    style: const TextStyle(color: Colors.white, fontSize: 12))),
            IconButton(
                color: Colors.white,
                icon:
                    Icon(state.volume > 0 ? Icons.volume_up : Icons.volume_off),
                onPressed: !state.isInitialized
                    ? null
                    : () => unawaited(_act(
                        () => _player.setVolume(state.volume > 0 ? 0 : 100)))),
            widget.saving
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : IconButton(
                    color: Colors.white,
                    icon: const Icon(Icons.download),
                    onPressed: () => unawaited(widget.onSave())),
          ]),
        ]));
  }

  @override
  void dispose() {
    _watchdog?.cancel();
    _controlTimeout?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _player.removeListener(_changed);
    if (_player.isReadyToInitialize == true) {
      unawaited(_player.dispose().catchError((Object _) {
        outputLogger.i('scope=im.media event=compatible_player_dispose_failed');
      }));
    }
    super.dispose();
  }
}
