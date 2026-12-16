import 'package:flutter/material.dart';

import 'tokens.dart';

class AppButton extends StatelessWidget {
  const AppButton({super.key, required this.label, required this.onPressed, this.loading = false, this.icon, this.outlined = false});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
            Text(label),
          ]);
    return outlined
        ? OutlinedButton(onPressed: loading ? null : onPressed, child: child)
        : FilledButton(onPressed: loading ? null : onPressed, child: child);
  }
}

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.obscure = false,
    this.keyboardType,
    this.maxLines = 1,
    this.icon,
    this.enabled = true,
    this.focusNode,
  });
  final TextEditingController controller;
  final String label;
  final bool obscure;
  final TextInputType? keyboardType;
  final int maxLines;
  final IconData? icon;
  final bool enabled;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          obscureText: obscure,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(labelText: label, prefixIcon: icon == null ? null : Icon(icon, color: context.z.inkSoft)),
        ),
      );
}

/// A rounded white card with a light shadow. Tappable when it has an onTap.
class ZCard extends StatelessWidget {
  const ZCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(16), this.color, this.border});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? border;

  @override
  Widget build(BuildContext context) => Material(
        color: color ?? context.z.surface,
        borderRadius: Z.r16,
        child: InkWell(
          borderRadius: Z.r16,
          onTap: onTap,
          child: Container(
            padding: padding,
            decoration: BoxDecoration(borderRadius: Z.r16, border: Border.all(color: border ?? context.z.line.withValues(alpha: .7))),
            child: child,
          ),
        ),
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
        child: Row(children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ]),
      );
}

/// The Zabbat mark: the letter in a rounded square.
/// A header with a gradient background and decorative circles. Sits at the top of the main screens.
class GradientHeader extends StatelessWidget {
  const GradientHeader({super.key, required this.child, this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 28)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        child: Container(
          decoration: const BoxDecoration(gradient: Z.gradient),
          child: Stack(children: [
            Positioned(top: -40, left: -30, child: _Dot(150, .08)),
            Positioned(bottom: -50, right: -20, child: _Dot(120, .07)),
            Positioned(top: 30, right: 90, child: _Dot(26, .12)),
            SafeArea(bottom: false, child: Padding(padding: padding, child: child)),
          ]),
        ),
      );
}

class _Dot extends StatelessWidget {
  const _Dot(this.d, this.a);
  final double d;
  final double a;
  @override
  Widget build(BuildContext context) => Container(width: d, height: d, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: a)));
}

class StarRow extends StatelessWidget {
  const StarRow(this.value, {super.key, this.size = 20});
  final double value;
  final double size;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          Icon(value >= i ? Icons.star_rounded : (value >= i - .5 ? Icons.star_half_rounded : Icons.star_outline_rounded), color: context.z.accent, size: size),
      ]);
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color, this.bg, this.icon});
  final String text;
  final Color? color;
  final Color? bg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final base = this.color ?? context.z.primary;
    final color = context.z.isDark ? Color.lerp(base, Colors.white, .4)! : base;
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: bg ?? color.withValues(alpha: .12), borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
          Flexible(child: Text(text, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontSize: 12.5, fontWeight: FontWeight.w700))),
        ]),
      );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle, this.action});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 88, height: 88, decoration: BoxDecoration(color: context.z.primarySoft, shape: BoxShape.circle), child: Icon(icon, size: 42, color: context.z.primary)),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
            if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(subtitle!, style: TextStyle(color: context.z.inkSoft), textAlign: TextAlign.center)),
            if (action != null) Padding(padding: const EdgeInsets.only(top: 18), child: action),
          ]),
        ),
      );
}

/// Load-failure screen: not the same as the empty screen, and it has a retry button.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'مقدرناش نحمّل البيانات',
        subtitle: message,
        action: AppButton(label: 'حاول تاني', icon: Icons.refresh_rounded, onPressed: onRetry),
      );
}

/// The trade icon inside a coloured square.
class TradeBadge extends StatelessWidget {
  const TradeBadge(this.name, {super.key, this.size = 48});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = Z.trade(name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: t.color.withValues(alpha: .14), borderRadius: BorderRadius.circular(size * .32)),
      child: Icon(t.icon, color: t.color, size: size * .55),
    );
  }
}

class TimelineStep {
  const TimelineStep(this.title, {this.subtitle, required this.done, this.current = false});
  final String title;
  final String? subtitle;
  final bool done;
  final bool current;
}

/// A vertical timeline for the request stages.
class RequestTimeline extends StatelessWidget {
  const RequestTimeline(this.steps, {super.key});
  final List<TimelineStep> steps;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < steps.length; i++)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                width: 30,
                child: Column(children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: steps[i].done ? context.z.primary : (steps[i].current ? context.z.accent : context.z.surface),
                      border: Border.all(color: steps[i].done ? context.z.primary : (steps[i].current ? context.z.accent : context.z.line), width: 2),
                    ),
                    child: steps[i].done ? const Icon(Icons.check_rounded, size: 15, color: Colors.white) : (steps[i].current ? const Icon(Icons.more_horiz_rounded, size: 15, color: Colors.white) : null),
                  ),
                  if (i < steps.length - 1) Expanded(child: Container(width: 2, color: steps[i].done ? context.z.primary : context.z.line)),
                ]),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(steps[i].title, style: TextStyle(fontWeight: steps[i].current ? FontWeight.w800 : FontWeight.w600, color: steps[i].done || steps[i].current ? context.z.ink : context.z.inkSoft)),
                    if (steps[i].subtitle != null) Text(steps[i].subtitle!, style: TextStyle(color: context.z.inkSoft, fontSize: 13)),
                  ]),
                ),
              ),
            ]),
          ),
      ]);
}

/// The light/dark switch shown in the customer account tab and the technician profile tab.
/// It takes the current value and a callback so the app owns the state and the storage.
class ThemeSwitchTile extends StatelessWidget {
  const ThemeSwitchTile({super.key, required this.dark, required this.onChanged});

  final bool dark;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => ZCard(
        child: Row(
          children: [
            Icon(dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: context.z.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('المظهر', style: TextStyle(fontWeight: FontWeight.w800, color: context.z.ink)),
                  Text(dark ? 'الوضع الليلي' : 'الوضع النهاري', style: TextStyle(color: context.z.inkSoft, fontSize: 12.5)),
                ],
              ),
            ),
            Switch(value: dark, onChanged: onChanged),
          ],
        ),
      );
}
