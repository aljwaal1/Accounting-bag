# الحقيبة المحاسبية | Accounting Bag

تطبيق Flutter محلي بالعربية والإنجليزية للتعلّم والحسابات المحاسبية. يدعم الوضع الداكن والأقسام المفضلة، ولا يتطلب حسابًا.

- حاسبات الفوائد والتمويل والإهلاك والنسب المالية، ودراسة جدوى مع افتراضات قابلة للتعديل.
- أدوات محاسبية وتمويلية، وقيود وأمثلة وملخّصات واختبارات للتعلّم.
- حفظ مشروعات الجدوى وسجل الأدوات الاحترافية محليًا، وتصدير السجل إلى CSV وExcel وPDF.
- الأرقام الناتجة لأغراض تعليمية. تحقّق من الافتراضات والنتائج قبل استعمالها مهنيًا.

## Build and verify

Use Flutter **3.50.0** and Java **17** with an Android SDK. On Debian/Ubuntu, install `fonts-noto-core`, then copy `NotoNaskhArabic-Regular.ttf` and its license into `assets/fonts/`; see that directory's README.

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos
flutter test --no-pub
flutter create --project-name accounting_bag --org com.explapp --platforms android --no-pub .
git restore -- pubspec.yaml pubspec.lock
# Remove Flutter's generated widget test only if this repo did not supply one.
git ls-files --error-unmatch test/widget_test.dart >/dev/null 2>&1 || rm -f test/widget_test.dart
flutter pub get --enforce-lockfile
flutter build apk --release --no-pub
```

GitHub Actions builds the release APK only after analysis and tests pass. The APK artifact includes the checksum, package metadata and signature report. It is a test build unless a production signing key is explicitly configured; it may not install over a build signed with a different key. App data is kept locally, so export any records you need before uninstalling. No Google Play publication is part of this workflow.
