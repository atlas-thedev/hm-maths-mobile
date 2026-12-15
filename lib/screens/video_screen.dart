import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../core/app_state.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Plays a recording with the phone's own video player (ExoPlayer / AVPlayer), no web view.
///
/// Same rules as the website's locked player: the YouTube id comes from `/api/video/<lesson>` only for
/// students allowed to watch, every open is logged there, and a moving watermark shows the student's
/// mobile number and NIC.
class VideoScreen extends StatefulWidget {
  const VideoScreen({super.key, required this.lesson});
  final Lesson lesson;

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  VideoPlayerController? _ctrl;
  final _yt = YoutubeExplode();
  String? _error;
  String? _videoId;
  bool _controlsVisible = true;
  bool _fullscreen = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => _error = null);
    final app = context.appRead;
    try {
      final id = await app.api.videoId(widget.lesson.id);
      _videoId = id;
      final url = await _streamUrl(id);
      final ctrl = VideoPlayerController.networkUrl(url, videoPlayerOptions: VideoPlayerOptions(allowBackgroundPlayback: false));
      await ctrl.initialize();
      ctrl.addListener(() {
        if (mounted) setState(() {});
      });
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() => _ctrl = ctrl);
      await ctrl.play();
      _scheduleHide();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.isRateLimited ? app.t('videoLimit') : friendlyError(context, e));
    } catch (_) {
      if (mounted) setState(() => _error = app.t('videoError'));
    }
  }

  /// A progressive (audio + video in one file) stream. Different YouTube clients are tried in turn,
  /// because YouTube sometimes hides these streams from one client but not another.
  Future<Uri> _streamUrl(String id) async {
    final attempts = <List<YoutubeApiClient>?>[
      null,
      [YoutubeApiClient.androidVr],
      [YoutubeApiClient.tv],
      [YoutubeApiClient.mweb],
    ];
    Object? last;
    for (final clients in attempts) {
      try {
        final manifest = await _yt.videos.streamsClient.getManifest(id, ytClients: clients);
        if (manifest.muxed.isNotEmpty) return manifest.muxed.withHighestBitrate().url;
      } catch (e) {
        last = e;
      }
    }
    throw last ?? StateError('no stream');
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && (_ctrl?.value.isPlaying ?? false)) setState(() => _controlsVisible = false);
    });
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHide();
  }

  Future<void> _toggleFullscreen() async {
    _fullscreen = !_fullscreen;
    if (_fullscreen) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    } else {
      await _exitFullscreen();
    }
    if (mounted) setState(() {});
  }

  Future<void> _exitFullscreen() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  void _seek(int seconds) {
    final c = _ctrl;
    if (c == null) return;
    final target = c.value.position + Duration(seconds: seconds);
    c.seekTo(target < Duration.zero ? Duration.zero : (target > c.value.duration ? c.value.duration : target));
    HapticFeedback.selectionClick();
    _scheduleHide();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _ctrl?.dispose();
    _yt.close();
    if (_fullscreen) _exitFullscreen();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final player = AspectRatio(
      aspectRatio: _ctrl?.value.isInitialized == true ? _ctrl!.value.aspectRatio : 16 / 9,
      child: Container(color: Colors.black, child: _buildPlayer(app)),
    );

    if (_fullscreen) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _toggleFullscreen();
        },
        child: Scaffold(backgroundColor: Colors.black, body: Center(child: player)),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(app.t('recording'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(18, 4, 18, 30), children: [
        ClipRRect(borderRadius: BorderRadius.circular(16), child: player),
        const SizedBox(height: 18),
        Text(widget.lesson.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20)),
        if ((widget.lesson.classTitle ?? '').isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(widget.lesson.classTitle!, style: const TextStyle(color: HM.muted, fontSize: 16))),
        if ((widget.lesson.description ?? '').isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 14), child: Text(widget.lesson.description!, style: const TextStyle(fontSize: 16))),
      ]),
    );
  }

  Widget _buildPlayer(AppState app) {
    if (_error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white70, size: 40),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
              FilledButton.icon(onPressed: _start, icon: const Icon(Icons.refresh_rounded), label: Text(app.t('retry'))),
              if (AppConfig.allowYoutubeFallback && _videoId != null)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => launchUrl(Uri.parse('https://youtu.be/$_videoId'), mode: LaunchMode.externalApplication),
                  child: Text(app.t('openInYoutube')),
                ),
            ]),
          ]),
        ),
      );
    }
    final c = _ctrl;
    if (c == null || !c.value.isInitialized) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const LoadingDots(color: Colors.white),
          const SizedBox(height: 14),
          Text(app.t('videoLoading'), style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
        ]),
      );
    }
    final p = app.profile;
    final mark = [p?.mobile, p?.nic].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    return GestureDetector(
      onTap: _toggleControls,
      onDoubleTapDown: (d) {
        final box = context.size;
        if (box == null) return;
        _seek(d.localPosition.dx < box.width / 2 ? -10 : 10);
      },
      child: Stack(fit: StackFit.expand, children: [
        Center(child: AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c))),
        if (mark.isNotEmpty) _Watermark(text: mark),
        AnimatedOpacity(
          opacity: _controlsVisible ? 1 : 0,
          duration: const Duration(milliseconds: 250),
          child: IgnorePointer(ignoring: !_controlsVisible, child: _controls(c)),
        ),
      ]),
    );
  }

  Widget _controls(VideoPlayerController c) {
    String fmt(Duration d) {
      final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
      return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}' : '$m:${s.toString().padLeft(2, '0')}';
    }

    Widget round(IconData icon, VoidCallback onTap, {double size = 56}) => Pressable(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.35), shape: BoxShape.circle, border: Border.all(color: Colors.white24)),
            child: Icon(icon, color: Colors.white, size: size * 0.55),
          ),
        );

    return Container(
      color: Colors.black38,
      child: Column(children: [
        const Spacer(),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          round(Icons.replay_10_rounded, () => _seek(-10)),
          const SizedBox(width: 24),
          round(c.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, () {
            c.value.isPlaying ? c.pause() : c.play();
            _scheduleHide();
          }, size: 76),
          const SizedBox(width: 24),
          round(Icons.forward_10_rounded, () => _seek(10)),
        ]),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 6, 6),
          child: Row(children: [
            Text(fmt(c.value.position), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: HM.primary,
                  inactiveTrackColor: Colors.white30,
                  thumbColor: Colors.white,
                  trackHeight: 5,
                ),
                child: Slider(
                  value: c.value.position.inMilliseconds.clamp(0, math.max(1, c.value.duration.inMilliseconds)).toDouble(),
                  max: math.max(1, c.value.duration.inMilliseconds).toDouble(),
                  onChanged: (v) {
                    c.seekTo(Duration(milliseconds: v.round()));
                    _scheduleHide();
                  },
                ),
              ),
            ),
            Text(fmt(c.value.duration), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            IconButton(
              onPressed: _toggleFullscreen,
              icon: Icon(_fullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded, color: Colors.white, size: 30),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Mobile number + NIC drifting slowly across the picture, like on the website.
class _Watermark extends StatelessWidget {
  const _Watermark({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(builder: (context, box) {
        return Text(text, style: TextStyle(color: Colors.white.withValues(alpha: 0.28), fontSize: 13, fontWeight: FontWeight.w800))
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .move(
              begin: Offset(box.maxWidth * 0.05, box.maxHeight * 0.1),
              end: Offset(box.maxWidth * 0.55, box.maxHeight * 0.75),
              duration: 17.seconds,
              curve: Curves.easeInOut,
            );
      }),
    );
  }
}
