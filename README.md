# مرغداری

اپلیکیشن اندرویدی مدیریت گله گوشتی برای ثبت روزانه، حسابداری و یادآوری‌های مزرعه.

نسخه اول:

- فارسی و راست‌به‌چپ
- مخصوص مرغ گوشتی
- یک کاربر اصلی و یک گله فعال
- ذخیره‌سازی محلی و بدون فضای ابری برای اطلاعات مزرعه
- آماده استفاده آفلاین در مرغداری

## توسعه در ویندوز با VS Code

پروژه با Flutter stable و Dart 3.13 یا جدیدتر توسعه داده می‌شود. Android Studio برای ویرایش کد لازم نیست، اما Android SDK و JDK 17 باید نصب و قابل شناسایی باشند.

پیش‌نیازهای ویندوز:

1. Flutter SDK روی stable
2. Android SDK با platform و build-tools نصب‌شده
3. JDK 17 با `JAVA_HOME` و `java` در `PATH`
4. فعال بودن Windows Developer Mode برای ساخت symlinkهای افزونه‌های Flutter
5. یک گوشی اندرویدی با USB debugging یا یک emulator

بررسی محیط:

```powershell
flutter doctor -v
java --version
flutter devices
```

دریافت وابستگی‌ها و تولید کد Drift:

```powershell
flutter pub get
dart run build_runner build
```

بررسی کد و تست‌ها:

```powershell
flutter analyze
flutter test
```

ساخت نسخه آزمایشی اندروید:

```powershell
flutter build apk --debug
```

اطلاعات گله، مالی و حساب کاربر به سرویس ابری ارسال نمی‌شود. مجوز `INTERNET` برای داده‌های مزرعه در manifest برنامه وجود ندارد.
