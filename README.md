# CARGO

Flutter/Dart 3 дээр суурилсан, гадаадаас ирж буй ачааг бүртгэх, хянах, төлөвлэх мобайл апп.

## Ажиллуулах

```powershell
flutter pub get
flutter run
```

## Туршилтын бүртгэл

- Админ утас: `90000000`
- Админ нууц үг: `123456`

## Тарифаар тооцох дүрэм

- 1 кг тариф = `2500₮`.
- Үнэ = жин × тариф; бүхэл төгрөгт дугуйлна.
- Хамгийн бага үнэ `3000₮`.

Жишээ:

- 2.5 кг × 2500 = `6250₮`
- 1.234 кг × 2500 = `3085₮`
- 0.5 кг × 2500 = `3000₮`

## Технологи

- Flutter, Dart 3
- Provider — төлөв удирдлага
- go_router — навигаци ба role/router хамгаалалт
- sqflite — SQLite өгөгдөл хадгалалт
- shared_preferences — нэвтрэлтийн session
- crypto — нууц үгийн SHA-256 hash

## Firebase холбоох

1. Firebase Console дээр Android app нэмээд package name `com.example.cargo` ашиглана.
2. Download хийгдсэн `google-services.json` файлыг `android/app/` дотор байрлуулна.
3. iOS app бол `GoogleService-Info.plist`-ийг `ios/Runner/` дотор байрлуулна.
4. Firebase Console → Authentication → Sign-in method → Email/Password идэвхжүүлнэ.
5. Firebase Console → Firestore Database үүсгэж `firestore.rules` файлыг Publish хийнэ.
6. Admin Firebase Authentication account үүсгэнэ:
   - Email: `90000000@cargo.app`
   - Password: `123456`
7. Firestore `users` collection-д дээрх UID-тэй document үүсгэнэ:
   - `name`: `Админ`
   - `phone`: `90000000`
   - `role`: `admin`
8. App дотор бүртгэл хийвэл утас нь email-ийн өмнөх хэсэг болгоно. Жишээ: `99112233@cargo.app`.

`firebase_core` initialize-гүй бол апп SQLite хувилбар руу fallback хийнэ. Firebase connection бэлэн бол main-д `FirebaseAuthRepository` ба `FirestoreCargoRepository` автоматаар сонгогдоно.

## Хавтасны бүтэц

```text
lib/
  app/          theme болон go_router router
  core/         model, validator, тариф/төлөвийн дүрэм, SQLite нээлт
  data/         AuthRepository болон CargoRepository
  state/        Provider controller-ууд
  ui/screens/   нэвтрэлт болон хэрэглэгч/админ дэлгэц
  ui/widgets.dart  дахин ашиглах widget
test/
  rules_test.dart
  widget_test.dart
```

## SQLite

- `users(id, name, phone, password_hash, password_salt, role)`
- `cargos(id, owner_id, track_code, description, status, weight, price, created_at, updated_at)`
- `status_history(id, cargo_id, status, changed_at)`
- Төлөв шилжилт болон history нэг database transaction-д бичигдэнэ.

## Тест

```powershell
flutter analyze
flutter test
flutter build apk --release
```

Дор хаяж 8 unit болон 1 widget тест орсон:

- Тариф болон үнийн тооцоо
- Жинийн хязгаар
- Редактлах эрх
- Төлөвийн дараалал
- Жингийн дүрэм
- Утас, трак код, нууц үгийн validator
- StatusBadge widget

## Дэлгэцийн загвар

Анхны Figma-ийн загвартай нийцүүлэн CARGO брэнд, улаан primary button, цагаан/бөөрөгтэй card, status badge хэрэглэсэн.

`C:\Users\Asus\Downloads\design.png` загварын жишээг лавлагаанд ашигласан.

## AI/Xэрэглээ

Кодын архитектур, UI жишиг, test scaffold, README-г AI тусламжтай бүтээсэн. Байгуулалтын дүрэм болон төсөлд зориулж шалгасан.

## Хийж амжаагүй зүйл

- Firebase холболт, remote Security Rules
- 10–15 минутын эндийн бичлэг/APK боловсруулж оруулах
