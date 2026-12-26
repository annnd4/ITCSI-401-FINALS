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

- Бүртгэл үүсэхэд хэрэглэгч бүрт санамсаргүй 8 оронтой ID автоматаар онооно.
- 1 кг тариф = `2500 + 100 × (хэрэглэгчийн ID-ийн сүүлийн цифр) ₮`.
- Жишээ: ID `12345677` бол тариф `3200₮/кг`.
- Үнэ = жин × тариф; бүхэл төгрөгт дугуйлна.
- Хамгийн бага үнэ `3000₮`.

Жишээнүүд 2500₮/кг тариф (ID-ийн сүүлийн цифр 0) дээр:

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
5. Firebase Console → Firestore Database үүсгэнэ. Дараа нь төслийн root хавтсаас:
   ```powershell
   firebase.cmd login
   firebase.cmd deploy --only firestore:rules --project itcsi-401-finals
   ```
   Энэ команд repo дахь `firestore.rules` дүрмийг нийтэлнэ.
6. Admin Firebase Authentication account үүсгэнэ:
   - Email: `90000000@cargo.app`
   - Password: `123456`
7. Auth account-ийн **UID**-г авч, Firestore `users/{UID}` document-ийг шалгана. Аппаар бүртгүүлсэн account бол document аль хэдийн байж болох тул шинээр үүсгэхийн оронд `role` талбарыг `admin` болгоно. Role-ийг зөвхөн Firebase Console зэрэг итгэмжлэгдсэн орчноос өөрчилнө:
   - `name`: `Админ`
   - `phone`: `90000000`
   - `pricing_id`: 8 оронтой бүхэл тоо (байгаа утгыг нь хадгалж болно)
   - `role`: `admin`
8. Шинэ pricing ID өгсөн бол `pricing_ids/{pricing_id}` document-ийн `uid` талбарт admin Auth UID-г тавьж ID-г давхардахаас хамгаална. Account дотор аль хэдийн pricing ID байгаа бол түүнийг болон reservation document-ийг бүү өөрчил.
9. App дотор бүртгэл хийвэл утас нь email-ийн өмнөх хэсэг болгоно. Жишээ: `99112233@cargo.app`.

Firebase Authentication account үүсгэх нь өөрөө админ эрх олгохгүй. `users/{UID}.role` нь яг `admin` байх шаардлагатай; өөрчилсний дараа апп дотроос гараад дахин нэвтэрнэ.

Android дээр Firebase Auth болон Firestore ашиглана. Бусад платформ одоогоор SQLite хувилбарыг ашиглана. Firebase-ийн тохиргоо эсвэл Firestore дүрэм буруу байвал апп SQLite руу чимээгүй шилжихгүй; алдааг харуулна.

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

- `users(id, name, phone, pricing_id, password_hash, password_salt, role)`
- `cargos(id, owner_id, track_code, description, status, weight, price, created_at, updated_at)`
- `status_history(id, cargo_id, status, changed_at)`
- Төлөв шилжилт болон history нэг database transaction-д бичигдэнэ.

## Тест

```powershell
flutter analyze
flutter test
flutter build apk --release
```

Одоогоор 12 unit, 2 widget тест байна.

- Тариф болон үнийн тооцоо
- Жинийн хязгаар
- Редактлах эрх
- Төлөвийн дараалал
- Жингийн дүрэм
- Утас, трак код, нууц үгийн validator
- StatusBadge болон админы ачааны картын widget

Release APK:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Android-ийн `INTERNET` permission нь `android/app/src/main/AndroidManifest.xml`-д байна.

## Дэлгэцийн загвар

Анхны Figma-ийн загвартай нийцүүлэн CARGO брэнд, улаан primary button, цагаан/бөөрөгтэй card, status badge хэрэглэсэн.

| Нэвтрэх | Админы ачааны жагсаалт |
|:---:|:---:|
| <img src="docs/screenshots/01-login.png" width="220" alt="Нэвтрэх дэлгэц"> | <img src="docs/screenshots/02-admin-list.png" width="220" alt="Админы ачааны жагсаалт"> |

| Админы ачааны дэлгэрэнгүй | Ачаа нэмэх |
|:---:|:---:|
| <img src="docs/screenshots/03-admin-cargo-detail.png" width="220" alt="Админы ачааны дэлгэрэнгүй"> | <img src="docs/screenshots/04-add-cargo.png" width="220" alt="Ачаа нэмэх дэлгэц"> |

| Ачааны түүх | Хэрэглэгчийн тохиргоо, тариф |
|:---:|:---:|
| <img src="docs/screenshots/05-cargo-history.png" width="220" alt="Ачааны төлөвийн түүх"> | <img src="docs/screenshots/06-settings-pricing-id.png" width="220" alt="Хэрэглэгчийн random ID ба тариф"> |

## AI/Xэрэглээ

Кодын архитектур, UI жишиг, test scaffold, README-г AI тусламжтай бүтээсэн. Байгуулалтын дүрэм болон төсөлд зориулж шалгасан.

## Хийж амжаагүй зүйл



