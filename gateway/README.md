# EduX Shlyuz (Android)

SMS va qo'ng'iroqlar uchun alohida, yengil Android ilova (Kotlin, Flutter'siz). Asosiy EduX ilovasidagi «SMS shlyuz» va
«Telefon orqali» rejimlari Android fon cheklovlari tufayli uzilib qolardi — bu ilova faqat shu ishni qiladi.

- **Ulash:** vebda (SMS sahifasi, Sozlamalar → Call markaz, platforma SMS sozlamalari) «Ulash kodini yaratish» → ilovada
  QR (`eduxgw://pair?s=<server>&c=<kod>`) yoki kod. Server: `POST /api/v1/gateway/pair` → faqat shlyuz yo'llarida
  ishlaydigan token (server `SessionManager::GATEWAY`).
- **Ish:** `GatewayService` — bitta fon xizmati, ikki ip (SMS: `crm|platform/sms/gateway/*`; qo'ng'iroqlar:
  `crm|platform/callcenter/phone/*`), doimiy wake lock va Wi-Fi qulfi, internet qaytganda darhol, START_STICKY.
- **1.2:** platforma egasining (shaxsiy) telefoni ham call markaz — `platform/callcenter/*` (server 2.104): arizalar va
  tashkilotlar bilan qo'ng'iroqlar «Platforma → Qo'ng'iroqlar» ga yoziladi; operator holati va SIP platformada yo'q.
  403 (tarifda call markaz yo'q va h.k.) — qo'ng'iroqlar o'chirilmaydi, 10 daqiqada qayta tekshiriladi.
- **Qo'riqchi:** WorkManager (15 daq.) + AlarmManager `setAndAllowWhileIdle` (10 daq.) + qayta yoqilish/yangilanish.
- **Uzilmasligi uchun** (ilova ekranida tekshiriladi): batareya cheklovi o'chiq, bildirishnomalar, ruxsatlar, fon interneti,
  Xiaomi/Huawei/Oppo/Vivo avtoishga tushirish.

Yig'ish: `.github/workflows/gateway.yml` (`gradle -p gateway assembleRelease`), main'da «gateway-latest» relizi —
`edux-shlyuz.apk`.
