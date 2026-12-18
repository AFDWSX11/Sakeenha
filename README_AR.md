# تطبيق سكينة (Flutter + درع الحجب لأندرويد)

## كيف تبني ملف الـ APK من جوالك بدون لابتوب؟
أضفنا داخل المشروع ملف بناء سحابي جاهز: `.github/workflows/build_apk.yml`

1. أنشئ حساب مجاني في **GitHub** من متصفح الجوال (إن لم يكن لديك حساب).
2. أنشئ مستودعاً جديداً (Repository) باسم `sakeenah-app`.
3. ارفع ملفات المشروع داخله (أو استورده عبر المتصفح / تطبيق GitHub).
4. افتح تبويب **Actions** داخل المستودع، واضغط على **Build Sakeenah Android APK** ثم **Run workflow**.
5. بعد 3–5 دقائق تقريباً، افتح التشغيل المكتمل واضغط على **Artifacts ← sakeenah-release-apk** لتحميل ملف `app-release.apk` وتثبيته على جهاز الأندرويد.

## ملاحظة مهمة حول الآيفون (iOS)
- ميزة **البلور الحي فوق التطبيقات الأخرى** تعمل فعلياً على **أندرويد فقط** عبر `BlurShieldService.kt`.
- على **الآيفون** يمنع نظام أبل الرسم فوق تطبيقات أخرى، وتبقى باقي الأقسام (القرآن، القراء، التحفيظ، الأذكار، رمضان) شغالة بالكامل، مع إمكانية إضافة **Safari Content Blocker** أو **DNS Filter** لاحقاً.

## هيكل المشروع
- `lib/main.dart`: الواجهة الرئيسية والتنقل بين الأقسام الخمسة.
- `lib/services/shield_channel.dart`: جسر الربط (`MethodChannel`) مع خدمة الحجب الأصلية في أندرويد.
- `lib/data/app_data.dart`: بيانات القراء (10 شيوخ)، الأذكار الشاملة، ومعلومات رمضان 1448 هـ.
- `android/app/src/main/kotlin/com/sakeenah/app/BlurShieldService.kt`: خدمة الخلفية الفعلية لعرض طبقة البلور فوق التطبيقات الأخرى.
- `android/app/src/main/kotlin/com/sakeenah/app/MainActivity.kt`: نقطة الربط مع Flutter وطلب صلاحية الظهور فوق التطبيقات.
- `.github/workflows/build_apk.yml`: بناء APK تلقائياً في السحابة بدون لابتوب.
