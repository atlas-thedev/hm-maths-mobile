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

/// Full-width pill button. Filled blue by default; [light] gives the white pill, [outlined] a quiet one.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onTap,
    this.icon,
    this.color = HM.primary,
    this.loading = false,
    this.outlined = false,
    this.light = false,
  });
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final bool loading;
  final bool outlined;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    final Color fg = light ? HM.paperInk : (outlined ? (color == HM.primary ? HM.ink : color) : (color == HM.lime ? HM.onLime : Colors.white));
    final Color bg = light ? Colors.white : (outlined ? Colors.transparent : color);
    return Pressable(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled || loading ? 1 : 0.45,
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(40),
            border: outlined ? Border.all(color: HM.line, width: 1.4) : null,
            boxShadow: null,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 20),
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
                            style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -0.2)),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Dark rounded surface.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.color = HM.surface, this.onTap, this.border, this.radius = HM.radius});
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final VoidCallback? onTap;
  final Color? border;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: border == null ? null : Border.all(color: border!, width: 1.6),
      ),
      // Own transparent Material so list tiles and ink ripples inside the card show up.
      child: Material(type: MaterialType.transparency, child: child),
    );
    return onTap == null ? card : Pressable(onTap: onTap, scale: 0.98, child: card);
  }
}

/// Tinted circle holding an icon, used as a leading visual in lists and tiles.
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, required this.color, this.size = 48, this.solid = false});
  final IconData icon;
  final Color color;
  final double size;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final onSolid = color == HM.lime || color == Colors.white ? HM.onLime : Colors.white;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: solid ? color : color.withValues(alpha: 0.16), shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Icon(icon, color: solid ? onSolid : color, size: size * 0.46),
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
    final fg = color == HM.primary ? const Color(0xFF8DB2FF) : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(30)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 5)],
        Flexible(
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 12)),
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
      padding: const EdgeInsets.fromLTRB(2, 28, 2, 14),
      child: Row(children: [
        Expanded(child: Text(text, style: Theme.of(context).textTheme.headlineSmall)),
        if (action != null)
          Pressable(
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Text(action!, style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500, fontSize: 14.5)),
            ),
          ),
      ]),
    );
  }
}

/// Round icon button on a dark (or light) circle, with an optional count badge.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, this.onTap, this.badge = 0, this.light = false, this.size = 52});
  final IconData icon;
  final VoidCallback? onTap;
  final int badge;
  final bool light;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: light ? const Color(0xFFE6E6E9) : HM.surface2, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Icon(icon, color: light ? HM.paperInk : HM.ink, size: size * 0.42),
          ),
          if (badge > 0)
            Positioned(
              right: 1,
              top: 1,
              child: Container(
                constraints: const BoxConstraints(minWidth: 19),
                height: 19,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(color: HM.lime, borderRadius: BorderRadius.circular(12), border: Border.all(color: HM.bg, width: 2)),
                alignment: Alignment.center,
                child: Text(badge > 9 ? '9+' : '$badge', style: const TextStyle(color: HM.onLime, fontSize: 10, fontWeight: FontWeight.w800)),
              ).animate().scale(duration: 300.ms, curve: Curves.easeOutBack),
            ),
        ]),
      ),
    );
  }
}

/// A row of pill chips. The selected one turns lime.
class ChipBar extends StatelessWidget {
  const ChipBar({super.key, required this.labels, required this.selected, required this.onSelect, this.padding = EdgeInsets.zero});
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: labels.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final on = i == selected;
          return Pressable(
            onTap: () => onSelect(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: on ? HM.lime : HM.surface, borderRadius: BorderRadius.circular(30)),
              child: Text(labels[i],
                  style: TextStyle(color: on ? HM.onLime : HM.ink, fontWeight: on ? FontWeight.w600 : FontWeight.w500, fontSize: 15)),
            ),
          );
        },
      ),
    );
  }
}

/// Thick rounded progress line that grows in.
class ProgressLine extends StatelessWidget {
  const ProgressLine({super.key, required this.value, this.color = Colors.white, this.track = HM.surface2, this.height = 7});
  final double value;
  final Color color;
  final Color track;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(children: [
          Positioned.fill(child: ColoredBox(color: track)),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.clamp(0, 1)),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => FractionallySizedBox(
              widthFactor: v,
              child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height))),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Overlapping initials in circles, ending with a "+N" circle.
class AvatarStack extends StatelessWidget {
  const AvatarStack({super.key, required this.initials, this.more = 0, this.size = 40});
  final List<String> initials;
  final int more;
  final double size;

  static const _tones = [Color(0xFFFDE68A), Color(0xFFBFDBFE), Color(0xFFFBCFE8), Color(0xFFBBF7D0)];

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      for (var i = 0; i < initials.length; i++)
        _circle(Text(initials[i], style: TextStyle(color: HM.paperInk, fontWeight: FontWeight.w700, fontSize: size * 0.34)), _tones[i % _tones.length]),
      if (more > 0) _circle(Text('+$more', style: TextStyle(color: HM.paperInk, fontWeight: FontWeight.w700, fontSize: size * 0.34)), Colors.white),
    ];
    return SizedBox(
      height: size,
      width: size + (items.length - 1) * size * 0.68,
      child: Stack(children: [
        for (var i = 0; i < items.length; i++) Positioned(left: i * size * 0.68, child: items[i]),
      ]),
    );
  }

  Widget _circle(Widget child, Color c) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: HM.primary, width: 2.5)),
        alignment: Alignment.center,
        child: child,
      );
}

/// HM Maths' own hero illustration: floating maths tiles that drift gently.
class MathArt extends StatelessWidget {
  const MathArt({super.key, this.size = 150, this.symbols = const ['∫', 'Σ', 'π', '√x']});
  final double size;
  final List<String> symbols;

  @override
  Widget build(BuildContext context) {
    Widget tile(String s, Color bg, Color fg, double w, double angle, double fs) => Transform.rotate(
          angle: angle,
          child: Container(
            width: w,
            height: w,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(w * 0.3),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: 16, offset: const Offset(0, 8))],
            ),
            alignment: Alignment.center,
            child: Text(s, style: TextStyle(color: fg, fontSize: fs, fontWeight: FontWeight.w700, height: 1)),
          ),
        );
    final u = size / 150;
    Widget drift(Widget w, int ms, Offset end) =>
        w.animate(onPlay: (c) => c.repeat(reverse: true)).move(begin: Offset.zero, end: end, duration: ms.ms, curve: Curves.easeInOut);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(clipBehavior: Clip.none, children: [
        // Orbit ring
        Positioned(
          left: 6 * u,
          top: 14 * u,
          child: Container(
            width: 132 * u,
            height: 132 * u,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 1.4)),
          ),
        ),
        Positioned(left: 112 * u, top: 18 * u, child: drift(_dot(10 * u, HM.lime), 2600, Offset(-6 * u, 8 * u))),
        Positioned(left: 4 * u, top: 104 * u, child: drift(_dot(8 * u, Colors.white), 3000, Offset(6 * u, -6 * u))),
        Positioned(left: 30 * u, top: 26 * u, child: drift(tile(symbols[0], Colors.white, HM.primary, 66 * u, -0.16, 36 * u), 3200, Offset(0, -6 * u))),
        Positioned(left: 82 * u, top: 50 * u, child: drift(tile(symbols[1], HM.lime, HM.onLime, 56 * u, 0.18, 28 * u), 2800, Offset(0, 7 * u))),
        Positioned(left: 22 * u, top: 92 * u, child: drift(tile(symbols[2], const Color(0xFF0F1F4D), Colors.white, 44 * u, 0.1, 22 * u), 3400, Offset(5 * u, 0))),
        Positioned(left: 76 * u, top: 108 * u, child: drift(tile(symbols[3], const Color(0xFF8DB2FF), HM.paperInk, 40 * u, -0.2, 15 * u), 3000, Offset(0, -5 * u))),
      ]),
    );
  }

  Widget _dot(double s, Color c) => Container(width: s, height: s, decoration: BoxDecoration(color: c, shape: BoxShape.circle));
}

/// Light top section with a rounded bottom edge, for detail screens (back button, centred title, content).
class LightHeader extends StatelessWidget {
  const LightHeader({super.key, required this.title, this.child, this.trailing});
  final String title;
  final Widget? child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      decoration: const BoxDecoration(color: HM.paper, borderRadius: BorderRadius.vertical(bottom: Radius.circular(36))),
      padding: EdgeInsets.fromLTRB(18, top + 10, 18, child == null ? 22 : 18),
      child: Column(children: [
        Row(children: [
          RoundIconButton(icon: Icons.arrow_back_ios_new_rounded, light: true, size: 50, onTap: () => Navigator.of(context).maybePop()),
          Expanded(
            child: Text(title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: HM.paperInk, fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
          ),
          trailing ?? const SizedBox(width: 50),
        ]),
        if (child != null) ...[const SizedBox(height: 18), child!],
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
          decoration: const BoxDecoration(color: HM.surface, shape: BoxShape.circle),
          child: Icon(icon, size: 32, color: HM.lime),
        ).animate().scale(begin: const Offset(0.85, 0.85), duration: 400.ms, curve: Curves.easeOutBack),
        const SizedBox(height: 14),
        Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: HM.muted, fontWeight: FontWeight.w500)),
      ]),
    ).animate().fadeIn(duration: 300.ms);
  }
}

/// Three dots that pulse in turn.
class LoadingDots extends StatelessWidget {
  const LoadingDots({super.key, this.color = HM.lime});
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
