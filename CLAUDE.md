# EduX mobil ilovasi: Claude uchun qo'llanma

Flutter ilova (iPhone, iPad, Android) va `gateway/` — EduX Shlyuz (Kotlin, SMS va qo'ng'iroqlar uchun alohida Android
ilova). Server: `Azamat4588/edux-backend` — uning `CLAUDE.md` va `.claude/skills/` qoidalari bu yerda ham amal qiladi
(humanizer, i18n, xavfsizlik, dizayn). Javoblar va commit xabarlari o'zbek tilida.

- Ilova ochilganda server manzilini so'ramaydi — to'g'ri kirishga o'tadi.
- i18n: o'zbekcha lotin matn = kalit, `assets/i18n/{ru,en}.json` (har kalit bir qatorda). Tekshiruv:
  `python3 tool/i18n_keys.py`. Server xabarlari ham shu lug'at orqali tarjima qilinadi: server matni o'zgarsa, kalitni
  shu yerda ham yangilang (edux-backend `build/i18n/rekey.py`, `RK_ROOT=../edux-mobile RK_DIRS="lib" RK_LOC=assets/i18n`).
- `test/fixtures/script_samples.json` — kirill/yangi lotin o'girish namunalari; matn tahririda tegmang.
- Matn uslubi: edux-backend `docs/humanizer.md` (bog'lovchi tire yo'q, maqtovsiz, qisqa).
- CI: `.github/workflows/build.yml` (shoxobchada «check» — tahlil va testlar, main'da yig'ish), `gateway.yml`
  (Shlyuz APK, `gateway-latest` relizi). Imzo kalitlari (GitHub secrets) hali qo'yilmagan.
- Commit muallifi: `git -c user.name=Azamat -c user.email=newtonbek@gmail.com commit`.
