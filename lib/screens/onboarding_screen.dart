import 'package:flutter/material.dart';
import '../services/storage_service.dart';

class _OnboardingPageData {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final List<String> highlights;

  const _OnboardingPageData({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.highlights,
  });
}

class OnboardingScreen extends StatefulWidget {
  final StorageService storageService;
  final VoidCallback onFinished;
  final bool isReplay;

  const OnboardingScreen({
    super.key,
    required this.storageService,
    required this.onFinished,
    this.isReplay = false,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingPageData> _pages = const [
    _OnboardingPageData(
      title: 'أهلاً بك في نظام الحضور والدوام',
      description: 'رفيقك الذكي والخفيف لتسجيل ساعات عملك بدقة ومتابعة التزامك اليومي والشهري.',
      icon: Icons.verified_user_rounded,
      color: Color(0xFF00796B),
      highlights: [
        'واجهة عربية سريعة وبسيطة',
        'دعم الوضع الداكن والفاتح',
        'إحصائيات حقيقية 100% بدون بيانات وهمية',
      ],
    ),
    _OnboardingPageData(
      title: 'ضبط الشهر والعطل والدوام الرسمي',
      description: 'ابدأ بتحديد دورة الشهر (من - إلى)، وأيام العطل الأسبوعية والسنوية، وساعات الدوام الرسمية.',
      icon: Icons.calendar_month_rounded,
      color: Color(0xFF0277BD),
      highlights: [
        'تخصيص بداية ونهاية الشهر الدوامي',
        'استبعاد العطل الأسبوعية والمناسبات تلقائياً',
        'اعتماد مواعيد الفترتين لحساب التأخير',
      ],
    ),
    _OnboardingPageData(
      title: 'السوبرات وتسجيل الفترتين',
      description: 'أضف أسماء السوبرات وأماكن العمل التي تداوم بها، وسجّل دخولك وخروجك الفعلي لكل فترة.',
      icon: Icons.storefront_rounded,
      color: Color(0xFF6A1B9A),
      highlights: [
        'توزيع ساعات العمل على عدة سوبرات',
        'دعم فترتين يومياً (صباحية ومسائية)',
        'حساب فوري لساعات العمل ودقائق التأخير',
      ],
    ),
    _OnboardingPageData(
      title: 'تقارير PDF ونسخ احتياطي مشفر',
      description: 'استعرض تحاليل دقيقة لفترة تختارها، اطبعها كملف PDF منسق، واحفظ بياناتك بنسخة مشفرة.',
      icon: Icons.picture_as_pdf_rounded,
      color: Color(0xFFD84315),
      highlights: [
        'كشف مفصل لكل سوبر أو لكافة الفروع',
        'طباعة وتصدير تقارير PDF جاهزة للمشاركة',
        'نسخ احتياطي مشفر على الهاتف أو Google Drive',
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _complete() async {
    await widget.storageService.setHasSeenOnboarding(true);
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLast = _currentPage == _pages.length - 1;
    final currentData = _pages[_currentPage];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with Skip button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          width: 28,
                          height: 28,
                          errorBuilder: (_, _, _) => const Icon(Icons.access_time),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'دليل الاستخدام',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: _complete,
                    child: Text(widget.isReplay ? 'إغلاق' : 'تخطي'),
                  ),
                ],
              ),
            ),

            // PageView
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TweenAnimationBuilder<double>(
                          key: ValueKey(index),
                          tween: Tween(begin: 0.8, end: 1.0),
                          duration: const Duration(milliseconds: 450),
                          curve: Curves.easeOutBack,
                          builder: (context, scale, child) {
                            return Transform.scale(scale: scale, child: child);
                          },
                          child: Container(
                            width: 126,
                            height: 126,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  page.color.withValues(alpha: 0.16),
                                  page.color.withValues(alpha: 0.05),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: page.color.withValues(alpha: 0.3),
                                width: 2,
                              ),
                            ),
                            child: Icon(page.icon, size: 60, color: page.color),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          page.title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: page.color,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          page.description,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.5,
                            color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: theme.dividerColor.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Column(
                            children: page.highlights.map((item) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 5),
                                child: Row(
                                  children: [
                                    Icon(Icons.check_circle_rounded, size: 18, color: page.color),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        item,
                                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Dots and Next / Start button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Page Indicators
                  Row(
                    children: List.generate(_pages.length, (i) {
                      final active = i == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? currentData.color : theme.dividerColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),

                  // Action Button
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: currentData.color,
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
                    ),
                    onPressed: () {
                      if (isLast) {
                        _complete();
                      } else {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeInOut,
                        );
                      }
                    },
                    icon: Icon(isLast ? Icons.rocket_launch_rounded : Icons.arrow_forward_rounded),
                    label: Text(
                      isLast ? (widget.isReplay ? 'تم' : 'ابدأ الآن') : 'التالي',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
