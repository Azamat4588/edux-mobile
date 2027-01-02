# Ma'lumotlar xavfsizligi (Data safety) — javoblar

Play Console → Ilova mazmuni → Ma'lumotlar xavfsizligi. Javoblar ilova kodiga mos (3.52, do'kon nusxasi). Yangi imkoniyat
qo'shilsa, shu jadvalni qayta ko'rib chiqing.

## Umumiy savollar

| Savol | Javob |
| --- | --- |
| Ilova foydalanuvchi ma'lumotini yig'adimi yoki ulashadimi? | Ha |
| Barcha ma'lumot uzatishda shifrlanadimi? | Ha (HTTPS) |
| Foydalanuvchi ma'lumotini o'chirishni so'rashi mumkinmi? | Ha: ilovada Profil → Hisobni o'chirish, vebda https://eduxapp.uz/hisobni-ochirish |
| Ma'lumot uchinchi tomonga ulashiladimi? | Yo'q (xizmat ko'rsatuvchilar — server, Firebase push — «ulashish» hisoblanmaydi) |

## Yig'iladigan ma'lumotlar

Hammasida: yig'iladi, ulashilmaydi, maqsad — «Ilova funksiyasi» (va «Hisobni boshqarish» shaxsiy ma'lumotda), majburiy.

| Tur (Play nomi) | Nima | Izoh |
| --- | --- | --- |
| Shaxsiy ma'lumot → Ism | F.I.Sh. | Markaz kiritadi yoki foydalanuvchi o'zi |
| Shaxsiy ma'lumot → Telefon raqami | kirish uchun | Majburiy |
| Shaxsiy ma'lumot → Email | ixtiyoriy | Faqat kiritilgan bo'lsa |
| Moliyaviy ma'lumot → Xaridlar tarixi | o'quv to'lovlari, qarz | Karta raqami ilovada saqlanmaydi; onlayn to'lov to'lov tizimi sahifasida |
| Xabarlar → Ilova ichidagi xabarlar | markaz bilan yozishma | |
| Rasm va videolar → Rasmlar | o'quvchi surati, yuz bilan kirish, javob varaqasi, uy vazifasi rasmi | Kamera faqat foydalanuvchi ochganda |
| Fayllar va hujjatlar | yuklangan hujjat va topshiriqlar | |
| Ilova faoliyati → Boshqa | davomat, baholar, test natijalari | Markaz ishining o'zi |
| Qurilma yoki boshqa ID | push token (Firebase) | Bildirishnoma yuborish uchun |

Yig'ilmaydi: joylashuv, kontaktlar, kalendar, SMS, qo'ng'iroqlar jurnali, brauzer tarixi, reklama ID, sog'liq ma'lumoti.

Yuz bilan kirish: yuz rasmi markazning EduX serveriga yuboriladi va shu markazdagi kelib-ketishni qayd etish uchun ishlatiladi.
Agar Play «biometrik» turini alohida so'rasa: Shaxsiy ma'lumot → Boshqa ma'lumot sifatida belgilang va shu izohni yozing.
