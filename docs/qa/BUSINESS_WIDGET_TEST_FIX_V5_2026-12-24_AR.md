# Business Widget Test Fix V5 — 2026-12-24

## المشكلة المتبقية

في V4 تم تجنب `pumpAndSettle` أثناء استمرار مؤشر الحفظ، لكن بقي استدعاؤه في نهاية
`_waitForProject` بعد ملاحظة حفظ المشروع واختفاء `AddProjectSheet`.

قد تحتوي شاشة Business بعد إضافة المشروع على رسوم متحركة مستمرة أو متجددة. انتظار
استقرار جميع الرسوم ليس شرطاً لإثبات نجاح عملية الحفظ، وقد يسبب timeout إضافياً.

## التعديل

- أزيل `await _pumpAndSettle(tester)` من نهاية `_waitForProject`.
- استُبدل بـ `await tester.pump()` واحد لتسليم أي إعادة بناء أخيرة.
- بقي شرط النجاح كما هو: المشروع موجود في `controller.projects` والنموذج لم يعد
  موجوداً في شجرة الواجهة.
- بقيت مهلة 10 ثوانٍ ورسالة التشخيص عند عدم تحقق الشرطين.
- لم يتغير أي ملف إنتاجي أو منطق Business أو SeedService.

## التحقق المطلوب على Windows

```powershell
dart format test/features/business/business_screen_test.dart
flutter analyze test/features/business/business_screen_test.dart
flutter test test/features/business/business_screen_test.dart --reporter expanded
```

## حالة التحقق

هذا تعديل ساكن على الاختبار فقط. لم يتم تشغيل Flutter/Dart في بيئة إعداد الحزمة؛
يلزم تشغيل الأوامر أعلاه لتأكيد النتيجة.
