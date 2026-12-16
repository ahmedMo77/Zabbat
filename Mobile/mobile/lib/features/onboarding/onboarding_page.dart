import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';

/// 3 short screens that explain the idea. Shown on first launch.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pc = PageController();
  int _i = 0;

  static const _pages = [
    (ArtKind.house, 'كل صيانة بيتك في مكان واحد', 'كهربا وسباكة ونجارة وتكييف وأكتر. اطلب الخدمة في دقيقة من موبايلك.'),
    (ArtKind.technician, 'فني موثوق يوصلك لحد الباب', 'الإدارة بتختار أنسب فني وتتابع معاك، وانت بتشوف مكانه وحالة الطلب خطوة بخطوة.'),
    (ArtKind.stars, 'ادفع بعد ما تتأكد', 'السعر النهائي بتوافق عليه مرة واحدة بعد التصليح، وبعدها تقيّم الفني.'),
  ];

  void _done() => context.go('/login');

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _i == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              const BrandLockup(markSize: 26),
              const Spacer(),
              TextButton(onPressed: _done, child: const Text('تخطي')),
            ]),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pc,
              itemCount: _pages.length,
              onPageChanged: (v) => setState(() => _i = v),
              itemBuilder: (_, k) {
                final p = _pages[k];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    HeroArt(p.$1, size: 280),
                    const SizedBox(height: 28),
                    Text(p.$2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.3)),
                    const SizedBox(height: 12),
                    Text(p.$3, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: context.z.inkSoft, height: 1.6)),
                  ]),
                );
              },
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var k = 0; k < _pages.length; k++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.all(4),
                width: k == _i ? 26 : 8,
                height: 8,
                decoration: BoxDecoration(color: k == _i ? context.z.primary : context.z.line, borderRadius: BorderRadius.circular(8)),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.all(24),
            child: AppButton(label: last ? 'يلا نبدأ' : 'التالي', onPressed: last ? _done : () => _pc.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut)),
          ),
        ]),
      ),
    );
  }
}
