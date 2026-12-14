# iCodet Owner (Flutter)

تطبيق صاحب المطعم — المرحلة 1. يشتغل على نفس باك إند TableTrack:

- Base: `https://pos.icodet.net/api/application-integration`
- Auth: Sanctum bearer (`data.access_token` من `POST /auth/login`)

## التشغيل

```bash
flutter pub get
flutter gen-l10n
flutter run
```

### flavors / dart-define

| المفتاح | الافتراضي | الغرض |
|---|---|---|
| `BASE_URL` | `https://pos.icodet.net/api/application-integration` | عنوان الـ API |
| `FLAVOR` | `staging` | اسم البيئة |
| `ALLOW_DEMO` | `true` | يظهر زرار «تجربة ببيانات تجريبية» في شاشة الدخول |
| `FORCE_MOCK` | `false` | يجبر كل `/owner/*` على الـ mock |

بناء APK للإنتاج:

```bash
flutter build apk --release \
  --dart-define=FLAVOR=production --dart-define=ALLOW_DEMO=false
```

## البنية

```text
lib/
  app/            router, theme, app shell
  core/           api, auth, cache, money, ui tokens/widgets, l10n
  features/       auth, home, shell, placeholder
```

## الحالة: إيه الشغال وإيه mock

| الجزء | الحالة |
|---|---|
| الدخول | حقيقي — `POST /auth/login` + `GET /pos/restaurant` + `GET /pos/branches` |
| شاشة اليوم | الواجهة كاملة، والبيانات من `GET /owner/overview` |
| `/owner/*` | لسه مش منشورة على البرودكشن (بترجع 404)، فالكود بيقع على mock في مكان واحد (`lib/core/api/owner_api.dart`) وبيظهر شارة «بيانات تجريبية» |
| الموافقات / التقارير / المنيو / الشيفتات / الموظفين / الأجهزة / الإعدادات / الاشتراك | لسه — الشاشات دي في الشرائح الجاية |

## الاختبارات

```bash
flutter analyze
flutter test
flutter test --update-goldens   # صور الشاشات في test/golden/goldens
```
