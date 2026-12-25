# تقرير إغلاق المراجعة الساكنة قبل الإطلاق — 23 ديسمبر 2026

## الحكم

أُغلقت ملاحظات الكود التي أمكن إثباتها من مراجعتَي الإصدار والملاحظات الإضافية على مستوى المصدر، مع الإبقاء على سياسة `SeedService` كما قرر مالك المنتج. هذا **إغلاق للملاحظات الساكنة وتنفيذ الإصلاحات واختبارات الانحدار**، وليس شهادة جاهزية إنتاجية؛ لم تُشغّل أدوات Flutter/Gradle على بيئة إعداد الحزمة، وتبقى اختبارات المحاكي والجهاز الحقيقي وبناء Release بوابات إلزامية.

## ما تم التحقق منه ساكناً في نسخة العمل

- فحصت 2,602 مرجع `import` و`export` و`part` محلياً في `lib/` و`test/` و`integration_test/`؛ لم توجد مراجع محلية مفقودة.
- `SeedService` مطابق للنسخة المصدرية الأصلية؛ لم تُحذف نقاط البداية أو Spanish XP ولم تتغير قواعد المكافآت.
- كل استدعاءات `WakelockPlus.enable/disable` المباشرة محصورة في `WakelockService`.
- لا توجد استدعاءات `HiveService.box` أو `Hive.box` مباشرة في `lib/features/`؛ يمر الوصول التشغيلي عبر المستودعات.
- عدد الملفات في شجرة المصدر الحالية: 268 ملف Dart في `lib/`، و102 ملف اختبار Dart في `test/`، وملف تكامل واحد يضم 12 رحلة استخدام، و8 ملفات Kotlin تشغيلية، و3 ملفات Kotlin للاختبارات تضم 25 دالة `@Test`.
- حزمة التعديلات هي Patch وليست نسخة كاملة من التطبيق؛ لا تستبدل مجلد `assets/` أو إعدادات المطور المحلية.

## مصفوفة الملاحظات والإغلاق

| الملاحظة | حالة الكود | الاختبارات/الضمان |
|---|---|---|
| مكافآت Schulte/Stroop بعد الانقطاع أو إعادة المحاولة | أضيف Brain Game Completion Receipt دائم، ومفتاح عملية ثابت لكل جولة، واستعادة idempotent | `brain_game_completion_durability_test.dart` يغطي التكرار والتزامن والانقطاع قبل/بعد تطبيق Attention والاستعادة |
| تداخل عمليات Focus مع Spend/Chess | أضيف تسلسل إكمال ألعاب الدماغ وانتظار العملية النشطة، مع تحرير المنتظرين عند dispose | اختبارات Focus durability/concurrency |
| فقد نتيجة Schulte/Stroop عند فشل الحفظ | الشاشة لا تغلق بعد فشل الحفظ وتعرض Retry | اختبارات المتحكم + اختبار واجهة/رحلة الجهاز مطلوبة للتأكيد النهائي |
| علامة تقرير الأمس عند فشل SharedPreferences | لا تتقدم العلامة في الذاكرة قبل نجاح التخزين | `report_controller_test.dart` |
| ثبات متطلبات التقرير التاريخي | `DailyRankSnapshotRepository.saveIfAbsent` متسلسل، وتحديث إعدادات اليوم الحالي صريح | `daily_rank_snapshot_repository_test.dart` واختبارات Report/Settings |
| النقر المتزامن على Foundation | النقرات المتزامنة لنفس المهارة تشترك في Future واحدة؛ النقرة اللاحقة بعد الانتهاء تظل مقصودة | `foundation_point_idempotency_test.dart` |
| تغيّر أنشطة Spend من مصدر آخر في Settings | اشتراك `SpendItemRepository.watchChanges` وتحريره في dispose | `settings_controller_test.dart` |
| ACK إشعار Eye Break قبل تقديم الـ Overlay | ينتظر ACK أول Frame مع مسار فشل لا يقرّ الحدث | `eye_break_overlay_presentation_test.dart` واختبارات توجيه الإشعارات |
| Wakelock مشترك بين Skill/Spend/Eye Break | مالكون متعددون عبر خدمة مركزية، مع تحرير ملكية Eye Break بالخلفية وإعادتها عند الاستئناف | `wakelock_service_test.dart` و`eye_break_overlay_wakelock_lifecycle_test.dart` |
| تسرب أو تلوث حالة Integration على Android | تنظيف native alarms/preferences/notification-tap/widget queues قبل Hive، والتحقق من خلو الطوابير | يجب تشغيل `integration_test` على Emulator مخصص؛ لا تشغله على هاتف يحوي بيانات مستخدم فعلية |
| Cache Points/Skills مع تحديثات Box خارجية | الكتابة التشغيلية عبر المستودعات؛ أحداث watch تبطل الفهرس؛ اختبار same-length overwrite بعد وصول الحدث | اختبارات المستودعات + `architecture_test.dart` يمنع الوصول المباشر من الميزات |
| TaskRepository يكتب في حلقات | `insertAll` و`replaceForGoal` و`cancelUnfinishedSeries` تستخدم دفعات `putAll` | `task_repository_test.dart` يغطي التحقق والاستبدال والحفاظ على المكتمل |
| ذرية TaskRepository عند قتل العملية | لا يدّعى وجود معاملة Hive ذرية بين `putAll` و`deleteAll`؛ التراجع best-effort عند استثناء عادي | حد معروف موثق؛ لا يوجد ضمان crash-atomic بين العمليتين |
| التمييز بين غياب إضافة Eye Break وعطل Android | `EyeBreakNotificationFailure` يحدد النوع والعملية والرمز دون تغيير fallback العام للدوال | `eye_break_notification_service_test.dart` |
| إشعار Chess القديم عند `delaySeconds == null` | إلغاء trigger القديم لنفس المالك بدلاً من restore | `NotificationReceiversTest.kt` |
| طابور Widget actions | JSON FIFO، معرّفات/ACK، ترحيل legacy، quarantine، حد 256، وتزامن | `WidgetActionQueueStoreTest.kt` |
| SafeNotify وتنظيف أخطاء rollback | SessionService يستخدم SafeNotify؛ أخطاء rollback وInventory لا تُبتلع بصمت | اختبارات SessionService/Inventory ومراجعة الكود |
| سياسة Seed | مقصودة حسب تأكيد المستخدم ولم تتغير | لا يلزم تعديل؛ ينبغي الحفاظ على اختبارات seed الحالية |

## قرارات أو بوابات لم تُغلق بعد

1. **Android backup policy:** لم أضف `android:allowBackup="false"` تلقائياً. هذا قرار منتج يؤثر على استعادة تقدم المستخدم ونقله بين الأجهزة. يجب تحديد السياسة قبل الإطلاق، والأفضل تصميم قواعد تستبعد حالة الجلسات والطوابير المؤقتة دون التضحية ببيانات التقدم إن كان ذلك هو المطلوب.
2. **توقيع الإصدار:** `android/key.properties` والـ keystore المحلي غير موجودين في الحزمة لأسباب أمنية. يلزم إعداد مفتاح الرفع محلياً وتجربة `flutter build appbundle --release`.
3. **التصغير R8:** لم يُفعّل `minify` أو `shrinkResources`. هذا تحسين اختياري وليس شرط صحة؛ إذا فُعّل لاحقاً يجب اختبار القنوات وReceivers وWidget في Release.
4. **Runtime validation:** لا تتوفر Flutter/Dart/Android SDK في بيئة إعداد هذه الحزمة؛ لم أنفذ `dart format` أو `flutter analyze` أو `flutter test` أو Gradle/Robolectric أو بناء APK/AAB بعد آخر تعديل.
5. **الأصول:** أرشيف RAR الذي استُخدم للفحص لا يحتوي `assets/` رغم إعلانها في `pubspec.yaml`. الحزمة لا تستبدل أصول مشروعك المحلي؛ يجب إجراء فحص الأصول والبناء من المجلد المحلي الكامل.
6. **الجهاز الحقيقي:** يلزم اختبار رفض/منح POST_NOTIFICATIONS، Exact Alarm، force-stop، reboot، استعادة Spend/Skill/Chess، ويدجت Spend/Recover عند إغلاق التطبيق، وتداخل Eye Break مع جلسة نشطة.

## أوامر التحقق المطلوبة على Windows

من PowerShell جديد:

```powershell
$env:JAVA_HOME = 'F:\Android\Android Studio\jbr'
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
java -version
```

من جذر `F:\life_game`:

```powershell
dart format lib test integration_test
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test --reporter compact
flutter test integration_test/app_user_journeys_test.dart -d emulator-5554 --reporter compact
cd android
.\gradlew.bat :app:testDebugUnitTest --stacktrace
cd ..
flutter build appbundle --release
```

شغّل اختبارات Integration على Emulator مخصص؛ هذه الاختبارات تمسح بيانات التطبيق المحلية. لا تعتمد الإصدار قبل نجاح أوامر التحقق ومراجعة أي فشل جديد وتجربة AAB مثبتة على جهاز Android.
