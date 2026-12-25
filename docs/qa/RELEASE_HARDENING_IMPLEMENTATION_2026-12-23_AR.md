# تقرير تنفيذ تقوية ما قبل الإطلاق — 23 ديسمبر 2026

## نطاق العمل وقرار Seed

- تم احترام قرار مالك المنتج: بيانات `SeedService` الأولية مقصودة، ولم تُحذف أو تُعدّل.
- لم يتم تغيير قواعد المكافآت أو حدود Economy بهدف جعل الاختبارات تمر.
- نفذت تعديلات على Schulte/Stroop، Focus، التقارير اليومية، Foundation، Settings، Inventory، Eye Break، إشعارات Android، ويدجت الشاشة الرئيسية، واختبارات التكامل.

## التغييرات البرمجية

### 1. Schulte وStroop — إيصال إكمال دائم

- إضافة `brainGameCompletionReceipt` في `PreferencesManager` مع عمليات حفظ/حذف متسلسلة.
- إضافة `BrainGameCompletionReceipt` للتحقق من نتيجة الجولة ومفتاح العملية والمكافأة والزمن المتبقي ومراحل الإتمام.
- حفظ الإيصال قبل كتابة مكافأة Attention، ثم تسجيل نجاح المكافأة، ثم كتابة الزمن المتبقي كقيمة مطلقة، وأخيراً تسجيل اكتمال الإيصال.
- تمرير `operationKey` ثابت من الشاشة لكل جولة، وتجديده فقط عند بدء جولة/دورة جديدة.
- استعادة الإيصال غير المكتمل عند بدء مزامنة Focus، واستخدام مفتاح Attention نفسه لمنع تكرار المكافأة بعد الانقطاع.
- عدم إغلاق شاشتي Schulte وStroop عند فشل حفظ النتيجة؛ تبقى الجولة متاحة مع خيار Retry.

اختبارات جديدة في `test/features/focus/brain_game_completion_durability_test.dart` تغطي:
- إكمال Schulte وStroop وحفظ الإيصال.
- إعادة المحاولة بنفس المفتاح دون تكرار المكافأة.
- استدعاءات متزامنة لنفس الجولة.
- الانقطاع بعد اعتماد Attention وقبل تحديث الإيصال، ثم استعادة متحكم جديد.
- الانقطاع بعد كتابة الإيصال وقبل كتابة المكافأة.
- رفض إيصال تالف وعدم الكتابة فوق إيصال سابق غير مكتمل.
- انتظار عملية Chess النشطة وعدم تشغيل كتابة Focus متزامنة.
- تحرير الانتظار عند dispose.

### 2. FocusController والتزامن

- تسلسل إكمال ألعاب الدماغ من خلال طابور مستقل.
- منع بدء عمليات Spend/Chess جديدة أثناء إكمال جولة دماغية.
- انتظار عملية Spend/Chess بدأت بالفعل قبل إكمال الجولة الدماغية.
- تنظيف المنتظرين عند dispose حتى لا تبقى Future معلقة.
- `isBusy` يعكس العمليتين العادية وإكمال ألعاب الدماغ.

### 3. Daily Report وDaily Rank Snapshot

- حفظ علامة اليوم الذي عُرض تقريره قبل تحديث العلامة داخل الذاكرة؛ فشل الكتابة يبقي التقرير قابلاً لإعادة المحاولة.
- إنشاء Snapshot عند أول احتساب للتقرير: إعدادات اليوم الحالية لليوم الحالي، والقيم الافتراضية الموثقة لليوم التاريخي الذي لا يملك Snapshot.
- إضافة `saveIfAbsent` وطابور كتابة في `DailyRankSnapshotRepository` لمنع سباق Snapshot الأول مع تعديل إعدادات اليوم.
- تحديث Snapshot اليوم الحالي بعد تعديل Epic/Legendary من SettingsController.

اختبارات مضافة/معدلة في:
- `test/features/report_controller_test.dart`
- `test/core/data/repositories/daily_rank_snapshot_repository_test.dart`

وتغطي فشل حفظ علامة التقرير، وإعادة المحاولة، وثبات Snapshot التاريخي، والقيم الافتراضية للأيام التاريخية، وعدم استبدال الإعدادات الأحدث بكتابة أولية متأخرة.

### 4. Foundation وSettings

- عمليات النقر المتزامنة على إضافة نقطة للمهارة نفسها تشترك في Future واحدة، بينما تظل النقرة المتعمدة اللاحقة بعد اكتمال العملية قادرة على منح نقطة جديدة.
- إضافة اشتراك SettingsController في `SpendItemRepository.watchChanges()` لتحديث الأنشطة عند تعديلها/أرشفتها من مالك آخر، وإلغاء الاشتراك عند dispose.

اختبارات:
- `test/features/foundation/foundation_point_idempotency_test.dart`
- إضافة حالة تحديث الأنشطة الخارجية في `test/features/settings_controller_test.dart`.

### 5. Eye Break وإقرار إشعار النقر

- إضافة `onPresented` إلى EyeBreakOverlay، ولا يتم استدعاؤه إلا بعد أول frame مع التأكد من أن الواجهة ما زالت mounted.
- مسار إشعار Eye Break ينتظر تأكيد ظهور الـ Overlay قبل إرجاع نجاح معالجة الـ payload، وبالتالي لا يتم ACK لطابور النقر قبل تقديم الواجهة.
- عند فشل الطابور أو عدم ظهور الواجهة لا يُعطى تأكيد عرض إيجابي.

اختبار جديد: `test/features/eye_break/eye_break_overlay_presentation_test.dart`.

### 6. إشعارات Android

- عند reconciliation لجلسة Chess نفسها مع `delaySeconds == null`، يتم إلغاء الإنذار القديم التابع للجلسة بدلاً من إعادة جدولة Trigger قديم.
- إضافة تحقق لاختفاء Owner وTrigger Token في `NotificationReceiversTest.kt`.
- تحسين سلوك رسالة إنهاء Spend من الإشعار: لا تظهر رسالة النجاح ولا يتم ACK إذا بقيت الجلسة نفسها نشطة.
- إزالة فرع `finish` المكرر غير القابل للوصول في مسار Skill notification.

### 7. Android Home Widget queue

- استبدال تخزين قائمة إجراءات الويدجت المفصولة بفواصل بمخزن JSON FIFO مستقل ومتزامن.
- تضمين معرّف فريد لكل إجراء، وACK بحسب المعرّف، وترحيل التنسيق القديم، وحفظ نسخة quarantine عند اكتشاف بيانات تالفة.
- تحديد حد أقصى 256 عنصراً، ورفض الإجراء الجديد عند الامتلاء بدلاً من إسقاط إجراء سابق بصمت.
- إضافة اختبارات Robolectric للتسلسل وACK والترحيل والبيانات التالفة والحد الأقصى والتزامن.

الملفات:
- `android/app/src/main/kotlin/com/example/game/WidgetActionQueueStore.kt`
- `android/app/src/test/kotlin/com/example/game/WidgetActionQueueStoreTest.kt`
- تعديل `MainActivity.kt` لاستخدام المخزن الجديد.

### 8. خدمات وملاحظات أخرى

- إضافة `SafeNotifyMixin` إلى SessionService لتجاهل notify بعد dispose.
- استبدال catch الفارغ عند rollback لتهيئة Hive بتسجيل تشخيصي مع الاحتفاظ بإعادة رمي خطأ التهيئة الأصلي.
- نقل عتبات إنجاز التركيز والاستمرارية إلى `EconomyConfig`.
- عدم ابتلاع خطأ إعادة تحميل Inventory بصمت؛ يُحفظ في حالة المتحكم ويُرسل إلى `FlutterError.reportError`.

### 9. Integration Test isolation

تم توسيع `_resetPersistentState()` لمسح الحالة الأصلية الخاصة بأندرويد قبل مسح Hive وSharedPreferences، بما يشمل الإنذارات، مفاتيح تفعيل الإشعارات، إشعارات Eye Break المعلّقة، طابور نقرات الإشعارات، وطابور الويدجت، ثم إعادة Snapshot الويدجت إلى قيم اختبار معروفة.

**تحذير:** اختبارات التكامل تمسح بيانات التطبيق المحلية وتعيد تهيئتها. شغّلها على Emulator/جهاز اختبار مخصص، وليس على هاتف يحتوي بياناتك الشخصية.

## ملاحظات من التقرير السابق لم يتم تغييرها عمداً

- `SeedService`: مقصود بحسب تأكيد المستخدم، ولم يُمس.
- `android:allowBackup`: لم يُفرض `false` تلقائياً؛ يلزم قرار منتج واضح حول استعادة تقدم المستخدم مقابل استبعاد حالات الجلسات/الطوابير المؤقتة من النسخ الاحتياطي.
- `isMinifyEnabled` و`isShrinkResources`: لم يتم تفعيلهما؛ التصغير ليس شرطاً وظيفياً، ويجب التحقق منه مستقلاً على Release قبل اعتماده.
- `namespace` و`applicationId`: لم يتم توحيدهما؛ الاختلاف الحالي يمكن أن يكون مقصوداً، وتغيير المسارات قد يكسر ربط Kotlin والقنوات.
- الأصول التي قيل إنها غير مستخدمة: لم تُحذف ضمن هذا الإصلاح لأنها ليست عائقاً وظيفياً ويجب تأكيد عدم وجود اعتماد وقت التشغيل عليها قبل حذفها.

## حالة التحقق

تمت مراجعة التعديلات والاختبارات ساكناً في بيئة العمل الحالية. لا تتوفر Flutter/Dart SDK أو Android SDK/Gradle هنا، لذلك لم يتم تشغيل `dart format` أو `flutter analyze` أو `flutter test` أو Robolectric أو بناء APK/AAB في هذه البيئة. لا يُدّعى اجتياز أي اختبار جديد قبل تنفيذ الأوامر التالية في Windows.

## أوامر التحقق على Windows

في نافذة PowerShell جديدة، عيّن JDK:

```powershell
$env:JAVA_HOME = 'F:\Android\Android Studio\jbr'
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
java -version
```

ثم من جذر `F:\life_game`:

```powershell
dart format lib test integration_test
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test --reporter compact
flutter test integration_test/app_user_journeys_test.dart -d emulator-5554 --reporter compact
```

واختبارات Android الأصلية:

```powershell
cd android
.\gradlew.bat :app:testDebugUnitTest --stacktrace
cd ..
```

بعدها اختبر يدوياً على Android فعلي: رفض/منح POST_NOTIFICATIONS، Exact Alarm، force-stop، reboot، ضغط إجراءات الويدجت والتطبيق مغلق، استعادة Spend/Skill/Chess، وإنهاء Schulte/Stroop مع إعادة المحاولة.

لا تعتمد Release قبل بناء AAB موقّع وتجربة تثبيته وتحديثه على جهاز اختبار:

```powershell
flutter build appbundle --release
```

## معيار الإغلاق

لا يُغلق هذا العمل إلا بعد ظهور نتائج تشغيل ناجحة محلياً، ومراجعة أي فشل جديد، وإثبات سلوك الإشعارات والويدجت واستعادة الجلسات على جهاز Android فعلي. هذه الحزمة إصلاح وتقوية واختبارات، وليست شهادة جاهزية إنتاجية بحد ذاتها.
