# متابعة تقوية الإصدار — 23 ديسمبر 2026

## قرار Seed

تم الإبقاء على سياسة `SeedService` كما أكد مالك المنتج أنها مقصودة. لم تُحذف نقاط البداية أو مهارة Spanish، ولم تُغيّر قواعد المكافآت أو حدود الاقتصاد لجعل الاختبارات تمر.

## الإصلاحات المنفذة في هذه الدفعة

### 1. Wakelock موحد بملكية متعددة

- أضيف `WakelockService` مركزي يستخدم مجموعة ملاك `Set<Object>` وطابوراً لتسلسل أوامر المنصة.
- نُقلت إدارة القفل من `SkillSessionScreen` و`SpendSessionScreen` و`EyeBreakOverlay` إلى الخدمة المشتركة.
- لا يؤدي إغلاق Eye Break إلى تعطيل القفل الذي ما زالت جلسة Skill أو Spend تملكه.
- استدعاءات acquire/release المتكررة آمنة، وتُبتلع أخطاء قناة المنصة بعد تسجيلها لأن القفل تحسين وليس شرطاً لسلامة التوقيت أو حفظ الجلسات.
- أضيفت اختبارات: تداخل الملاك، تحرير آخر مالك فقط، التكرار، تحرير مالك مجهول، ترتيب acquire/release المتزامن، وإعادة المحاولة بعد فشل enable.

### 2. عزل Android في Integration Tests

كانت `_resetPersistentState()` تمسح بالفعل الإنذارات وحالات Eye Break وطوابير نقرات الإشعارات والويدجت قبل تنظيف Hive وSharedPreferences. تم تشديد التحقق بحيث:

- يتأكد من اختفاء automatic/recovery break markers بعد الإلغاء.
- يتأكد من خلو طابور notification taps بعد ACK.
- يرفض تجاهل أي عنصر widget queue مشوه بدلاً من تجاوزه بصمت.
- يتأكد من خلو طابور الويدجت بعد ACK لكل عنصر.

يجب تنفيذ Integration Tests على Emulator أو جهاز اختبار مخصص؛ دالة التنظيف تمسح بيانات التطبيق المحلية.

### 3. اتساق Cache في PointsRepository وSkillRepository

- أكدت المراجعة أن الكتابات التشغيلية في التطبيق تمر عبر المستودعات، وأن `AppBootstrap` هو موضع ربط Hive بالصناديق، بينما `SchemaMigrationService` يعمل قبل إنشاء المستودعات.
- أضيف توثيق داخل المستودعين يوضح أن الكتابة المباشرة على Box بعد الإقلاع غير مدعومة؛ حدث `Box.watch()` غير متزامن ولا يضمن أن قراءة متزامنة مباشرة بعد كتابة خارجية سترى إبطال cache قبل تسليم الحدث.
- أضيف Architecture Test يمنع طبقات الميزات من الحصول على صناديق Hive مباشرة خارج نقطة bootstrap وطبقة البيانات. اختبارات المستودعات القائمة تغطي same-length overwrite بعد وصول حدث watch.
- لم ألغِ الـ cache ولم أضف فحصاً O(n) لكل getter؛ ذلك كان سيزيل فائدة الفهرسة بدلاً من معالجة خرق حدود الملكية.

### 4. TaskRepository ودفعات Hive

- `insertAll` أصبح يستخدم `putAll` بعد التحقق الكامل من القائمة، مع حذف مفاتيح الدفعة في حال فشل الكتابة العادية.
- `replaceForGoal` يكتب مجموعة الاستبدال بدفعة قبل حذف المفاتيح القديمة، ويرفض مبكراً معرّفاً يخص هدفاً آخر، ويستعيد الحالة السابقة عند فشل كتابة عادي.
- `cancelUnfinishedSeries` يحسب جميع التحديثات أولاً ثم يكتبها بدفعة واحدة؛ تبقى المهام المكتملة مكتملة، وتُلغى غير المكتملة.
- أضيفت اختبارات للحفظ الدفعي، المعرّفات المكررة، استبدال هدف، منع تصادم معرّفات أهداف أخرى، والحفاظ على المهام المكتملة عند إلغاء السلسلة.

**حد المعاملة:** لا يوفر Hive معاملة ذرية واحدة تجمع `putAll` و`deleteAll` عبر عملية `replaceForGoal`. الكتابة الجديدة قبل حذف القديمة تقلل خطر فقد كل المهام وتقلل النافذة، لكنها لا تمنح ضماناً مطلقاً ضد قتل العملية بين العمليتين. هذا موثق في تعليق الكود ولا ينبغي وصفه بأنه transaction كاملة.

### 5. تشخيص EyeBreakNotificationService

- حافظت الدوال العامة على عقودها الحالية (`bool` / `null` / قائمة فارغة) حتى لا تتغير المتحكمات أو مسارات الاستعادة.
- أضيف `EyeBreakNotificationFailure` و`EyeBreakNotificationFailureKind` لتمييز `MissingPluginException` عن `PlatformException` مع اسم العملية ورمز الخطأ ورسالة المنصة.
- أضيف callback اختياري `onFailure` لاختبارات التشخيص والتكامل مع telemetry.
- عند عدم تمرير callback، تُسجل حالة غياب القناة برسالة unavailable، وتُسجل أخطاء المنصة مع code/message.
- أضيف اختبار يثبت اختلاف النوع والعملية ورمز Android بين الحالتين.

## تغييرات تقوية الإصدار المضمنة من الدفعة السابقة

تتضمن الحزمة أيضاً العمل السابق الذي جهز بالفعل:

- إيصالات إكمال دائمة لـ Schulte/Stroop مع operation keys ثابتة واستعادة idempotent.
- تسلسل عمليات Focus ومنع التداخل مع Spend/Chess.
- بقاء شاشة لعبة الدماغ مفتوحة عند فشل تسجيل النتيجة حتى يمكن إعادة المحاولة.
- إصلاح حفظ علامة تقرير اليوم وإنشاء Daily Rank Snapshots.
- حماية النقر المتزامن على Foundation وإعادة تحميل Spend items في Settings.
- انتظار تأكيد تقديم Eye Break overlay قبل ACK نقر الإشعار.
- إصلاح reconciliation لإنذار Chess القديم، وتقوية إنهاء Spend من الإشعار.
- مخزن Widget Action FIFO بمعرّفات وACK وquarantine، مع اختبارات Android أصلية.
- اختبارات Android لمستقبلات الإشعارات.
- `SafeNotifyMixin` لـ SessionService وتحسين تشخيص rollback في Hive وInventory.

## الملفات الأساسية المضافة/المعدلة في هذه المتابعة

- `lib/core/services/wakelock_service.dart`
- `lib/features/skills/presentation/screens/skill_session_screen.dart`
- `lib/features/focus/presentation/screens/spend_session_screen.dart`
- `lib/features/eye_break/presentation/screens/eye_break_overlay.dart`
- `lib/core/services/eye_break_notification_service.dart`
- `lib/core/data/repositories/task_repository.dart`
- `lib/core/data/repositories/points_repository.dart`
- `lib/core/data/repositories/skill_repository.dart`
- `integration_test/app_user_journeys_test.dart`
- `test/core/services/wakelock_service_test.dart`
- `test/core/services/eye_break_notification_service_test.dart`
- `test/core/data/repositories/task_repository_test.dart`
- `test/architecture_test.dart`

## حالة التحقق والقيود

- فُحصت مراجع استيراد `package:life_game` في الملفات المعدلة: لا توجد مراجع مفقودة.
- فُحصت جميع مراجع `WakelockPlus`: الاستخدام المباشر محصور في `WakelockService`.
- فُحصت طبقات الميزات بحثاً عن الحصول المباشر على Hive Box: لم يظهر وصول خارج bootstrap وطبقة البيانات.
- تم التأكد من الحفاظ على أسماء جميع الدوال العامة السابقة في `EyeBreakNotificationService`.
- لا تتوفر Flutter/Dart SDK أو Android SDK في بيئة إعداد الحزمة هذه؛ لذلك لم يتم تشغيل formatter/analyzer/unit tests/Robolectric أو بناء APK/AAB. لا يُدّعى نجاح أي اختبار جديد قبل تشغيله محلياً.
- نسخة RAR التي وصلت للمراجعة لا تحتوي مجلد `assets/` المعلن في `pubspec.yaml`؛ استخدم مجلد الأصول الكامل الموجود في مشروعك المحلي ولا تستبدله بهذه الحزمة.

## أوامر التحقق على Windows

من نافذة PowerShell جديدة:

```powershell
$env:JAVA_HOME = 'F:\Android\Android Studio\jbr'
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
java -version
```

من جذر المشروع:

```powershell
dart format lib test integration_test
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test --reporter compact
flutter test test/core/services/wakelock_service_test.dart --reporter expanded
flutter test test/core/services/eye_break_notification_service_test.dart --reporter expanded
flutter test test/core/data/repositories/task_repository_test.dart --reporter expanded
flutter test integration_test/app_user_journeys_test.dart -d emulator-5554 --reporter compact
```

واختبارات Android الأصلية:

```powershell
cd android
.\gradlew.bat :app:testDebugUnitTest --stacktrace
cd ..
```

بعدها اختبر على جهاز Android: جلسة Skill مع Eye Break فوقها، Spend مع Eye Break، الانتقال للخلفية، رفض الإشعارات، صلاحية Exact Alarm، force-stop/reboot، والضغط على Spend/Recover من الويدجت والتطبيق مغلق.

لا تعتمد Release قبل نجاح بناء AAB موقّع وتجربة تثبيته وترقيته على جهاز اختبار:

```powershell
flutter build appbundle --release
```

## معيار الإغلاق

هذه حزمة تقوية واختبارات، وليست شهادة جاهزية إنتاجية. يُغلق العمل بعد تشغيل جميع الاختبارات محلياً، إصلاح أي فشل جديد، التحقق من Native tests، وتجربة الإشعارات والويدجت واستعادة الجلسات على جهاز Android فعلي.

## تحقق إضافي بعد التسليم — دورة حياة Wakelock

أثناء المراجعة النهائية ظهر أن `EyeBreakOverlay` كان يوقف العدّ التنازلي في الخلفية دون تحرير ملكيته لـ Wakelock. تمت إضافة مزامنة صريحة: تحرير الملكية عند مغادرة `resumed` وإعادتها عند الاستئناف، مع المحافظة على عدم إعادة تفعيلها بعد طلب الإغلاق. أضيف حقن اختياري لـ `WakelockService` في الـ overlay لاختبار دورة الحياة دون الاعتماد على قناة plugin حقيقية.

الاختبار الجديد: `test/features/eye_break/eye_break_overlay_wakelock_lifecycle_test.dart`.
