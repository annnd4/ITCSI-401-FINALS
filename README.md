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

- 1 кг тариф = `2500 + 100 × X`
- Бүртгэлд оюутны код хадгалагдана.
- X нь оюутны кодын сүүлийн цифр.
- Жишээ: оюутны код `B221090007` бол тариф `3200₮`.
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

Firebase/Security Rules өдөөгөө Firebase-г хэрэгжүүлээгүй бөгөөд нээлттэй биш өргөн аппын дараагийн үе шатанд repository интерфэйсээр солигдоно.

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
