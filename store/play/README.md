# EduX: Google Play'ga joylash

Bu papkada Play Console uchun hamma narsa bor: matnlar (uz, ru, en), rasmlar va anketalarga javoblar. Ilova identifikatori: `uz.edux.edux`.

| Fayl | Play Console'da qayerga |
| --- | --- |
| `*/title.txt` (30 belgigacha) | Asosiy ma'lumot → Ilova nomi |
| `*/short_description.txt` (80 gacha) | Asosiy ma'lumot → Qisqa tavsif |
| `*/full_description.txt` (4000 gacha) | Asosiy ma'lumot → To'liq tavsif |
| `graphics/icon-512.png` | Grafika → Ilova ikonkasi |
| `graphics/feature-1024x500.png` | Grafika → Feature graphic |
| `*/phone/*.png` (1080×1920) | Grafika → Telefon skrinshotlari (2–8 ta) |
| `*/tablet/*.png` | Grafika → 7" va 10" planshet skrinshotlari |
| `release-notes.txt` | Reliz → Nima yangi |
| `data-safety.md` | Ilova mazmuni → Ma'lumotlar xavfsizligi |
| `content-rating.md` | Ilova mazmuni → Kontent reytingi |

Havolalar:
- Maxfiylik siyosati: https://eduxapp.uz/privacy
- Hisobni o'chirish (veb): https://eduxapp.uz/hisobni-ochirish (ilovada: Profil → Hisobni o'chirish)
- Sayt: https://eduxapp.uz, yordam: https://eduxapp.uz/yordam

## 1. Imzo kaliti (bir marta, o'z kompyuteringizda)

Kalit va parollar faqat sizda turadi. Ularni chatga yoki repoga yozmang.

```
keytool -genkey -v -keystore edux-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias edux
base64 -w0 edux-upload.jks > edux-upload.jks.b64
```

`keytool` Java bilan keladi (Android Studio ichida ham bor). macOS'da `base64 -i edux-upload.jks -o edux-upload.jks.b64`.
`edux-upload.jks` faylini va parolni xavfsiz joyda saqlang: yo'qolsa, yangilanishni yuklash uchun Play Console'dan kalitni almashtirishni so'rashga to'g'ri keladi.

## 2. GitHub secrets (edux-mobile → Settings → Secrets and variables → Actions)

| Nomi | Qiymati |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `edux-upload.jks.b64` fayl matni |
| `ANDROID_KEYSTORE_PASSWORD` | kalit ombori paroli |
| `ANDROID_KEY_ALIAS` | `edux` |
| `ANDROID_KEY_PASSWORD` | kalit paroli (odatda ombor paroli bilan bir xil) |
| `GOOGLE_SERVICES_JSON` | Firebase `google-services.json` matni (push uchun; bo'lmasa ilova push'siz yig'iladi) |

Shundan keyin main'ga har push'da Build imzolangan `edux-<versiya>-<raqam>.aab` faylini chiqaradi va uni `latest` reliziga qo'shadi
(Actions → Build → Artifacts yoki Releases → latest). versionCode — Build raqami, har safar o'sadi.

## 3. Play Console

1. Ilova yaratish: nomi «EduX», standart til o'zbek (yoki rus), turi «Ilova», bepul.
2. «Play App Signing» ni yoqing (standart). Birinchi `.aab` yuklanganda yuqoridagi kalit upload key bo'lib qoladi.
3. Ichki sinov (Internal testing) → yangi reliz → `.aab` → `release-notes.txt`.
4. Ilova mazmuni bo'limlari: maxfiylik siyosati, ilovaga kirish (sinov hisobi: pastda), reklama yo'q, kontent reytingi, maqsadli auditoriya, ma'lumotlar xavfsizligi, hisobni o'chirish.
5. Do'kon sahifasi: matnlar va rasmlar shu papkadan.
6. Ichki sinov ishlagach: yopiq sinov yoki ishlab chiqarish. Yangi shaxsiy (individual) akkauntlarda ishlab chiqarishdan oldin yopiq sinov talab qilinishi mumkin; Play Console o'zi ko'rsatadi.

### Ilovaga kirish (App access)

Ilova hisob bilan ishlaydi. Tekshiruvchi uchun demo markazda alohida hisob oching (masalan, direktor roli) va uning telefoni va parolini
shu bo'limga yozing. Parolni shu faylga yoki chatga yozmang.

### Maqsadli auditoriya

Ilova o'quv markazi va maktab xodimlari, o'quvchilar va ota-onalar uchun. Bolalar ilovasi emas: «13 yosh va undan katta»
(yoki 16+/18+) ni tanlang. 13 yoshdan kichik guruhni tanlasangiz, «Families» siyosati talablari qo'shiladi.

## Do'kon nusxasi haqida

CI `--dart-define=EDUX_STORE=true` bilan yig'adi va `tool/configure_platforms.dart` do'kon nusxasidan SMS, qo'ng'iroqlar jurnali,
telefon holati, fon xizmati va batareya istisnosi ruxsatlarini olib tashlaydi (Play SMS/Call Log siyosati). Bu imkoniyatlar alohida
EduX Shlyuz ilovasida qoladi (`gateway/`, do'konga qo'yilmaydi).
Do'kon nusxasidagi ruxsatlar: internet, kamera, bildirishnomalar, ekranni yoniq ushlab turish (kiosk rejimi).
