# معالجة اختبارات Spend / Eye Break — 24 ديسمبر 2026

## ما أظهره تشغيل المستخدم

نجحت اختبارات:
- `eye_break_overlay_presentation_test.dart` (2/2)
- `eye_break_overlay_wakelock_lifecycle_test.dart` (1/1)
- `brain_game_completion_durability_test.dart` (9/9)

بقيت ثلاثة اختبارات في `spend_session_eye_break_flow_test.dart` تفشل قبل إشارة طلب الـ overlay. هذا يعني أن الفشل يقع في مسار تسليم Spend إلى عارض Eye Break أو قبله، وليس في اختبارات العرض المستقلة.

## التغيير

- أضيف `SpendEyeBreakPresenter` كحد حقن اختياري في `SpendSessionScreen`.
- يبقى المسار الإنتاجي الافتراضي كما هو: `EyeBreakOverlay.show(...)`.
- اختبارات Spend تتحكم بنتيجة العرض عبر Presenter حتمي، بينما اختبارات `EyeBreakOverlay` المستقلة تظل مسؤولة عن `OverlayQueue` والـ root Navigator ودورة حياة Wakelock.
- أضيف callback اختياري `onEyeBreakError` لإظهار الخطأ الأصلي إلى الاختبار بدلاً من انتظار timeout مبهم. لا يغيّر السلوك الافتراضي في الإنتاج عند عدم تمريره.
- يحاكي Presenter حالة ظهور overlay عبر `ValueNotifier<bool>` حتى يتوقف ScreenTimeTracker عن احتساب وقت الراحة ويستأنف بعد إغلاق العرض.

## حدود التحقق

لم يتوفر Flutter SDK في بيئة إعداد الحزمة؛ لذلك يجب تشغيل الاختبار المستهدف على Windows. إذا فشل قبل طلب Presenter، سيُظهر الاختبار الخطأ الذي التقطه `onEyeBreakError` بدلاً من إخفائه خلف Timeout.
