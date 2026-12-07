[English](README.md) | العربية

# دوامي — تطبيق متابعة الحضور والدوام المتعدد | Dawami

> **تطبيق Flutter خفيف وسريع لتسجيل الحضور اليومي وإدارة الفترات المتعددة، مع لوحة تحليلات ورسوم بيانية وتقارير PDF ونسخ احتياطية مشفرة.**  
> **تطوير: اسكندر العبرات | Developed by Eskander AlObrat**

[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20Windows%20%7C%20Web-blue.svg)](#)
[![Framework](https://img.shields.io/badge/Flutter-3.x%20%7C%20Dart%203-02569B.svg)](#)
[![Security](https://img.shields.io/badge/Backup-AES--256--CBC%20%2B%20HMAC-green.svg)](#)
[![Mode](https://img.shields.io/badge/Edition-Public%20Demo%20Mode-orange.svg)](#)
[![Version](https://img.shields.io/badge/Version-1.1.0-purple.svg)](https://github.com/Alexander-AlObrat/dawami-attendance/releases)
[![License](https://img.shields.io/badge/License-All%20Rights%20Reserved-red.svg)](./LICENSE)

---

## 📥 تحميل أحدث الإصدارات (Windows و Android)

يتم بناء نسختي **Windows** و**Android** تلقائياً عبر **GitHub Actions** ونشرهما في صفحة **Releases** عند رفع أي إصدار (Tag مثل `v1.1.0`):

| المنصة | رابط التحميل المباشر |
|---|---|
| **ويندوز (Windows x64)** | [![تحميل لنظام ويندوز](https://img.shields.io/badge/Download-Windows%20(.zip)-0078D6?style=for-the-badge&logo=windows)](https://github.com/Alexander-AlObrat/dawami-attendance/releases/latest/download/dawami-attendance-windows-x64.zip) |
| **أندرويد (Android APK)** | [![تحميل لأندرويد](https://img.shields.io/badge/Download-Android%20(.apk)-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://github.com/Alexander-AlObrat/dawami-attendance/releases/latest/download/dawami-attendance-android.apk) |
| **جميع الإصدارات** | [عرض كافة الإصدارات (Releases)](https://github.com/Alexander-AlObrat/dawami-attendance/releases) |

---

## 🔒 تنبيه حقوق الملكية الفكرية

**جميع الحقوق محفوظة © 2026 اسكندر العبرات.**  
تم نشر هذا المستودع بشكل عام **لغرض العرض المهني وإثبات الخبرة البرمجية (Portfolio Showcase) فقط**.  
لا يُعد هذا المشروع مفتوح المصدر؛ **يُمنع منعاً باتاً** نسخ الكود أو تعديله أو إعادة توزيعه أو استخدامه تجارياً أو شخصياً أو نسبته لغير صاحبه دون إذن خطي مسبق. راجع ملف [`LICENSE`](./LICENSE).

> **عزل النسخة التجريبية (Demo Mode):** تعمل النسخ العامة وإصدارات GitHub Releases افتراضياً بوضع `DEMO_MODE=true` مع بيانات افتراضية جاهزة للعرض (`DemoDataService`)، وصيغة نسخ احتياطي معزولة (`DAWAMI_DEMO_V1`) ترفض استيراد ملفات النسخ الفعلية (`DAWAMI_V1`) لضمان عدم تسريب أي بيانات حقيقية.

---

## ✨ المميزات الرئيسية

- **تسجيل الحضور والفترات المتعددة:** متابعة الفترات الصباحية والمسائية وأوقات الحضور والانصراف الرسمية والفعلية وتوزيع المواقع (`attendance_entry_screen.dart`, `supermarkets_screen.dart`).
- **محرك التحليلات والرسوم البيانية:** حساب ساعات العمل الفعلية وأيام الدوام المتوقعة والإجازات ودقائق التأخير مع رسوم بيانية عبر `fl_chart` (`analytics_engine.dart`, `analytics_charts.dart`, `dashboard_screen.dart`).
- **تقارير PDF عربية متكاملة:** إنشاء ومعاينة وطباعة ومشاركة تقارير الحضور بصيغة PDF مع خطوط `Amiri` العربية المدمجة (`pdf_report_service.dart`, `pdf_preview_screen.dart`).
- **نسخ احتياطية مشفرة محلياً (`.dawami`):** تصدير واستعادة البيانات دون إنترنت مع تشفير **AES-256-CBC** والتحقق من سلامة الملف عبر **HMAC-SHA256** (`backup_service.dart`, `backup_screen.dart`).
- **تجربة مستخدم متكاملة:** دعم الوضع الفاتح والداكن وتلقائي النظام وفق Material 3، ودعم اللغة العربية (`flutter_localizations`)، وشاشات تعريفية وهياكل تحميل متحركة (`home_shell.dart`, `settings_screen.dart`, `skeleton_loader.dart`).

---

## 🏗️ البنية المعمارية

```text
lib/
├── main.dart                         # نقطة الدخول وتهيئة الثيمات واللغة
├── models/                           # AppSettings, DailyRecord, ShiftEntry, Supermarket
├── services/                         # StorageService, AnalyticsEngine, BackupService, PdfReportService
├── screens/                          # Splash, Onboarding, HomeShell, Dashboard, Entry, Supermarkets, PDF, Backup, Settings
└── widgets/                          # AnalyticsCharts, SkeletonLoader
```

---

## 🚀 التشغيل محلياً

```powershell
flutter pub get
flutter run --dart-define-from-file=env.local.json
```

عند البناء للإنتاج، مرّر مفتاح تشفير النسخ الاحتياطي عبر `--dart-define=BACKUP_SECRET=...` (أو داخل ملف `env.local.json` المتجاهل من Git).

---

## 🧪 الاختبارات والأتمتة (CI/CD)

```powershell
flutter analyze
flutter test
```

كل رفع إلى فرع `main` يشغّل تلقائياً فحص الكود والاختبارات عبر GitHub Actions، وعند رفع أي وسْم إصدار (`v*`) يتم بناء ونشر نسختي Windows و Android تلقائياً في صفحة Releases.
