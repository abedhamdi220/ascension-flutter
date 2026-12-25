# معالجة إخفاقات اختبار Release Hardening — 2026-12-24

## نتيجة سجل التشغيل الذي أرسله المستخدم

ظهر في السجل سبعة إخفاقات على الأقل:

- اختباران في `eye_break_overlay_presentation_test.dart`.
- اختبار واحد في `eye_break_overlay_wakelock_lifecycle_test.dart`.
- اختبار واحد في `brain_game_completion_durability_test.dart`.
- ثلاثة اختبارات في `spend_session_eye_break_flow_test.dart`.

كما ظهر `flutter analyze` بنتيجة 228 ملاحظة من نوع `info`، دون `error` في المخرجات المرسلة. معظم الملاحظات تتعلق بأسماء ثوابت AppStrings وأسلوب الكود، وليست سبب فشل الاختبارات.

## الإصلاحات

### 1. ScreenUtil في اختبارات Eye Break

تم تغليف جذري الاختبارين باستخدام `withScreenUtil(...)`. صار استدعاء `AppTheme.light` يحدث داخل builder بعد تهيئة ScreenUtil، بدلاً من قراءته قبل تهيئة `ScreenUtil._data`.

الملفات:
- `test/features/eye_break/eye_break_overlay_presentation_test.dart`
- `test/features/eye_break/eye_break_overlay_wakelock_lifecycle_test.dart`

### 2. إيصال Schulte غير المكتمل

الاختبار كان ينشئ إيصالاً بقيمة `rewardsEarned: 0` دون `rewardApplied: true`. وفق نموذج `BrainGameCompletionReceipt`، الإيصال ذو المكافأة الصفرية يجب أن يسجل أن مرحلة المكافأة مكتملة، بينما `accumulatorSaved: false` تعني أن حفظ المتبقي لم يكتمل بعد.

تم تصحيح fixture وإضافة تحقق صريح بأن الإيصال صالح وغير مكتمل قبل محاولة الجولة الجديدة.

الملف:
- `test/features/focus/brain_game_completion_durability_test.dart`

### 3. عزل Wakelock في اختبارات Spend / Eye Break

أضيف معامل اختياري `wakelockService` إلى `SpendSessionScreen`. المسار الإنتاجي يبقى على `WakelockService.instance` افتراضياً. في اختبار Widget يمكن تمرير خدمة وهمية حتمية لا تستدعي Pigeon/MethodChannel.

يستخدم `SpendSessionScreen` نفس المنسق المحقون عند إظهار `EyeBreakOverlay`، حتى لا تنشأ خدمتان متنافستان داخل رحلة واحدة.

الملفات:
- `lib/features/focus/presentation/screens/spend_session_screen.dart`
- `test/features/focus/spend_session_eye_break_flow_test.dart`

## حدود التحقق

هذه المعالجة مبنية على تفاصيل stack traces الفعلية التي أرسلها المستخدم ومراجعة الشيفرة. لم يمكن تشغيل Flutter/Dart SDK في بيئة إعداد الحزمة، لذا لا ندعي أن الاختبارات أصبحت ناجحة قبل إعادة تشغيلها على جهاز المستخدم.

## أوامر التحقق المطلوبة

```powershell
dart format lib test integration_test
dart format --output=none --set-exit-if-changed lib test integration_test

flutter test test/features/eye_break/eye_break_overlay_presentation_test.dart --reporter expanded
flutter test test/features/eye_break/eye_break_overlay_wakelock_lifecycle_test.dart --reporter expanded
flutter test test/features/focus/brain_game_completion_durability_test.dart --reporter expanded
flutter test test/features/focus/spend_session_eye_break_flow_test.dart --reporter expanded

flutter analyze
flutter test --reporter compact
```
