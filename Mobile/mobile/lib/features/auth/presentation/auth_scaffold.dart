import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Auth screen shell: a gradient header with the logo, and the form below it.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.title, this.subtitle, required this.children, this.onBack});
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.z.bg,
        body: ListView(padding: EdgeInsets.zero, children: [
          GradientHeader(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (onBack != null)
                IconButton(onPressed: onBack, icon: Icon(Icons.arrow_forward_rounded, color: context.z.onHeader), padding: EdgeInsets.zero, alignment: Alignment.centerRight)
              else
                const SizedBox(height: 8),
              const SizedBox(height: 8),
              const BrandLockup(markSize: 54, onDark: true),
              const SizedBox(height: 18),
              Text(title, style: TextStyle(color: context.z.onHeader, fontSize: 28, fontWeight: FontWeight.w800)),
              if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(subtitle!, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 16))),
            ]),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(20, 24, 20, 32), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)),
        ]),
      );
}

class ErrorBox extends StatelessWidget {
  const ErrorBox(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: context.z.dangerSoft, borderRadius: Z.r12),
        child: Row(children: [
          Icon(Icons.error_outline_rounded, color: context.z.danger),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: TextStyle(color: context.z.danger, fontWeight: FontWeight.w600))),
        ]),
      );
}
