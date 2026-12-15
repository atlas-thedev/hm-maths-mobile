import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../core/app_state.dart';
import '../core/theme.dart';

/// Shrinks a touch when pressed and eases back. Gives taps a quick, tactile feel.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.97, this.haptic = true});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap == null) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: widget.onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapCancel: () => _set(false),
        onTapUp: (_) => _set(false),
        onTap: widget.onTap == null
            ? null
            : () {
                if (widget.haptic) HapticFeedback.selectionClick();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: Duration(milliseconds: _down ? 90 : 220),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: _down ? 0.9 : 1,
            duration: const Duration(milliseconds: 120),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Full-width button: filled (default) or outlined.
class AppButton extends StatelessWidget {
  const AppButton({super.key, required this.label, this.onTap, this.icon, this.color = HM.primary, this.loading = false, this.outlined = false});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final bool loading;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    final fg = outlined ? color : Colors.white;
    return Pressable(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 54,
        decoration: BoxDecoration(
          color: outlined ? Colors.white : (enabled || loading ? color : color.withValues(alpha: 0.4)),
          borderRadius: BorderRadius.circular(14),
          border: outlined ? Border.all(color: HM.line, width: 1.2) : null,
          boxShadow: outlined || !enabled ? null : HM.glow(color),
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: loading
              ? SizedBox(key: const ValueKey('l'), width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
              : Row(
                  key: const ValueKey('t'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[Icon(icon, color: fg, size: 20), const SizedBox(width: 8)],
                    Flexible(
                      child: Text(label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: fg, fontSize: 15.5, fontWeight: FontWeight.w600, letterSpacing: -0.1)),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// White surface with a hairline border and a light shadow.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color = Colors.white, this.onTap, this.border});
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final VoidCallback? onTap;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(HM.radius),
        boxShadow: HM.softShadow(),
        border: Border.all(color: border ?? HM.line, width: border == null ? 1 : 1.6),
      ),
      // Own transparent Material so list tiles and ink ripples inside the card show up.
      child: Material(type: MaterialType.transparency, child: child),
    );
    return onTap == null ? card : Pressable(onTap: onTap, scale: 0.985, child: card);
  }
}

/// Tinted rounded square holding an icon, used as a leading visual in lists and tiles.
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, required this.color, this.size = 46});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(size * 0.3)),
      alignment: Alignment.center,
      child: Icon(icon, color: color, size: size * 0.48),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = HM.primary, this.icon});
  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
        Flexible(
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
        ),
      ]),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 24, 2, 10),
      child: Row(children: [
        Expanded(child: Text(text, style: Theme.of(context).textTheme.titleLarge)),
        if (action != null)
          Pressable(
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(action!, style: const TextStyle(color: HM.primary, fontWeight: FontWeight.w600, fontSize: 14)),
                const Icon(Icons.chevron_right_rounded, color: HM.primary, size: 18),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// Icon in a soft circle and a short line, for empty lists.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 24),
      child: Column(children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(color: HM.primaryMist, shape: BoxShape.circle),
          child: Icon(icon, size: 32, color: HM.primary),
        ).animate().scale(begin: const Offset(0.85, 0.85), duration: 400.ms, curve: Curves.easeOutBack),
        const SizedBox(height: 14),
        Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: HM.muted, fontWeight: FontWeight.w500)),
      ]),
    ).animate().fadeIn(duration: 300.ms);
  }
}

/// Three dots that pulse in turn.
class LoadingDots extends StatelessWidget {
  const LoadingDots({super.key, this.color = HM.primary});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        3,
        (i) => Container(
          width: 9,
          height: 9,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        )
            .animate(onPlay: (c) => c.repeat())
            .fadeIn(begin: 0.25, delay: (i * 160).ms, duration: 360.ms)
            .scaleXY(begin: 0.7, end: 1, duration: 360.ms, curve: Curves.easeOut)
            .then()
            .fadeOut(duration: 360.ms, curve: Curves.easeIn)
            .then(delay: 200.ms),
      ),
    );
  }
}

/// Error message with a retry button.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final offline = error is ApiException && (error as ApiException).offline;
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(color: (offline ? HM.warning : HM.danger).withValues(alpha: 0.1), shape: BoxShape.circle),
          child: Icon(offline ? Icons.wifi_off_rounded : Icons.error_outline_rounded, size: 32, color: offline ? HM.warning : HM.danger),
        ),
        const SizedBox(height: 14),
        Text(friendlyError(context, error), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: HM.ink)),
        if (onRetry != null) ...[
          const SizedBox(height: 18),
          SizedBox(width: 200, child: AppButton(label: context.t('retry'), icon: Icons.refresh_rounded, outlined: true, onTap: onRetry)),
        ],
      ]),
    ).animate().fadeIn(duration: 260.ms).slideY(begin: 0.04, end: 0, curve: Curves.easeOutCubic);
  }
}

/// Loads data once, shows a loader while waiting, an error with retry, and supports pull-to-refresh.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  late Future<T> _future = widget.load();

  Future<void> _reload() async {
    final f = widget.load();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        Widget child;
        if (snap.hasError) {
          child = Center(key: const ValueKey('e'), child: SingleChildScrollView(child: ErrorView(error: snap.error!, onRetry: _reload)));
        } else if (!snap.hasData && snap.connectionState != ConnectionState.done) {
          child = const Center(key: ValueKey('l'), child: LoadingDots());
        } else {
          child = KeyedSubtree(key: const ValueKey('d'), child: widget.builder(context, snap.data as T, _reload));
        }
        return AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: child);
      },
    );
  }
}

/// Fades and lifts children in one after another.
extension Stagger on List<Widget> {
  List<Widget> staggered({int startMs = 0, int stepMs = 45}) => [
        for (var i = 0; i < length; i++)
          this[i]
              .animate()
              .fadeIn(delay: (startMs + i * stepMs).ms, duration: 320.ms)
              .slideY(begin: 0.06, end: 0, delay: (startMs + i * stepMs).ms, duration: 380.ms, curve: Curves.easeOutCubic),
      ];
}

void showToast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

String friendlyError(BuildContext context, Object e) {
  if (e is ApiException) {
    if (e.offline) return context.t('offline');
    if (e.isUnauthorized) return context.t('sessionExpired');
    if (e.isRateLimited) return context.t('videoLimit');
    if (e.message.isNotEmpty && !e.message.startsWith('HTTP')) return e.message;
  }
  return context.t('somethingWrong');
}

/// Two soft blue glows drifting slowly behind a hero area.
class GlowBackdrop extends StatelessWidget {
  const GlowBackdrop({super.key, this.dark = false});
  final bool dark;

  @override
  Widget build(BuildContext context) {
    Widget blob(Color c, double size) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [c, c.withValues(alpha: 0)])),
        );
    final a = dark ? Colors.white.withValues(alpha: 0.22) : HM.primary.withValues(alpha: 0.22);
    final b = dark ? const Color(0xFF93C5FD).withValues(alpha: 0.30) : const Color(0xFF60A5FA).withValues(alpha: 0.20);
    return IgnorePointer(
      child: Stack(clipBehavior: Clip.hardEdge, children: [
        Positioned(
          top: -120,
          left: -80,
          child: blob(a, 340).animate(onPlay: (c) => c.repeat(reverse: true)).move(begin: Offset.zero, end: const Offset(40, 30), duration: 6.seconds, curve: Curves.easeInOut),
        ),
        Positioned(
          top: -60,
          right: -120,
          child: blob(b, 300).animate(onPlay: (c) => c.repeat(reverse: true)).move(begin: Offset.zero, end: const Offset(-30, 40), duration: 7.seconds, curve: Curves.easeInOut),
        ),
      ]),
    );
  }
}
