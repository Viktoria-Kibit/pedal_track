# PedalTrack · лабораторна робота №4

Гілка `lab4-firebase` містить Android-версію PedalTrack із Firebase Authentication, Analytics та Crashlytics. Вхід і реєстрація працюють через email та пароль, відновлення пароля надсилає лист через Firebase. У профілі можна змінити ім’я, HTTPS-посилання на аватар і пароль, а також вийти з облікового запису. Статистика, поїздки й ремонти використовують демонстраційні дані.

## Підключення Firebase

1. У Firebase Console створіть або відкрийте проєкт із Google Analytics. Зареєструйте Android-застосунок з ідентифікатором `com.example.pedal_track`.
2. Завантажте `google-services.json` до `android/app/`. Gradle підключає плагіни Google Services та Crashlytics, коли цей файл присутній. Після заміни конфігурації зупиніть застосунок і зберіть його повторно.
3. У **Authentication → Get started → Sign-in method** увімкніть **Email/Password**.
4. Підключіть і розблокуйте Android-телефон. Підтвердьте дозвіл на налагодження USB, якщо телефон його запитає. У PowerShell виконайте:

```powershell
git switch lab4-firebase
flutter pub get
flutter devices
flutter run -d <ID_телефона>
```

Для `-d` використайте ідентифікатор із виводу `flutter devices`. Команда `flutter run` за замовчуванням використовує debug-збірку, у якій доступна кнопка тестування Crashlytics.

## Демонстрація

- **Authentication.** Зареєструйте тестовий акаунт, перезапустіть застосунок і перевірте відновлення сеансу. У профілі змініть ім’я, перегляньте аватар за HTTPS-посиланням і перевірте зміну пароля з правильним та неправильним поточним паролем. Вийдіть, увійдіть із новим паролем і перевірте **Forgot password?** на адресі, до якої маєте доступ.
- **Analytics.** Перед запуском виконайте `adb shell setprop debug.firebase.analytics.app com.example.pedal_track`. Якщо `adb` відсутній у PATH, запустіть `platform-tools/adb.exe` з папки Android SDK. Увійдіть і відкрийте кілька вкладок. У **Analytics → DebugView** мають з’явитися `login`, `screen_view` та `sign_up` для нового акаунта. Після перевірки вимкніть режим командою `adb shell setprop debug.firebase.analytics.app .none.`.
- **Crashlytics.** У debug-збірці відкрийте **Profile → Record Crashlytics test error**, натисніть кнопку один раз і перезапустіть застосунок. У **Crashlytics → Dashboard** виберіть Android-застосунок та перевірте, що фільтр охоплює нефатальні помилки. Очікувана назва помилки — `PedalTrack Lab 4 test exception`.
- Локальні перевірки: `flutter analyze` і `flutter test`. Тести підставляють тестовий репозиторій та перевіряють поведінку інтерфейсу.

Документація: [Firebase для Android](https://firebase.google.com/docs/android/setup) · [Analytics DebugView](https://firebase.google.com/docs/analytics/debugview) · [Перевірка Crashlytics](https://firebase.google.com/docs/crashlytics/flutter/test-implementation).

## Результат перевірки на Samsung

- Firebase Authentication: у консолі ввімкнено Email/Password, а в DebugView зафіксовано успішний вхід (`login`).
- Firebase Analytics: у DebugView зафіксовано `screen_view` після переходів між вкладками. Якщо телефон реєструє події, а DebugView порожній, перевірте доступ до серверів Analytics. На тестовому Samsung події надійшли після тимчасової зміни налаштування приватного DNS.
- Firebase Crashlytics: у консолі з’явився нефатальний виняток `PedalTrack Lab 4 test exception` із тестового Samsung.

Доставку листа для відновлення пароля та зміну пароля в хмарному проєкті окремо ще не перевірено.
