// Bosh sahifalar (veb 1.35, docs/design.md «Bosh sahifalar»): «Bugun» kartalari — 3–4 ta asosiy raqam oddiy so'zlar bilan,
// keyin katta tezkor tugmalar. Bu fayl — toza mantiq (server javobidan kartalar ro'yxati), test/home_today_test.dart.
//
// Manba (veb bilan bir xil): direktor/administrator va o'qituvchi — GET overview (+ CRM bo'lsa crm/dashboard, crm/timetable);
// kassir — crm/payments (bugun) va crm/debtors; marketolog — crm/leads?status=new; o'quvchi va ota-ona — my/insights.
import 'api.dart';
import 'design.dart';
import 'format.dart';
import 'i18n.dart';

/// «Bugun» kartasi: katta raqam, izoh, ixtiyoriy qo'shimcha matn, ohang (chap chiziq) va ochiladigan bo'lim (nav kaliti).
class TodayItem {
  const TodayItem({
    required this.key,
    required this.value,
    required this.text,
    this.hint = '',
    this.tone = TodayTone.none,
    this.target,
    this.icon = '',
    this.trend,
    this.delta,
    this.deltaText = '',
  });

  final String key;
  final String value;
  final String text;
  final String hint;
  final TodayTone tone;

  /// Bosilganda ochiladigan yorliq (lib/core/nav.dart kalitlari, masalan `crm.debtors`).
  final String? target;

  /// Belgi nomi (veb ikonka nomi: warning, banknote, calendar ...).
  final String icon;

  /// 1.40: mini-grafik (masalan, 6 oylik tushum) va o'zgarish foizi («+12% o'tgan oyga»).
  final List<num>? trend;
  final int? delta;
  final String deltaText;
}

/// Bosh sahifa «hero»sidagi fakt: «3 o'quvchining qarzi bor» (veb: HomeHeader facts).
class HeroFact {
  const HeroFact(this.value, this.text, {this.tone = TodayTone.none});

  final String value;
  final String text;
  final TodayTone tone;
}

/// «Diqqat talab qiladi» qatori (veb: AttentionList): ohang (danger → warning → info), son, matn, ochiladigan bo'lim.
class AttentionItem {
  const AttentionItem({required this.key, required this.tone, required this.count, required this.text, this.hint = '', this.target});

  final String key;

  /// `danger`, `warning` yoki `info`.
  final String tone;
  final int count;
  final String text;
  final String hint;
  final String? target;
}

/// Ustuvorlik bo'yicha saralash, nollar tushiriladi, ko'pi bilan [limit] ta (veb: AttentionList.vue).
List<AttentionItem> sortAttention(List<AttentionItem> items, {int limit = 5}) {
  const order = <String, int>{'danger': 0, 'warning': 1, 'info': 2};
  final list = items.where((item) => item.count > 0).toList();
  // Barqaror saralash: bir xil ohangdagilar o'z tartibida qoladi.
  final indexed = <(int, AttentionItem)>[for (var i = 0; i < list.length; i++) (i, list[i])];
  indexed.sort((a, b) {
    final byTone = (order[a.$2.tone] ?? 3).compareTo(order[b.$2.tone] ?? 3);
    return byTone != 0 ? byTone : a.$1.compareTo(b.$1);
  });
  return indexed.map((entry) => entry.$2).take(limit).toList();
}

/// Bugungi dars vaqt chizig'idagi holat (veb: LessonTimeline): o'tdi / hozir / keyingi / keyinroq / bekor.
enum LessonState { done, now, next, later, off }

int _minutes(Object? time) {
  final parts = asText(time, '0:0').split(':');
  return (int.tryParse(parts.first) ?? 0) * 60 + (parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0);
}

/// Darslar holati [now] vaqtiga nisbatan; bekor qilingan, ko'chirilgan va dam olish — `off`.
List<LessonState> lessonStates(List<Map<String, dynamic>> lessons, DateTime now) {
  final current = now.hour * 60 + now.minute;
  var nextGiven = false;
  return <LessonState>[
    for (final lesson in lessons)
      () {
        const off = <String>['cancelled', 'moved', 'holiday'];
        if (off.contains(asText(lesson['status']))) return LessonState.off;
        if (_minutes(lesson['end']) <= current) return LessonState.done;
        if (_minutes(lesson['start']) <= current) return LessonState.now;
        if (!nextGiven) {
          nextGiven = true;
          return LessonState.next;
        }
        return LessonState.later;
      }(),
  ];
}

/// Tezkor harakat: katta tugma.
class QuickAction {
  const QuickAction({required this.key, required this.label, this.hint = '', this.icon = '', this.primary = false});

  final String key;
  final String label;
  final String hint;
  final String icon;
  final bool primary;
}

/// Bosh sahifa soati (skrinshotlarda — demo kun va vaqt).
DateTime Function() homeClock = DateTime.now;

/// Ko'pi bilan 4 ta karta (veb: `.slice(0, 4)`).
const int todayLimit = 4;

/// Direktor va administrator (veb: ManagerHome.vue).
List<TodayItem> managerToday(Map<String, dynamic> overview, {Map<String, dynamic> dashboard = const <String, dynamic>{}, List<Map<String, dynamic>> lessons = const <Map<String, dynamic>>[], DateTime? now}) {
  final cards = <TodayItem>[];
  final crm = asMap(overview['crm']);
  final counters = asMap(dashboard['counters']);
  if (overview['crm'] is Map) {
    final debtors = asInt(counters['debtors'] ?? crm['debtors']);
    cards.add(TodayItem(
      key: 'debtors',
      value: '$debtors',
      text: tr("o'quvchining qarzi bor"),
      hint: debtors > 0 ? tr('Jami: {0}', <Object?>[money(asInt(counters['debt_total'] ?? crm['debt_total']))]) : tr("Hamma o'z vaqtida to'lagan"),
      tone: debtors > 0 ? TodayTone.danger : TodayTone.success,
      target: 'crm.debtors',
      icon: 'warning',
    ));
    final month = asMap(dashboard['month']);
    // 1.40: 6 oylik tushum — mini-grafik, shu oy o'tgan oyga nisbatan (delta).
    final incomes = <num>[for (final row in asList(dashboard['series'], 'series')) asInt(row['income'])];
    // 2.47 (server): tushum «Moliyaviy hisobot» ruxsatisiz kelmaydi — karta ham chiqmaydi.
    if (crm.containsKey('income_today')) cards.add(TodayItem(
      key: 'income',
      value: money(asInt(crm['income_today'])),
      text: tr("bugun to'landi"),
      hint: month.isNotEmpty ? tr('Shu oy: {0}', <Object?>[money(asInt(month['income']))]) : '',
      target: 'crm.payments',
      icon: 'banknote',
      trend: incomes.length > 1 ? incomes : null,
      // Server 2.119: o'tgan oyning shu kunigacha (teng davr) — bo'lmasa oylik qator bo'yicha.
      delta: month.containsKey('previous_to_date')
          ? monthDeltaPercent(<num>[asInt(month['previous_to_date']), asInt(month['income'])])
          : monthDeltaPercent(incomes),
      deltaText: month.containsKey('previous_to_date') ? tr("o'tgan oyning shu kunigacha") : tr("o'tgan oyga"),
    ));
    // Veb 2.119: maktab moduli bo'lsa, maktab darslari o'z kartasida — bu yerda faqat guruh darslari (ilgari ikki marta);
    // keyingi dars — vaqt bo'yicha.
    final schoolOn = overview['school'] is Map;
    final own = schoolOn ? lessons.where((lesson) => asText(lesson['kind'], 'crm') != 'school').toList() : lessons;
    final upcoming = upcomingLessons(own, now: now);
    cards.add(TodayItem(
      key: 'lessons',
      value: '${own.length}',
      text: schoolOn ? tr('ta guruh darsi bugun') : tr('ta dars bugun'),
      hint: upcoming.isNotEmpty
          ? tr('Keyingisi: {0}, {1}', <Object?>[asText(upcoming.first['start']), asText(asMap(upcoming.first['group'])['name'])])
          : (own.isNotEmpty ? tr("Hammasi o'tdi") : ''),
      target: 'attendance',
      icon: 'calendar',
    ));
    final leads = asInt(crm['new_leads_today']);
    cards.add(TodayItem(
      key: 'leads',
      value: '$leads',
      text: tr('ta yangi murojaat bugun'),
      hint: tr('Javob kutayotganlar: {0}', <Object?>[asInt(crm['open_leads'])]),
      tone: leads > 0 ? TodayTone.warning : TodayTone.none,
      target: 'crm.leads',
      icon: 'columns',
    ));
    if (asInt(crm['tasks_today']) > 0) {
      cards.add(TodayItem(key: 'tasks', value: '${asInt(crm['tasks_today'])}', text: tr('ta topshiriq bajarilishi kerak'), tone: TodayTone.warning, target: 'crm.tasks', icon: 'list-checks'));
    }
  }
  final school = asMap(overview['school']);
  if (overview['school'] is Map) {
    cards.add(TodayItem(
      key: 'school',
      value: '${asInt(school['lessons_today'])}',
      text: tr('ta maktab darsi bugun'),
      hint: asText(school['year']).isNotEmpty ? asText(school['year']) : tr("O'quv yili belgilanmagan"),
      icon: 'book',
    ));
  }
  _testingCards(cards, asMap(overview['testing']), overview['testing'] is Map, mine: false);
  final lms = asMap(overview['lms']);
  if (overview['lms'] is Map) {
    final grade = asInt(lms['to_grade']);
    cards.add(TodayItem(
      key: 'grade',
      value: '$grade',
      text: tr('ta uy vazifasi baholanmagan'),
      hint: tr('{0} ta kurs', <Object?>[asInt(lms['courses'])]),
      tone: grade > 0 ? TodayTone.warning : TodayTone.none,
      target: 'lms.questions',
      icon: 'pencil',
    ));
  }
  return cards.take(todayLimit).toList();
}

/// O'qituvchi (veb: TeacherHome.vue).
/// Bugungi darslar soni. crm/timetable maktab darslarini ham qaytaradi (kind: school) — qayta qo'shilmaydi
/// (veb 2.116: ilgari 2 ta dars 4 ta bo'lib chiqardi). CRM bo'lmasa — overview.school.lessons_today.
int lessonTotal(Map<String, dynamic> overview, List<Map<String, dynamic>> lessons) =>
    overview['crm'] is Map ? lessons.length : asInt(asMap(overview['school'])['lessons_today']);

/// Hali tugamagan rejali darslar (vaqt bo'yicha; o'tib ketgan dars «keyingi» bo'lib qolmaydi).
List<Map<String, dynamic>> upcomingLessons(List<Map<String, dynamic>> lessons, {DateTime? now}) {
  final at = now ?? DateTime.now();
  final current = at.hour * 60 + at.minute;
  return lessons.where((lesson) => lesson['status'] == 'planned' && _minutes(lesson['end']) > current).toList();
}

/// O'quvchining yaqin darslari (crm/me `upcoming`): bugun tugagan dars «keyingi» bo'lib qolmaydi (veb 2.120).
List<Map<String, dynamic>> notPassedLessons(List<Map<String, dynamic>> lessons, {DateTime? now}) {
  final at = now ?? DateTime.now();
  final today = '${at.year}-${at.month.toString().padLeft(2, '0')}-${at.day.toString().padLeft(2, '0')}';
  final current = at.hour * 60 + at.minute;
  return lessons.where((lesson) {
    final time = asText(lesson['end']).isNotEmpty ? lesson['end'] : lesson['start'];
    return asText(lesson['date']) != today || asText(time).isEmpty || _minutes(time) > current;
  }).toList();
}

List<TodayItem> teacherToday(Map<String, dynamic> overview, {List<Map<String, dynamic>> lessons = const <Map<String, dynamic>>[], DateTime? now}) {
  final cards = <TodayItem>[];
  final crm = asMap(overview['crm']);
  if (overview['crm'] is Map || overview['school'] is Map) {
    final total = lessonTotal(overview, lessons);
    final left = upcomingLessons(lessons, now: now).length;
    cards.add(TodayItem(
      key: 'lessons',
      value: '$total',
      text: tr('ta darsingiz bor bugun'),
      hint: total == 0 || lessons.isEmpty ? '' : (left > 0 ? tr('{0} tasi oldinda', <Object?>[left]) : tr("Hammasi o'tdi")),
      target: 'attendance',
      icon: 'calendar',
    ));
  }
  // O'z guruhi yo'q (faqat maktab sinflari) o'qituvchida «0 faol o'quvchi» chalg'itadi (veb 2.116).
  final ownGroups = asInt(crm['active_students']) > 0 || asInt(crm['trial']) > 0 || lessons.any((lesson) => asText(lesson['kind'], 'crm') == 'crm');
  if (overview['crm'] is Map && ownGroups) {
    cards.add(TodayItem(
      key: 'students',
      value: '${asInt(crm['active_students'])}',
      text: tr("faol o'quvchingiz"),
      hint: asInt(crm['trial']) > 0 ? tr('{0} ta sinov darsida', <Object?>[asInt(crm['trial'])]) : '',
      target: 'students',
      icon: 'academic-cap',
    ));
  }
  if (overview['crm'] is Map) {
    if (asInt(crm['tasks_today']) > 0) {
      cards.add(TodayItem(key: 'tasks', value: '${asInt(crm['tasks_today'])}', text: tr('ta topshiriq bajarilishi kerak'), tone: TodayTone.warning, target: 'crm.tasks', icon: 'list-checks'));
    }
  }
  if (overview['lms'] is Map) {
    final grade = asInt(asMap(overview['lms'])['to_grade']);
    cards.add(TodayItem(
      key: 'grade',
      value: '$grade',
      text: tr('ta uy vazifasini baholash kerak'),
      tone: grade > 0 ? TodayTone.warning : TodayTone.none,
      target: 'lms.questions',
      icon: 'pencil',
    ));
  }
  _testingCards(cards, asMap(overview['testing']), overview['testing'] is Map, mine: true);
  return cards.take(todayLimit).toList();
}

/// Kassir (veb: CashierHome.vue): `payments` — crm/payments?from=bugun&to=bugun, `debtors` — crm/debtors.
/// [cash] — crm/cash javobi (ixtiyoriy, veb 2.120): kassalardagi jami qoldiq va smena holati.
List<TodayItem> cashierToday(Map<String, dynamic> payments, Map<String, dynamic> debtors, {Map<String, dynamic> cash = const <String, dynamic>{}}) {
  final summary = asMap(payments['summary']);
  final count = asInt(summary['count']);
  final debtorCount = asInt(debtors['count']);
  return <TodayItem>[
    TodayItem(
      key: 'income',
      value: money(asInt(summary['amount'])),
      text: tr('bugun qabul qilindi'),
      hint: tr("{0} ta to'lov", <Object?>[count]),
      tone: count > 0 ? TodayTone.success : TodayTone.none,
      target: 'crm.payments',
      icon: 'banknote',
    ),
    TodayItem(
      key: 'debtors',
      value: '$debtorCount',
      text: tr("o'quvchining qarzi bor"),
      hint: debtorCount > 0 ? tr('Jami: {0}', <Object?>[money(asInt(debtors['total_debt']))]) : tr("Hamma o'z vaqtida to'lagan"),
      tone: debtorCount > 0 ? TodayTone.danger : TodayTone.success,
      target: 'crm.debtors',
      icon: 'warning',
    ),
    ...cashCard(cash),
  ];
}

List<TodayItem> cashCard(Map<String, dynamic> cash) {
  final accounts = asList(cash['accounts'], 'accounts');
  if (accounts.isEmpty) return const <TodayItem>[];
  final open = accounts.where((account) => account['open_shift'] is Map).toList();
  final incoming = asList(cash['pending'], 'pending').where((transfer) => transfer['incoming'] == true).length;
  final total = accounts.fold<int>(0, (sum, account) => sum + asInt(account['balance']));
  final hint = incoming > 0
      ? tr("{0} ta o'tkazma tasdiqlashni kutmoqda", <Object?>[incoming])
      : (open.length == 1 ? tr('Smena ochiq: {0}', <Object?>[asText(open.first['name'])]) : (open.isNotEmpty ? tr('{0} ta smena ochiq', <Object?>[open.length]) : tr('Smena ochilmagan')));
  return <TodayItem>[
    TodayItem(
      key: 'cash',
      value: money(total),
      text: tr('kassalarda hozir'),
      hint: hint,
      tone: incoming > 0 || accounts.any((account) => account['over_limit'] == true) ? TodayTone.warning : TodayTone.none,
      target: 'crm.payments',
      icon: 'wallet',
    ),
  ];
}

/// Marketolog (veb: MarketerHome.vue): crm/leads javobidagi `counts`.
List<TodayItem> marketerToday(Map<String, dynamic> counts) {
  int count(String key) => asInt(counts[key]);
  return <TodayItem>[
    TodayItem(key: 'new', value: '${count('new')}', text: tr('ta yangi murojaat javob kutmoqda'), tone: count('new') > 0 ? TodayTone.warning : TodayTone.none, target: 'crm.leads', icon: 'columns'),
    TodayItem(key: 'contacted', value: '${count('contacted')}', text: tr("ta murojaat bilan bog'lanildi"), target: 'crm.leads', icon: 'phone'),
    TodayItem(key: 'trial', value: '${count('trial')}', text: tr('kishi sinov darsiga yozilgan'), target: 'crm.leads', icon: 'calendar'),
    TodayItem(key: 'enrolled', value: '${count('enrolled')}', text: tr("kishi o'quvchiga aylandi"), tone: count('enrolled') > 0 ? TodayTone.success : TodayTone.none, target: 'crm.leads', icon: 'academic-cap'),
  ];
}

/// O'quvchi va ota-ona (veb: StudentToday.vue): my/insights javobi; `upcoming` — o'quvchining yaqin darslari (crm/me).
List<TodayItem> studentToday(Map<String, dynamic> insights, {bool guardian = false, List<Map<String, dynamic>> upcoming = const <Map<String, dynamic>>[]}) {
  final cards = <TodayItem>[];
  final crm = asMap(insights['crm']);
  if (insights['crm'] is Map) {
    final balance = asInt(crm['balance']);
    final debt = balance < 0;
    cards.add(TodayItem(
      key: 'balance',
      // 3.51 (veb 2.131): balans 0 — «0 so'm» o'rniga holat; eski server (has_charges yo'q) — «Hammasi to'langan».
      value: balance != 0 ? money(balance.abs()) : (crm['has_charges'] == false ? '—' : '✓'),
      text: debt
          ? tr("to'lash kerak")
          : (balance > 0 ? tr("oldindan to'langan") : (crm['has_charges'] == false ? tr("Hisob-kitob hali yo'q") : tr("Hammasi to'langan"))),
      hint: debt ? tr("Onlayn to'lash mumkin") : '',
      tone: debt ? TodayTone.danger : (balance == 0 && crm['has_charges'] == false ? TodayTone.none : TodayTone.success),
      target: guardian ? 'child.payments' : 'pay',
      icon: 'wallet',
    ));
  }
  final testing = asMap(insights['testing']);
  if (insights['testing'] is Map) {
    final pending = asList(testing['pending'], 'pending').length;
    final average = testing['average_percent'];
    cards.add(TodayItem(
      key: 'tests',
      value: '$pending',
      text: guardian ? tr('ta test hali ishlanmagan') : tr('ta test ishlash kerak'),
      hint: average != null ? tr("O'rtacha natija: {0}%", <Object?>[number(asDouble(average))]) : (pending > 0 ? '' : tr('Hammasi ishlangan')),
      tone: pending > 0 ? TodayTone.warning : TodayTone.none,
      target: guardian ? 'child.tests' : 'my',
      icon: 'clipboard-list',
    ));
  }
  final lms = asMap(insights['lms']);
  if (insights['lms'] is Map) {
    final pending = asList(asMap(lms['assignments'])['pending'], 'pending');
    final overdue = pending.where((item) => item['overdue'] == true).length;
    cards.add(TodayItem(
      key: 'homework',
      value: '${pending.length}',
      text: tr('ta uy vazifasi topshirilmagan'),
      hint: overdue > 0 ? tr("{0} tasining muddati o'tgan", <Object?>[overdue]) : (pending.isEmpty ? tr('Hammasi bajarilgan') : ''),
      tone: overdue > 0 ? TodayTone.danger : (pending.isNotEmpty ? TodayTone.warning : TodayTone.success),
      target: guardian ? 'child.courses' : 'lms.my.assignments',
      icon: 'pencil',
    ));
  }
  final school = asMap(insights['school']);
  if (!guardian && upcoming.isNotEmpty) {
    final next = upcoming.first;
    final day = parseDate(next['date']);
    cards.add(TodayItem(
      key: 'next',
      value: asText(next['start']),
      text: tr('Keyingi dars: {0}', <Object?>[asText(next['group'])]),
      hint: <String>[if (day != null) weekdayName(day.weekday), if (asText(next['room']).isNotEmpty) asText(next['room'])].join(', '),
      icon: 'calendar',
    ));
  } else if (insights['crm'] is Map) {
    // Server 2.117: maktab darslari ham sanaladi (school.absences_30d) — ilgari faqat guruh darslari, maktabda
    // qoldirgan bo'lsa ham «0» chiqardi (veb bilan bir xil).
    final crmDays = asMap(crm['attendance_30d']);
    final schoolDays = asMap(school['absences_30d']);
    final absent = asInt(crmDays['absent']) + asInt(schoolDays['absent']);
    final excused = asInt(crmDays['excused']) + asInt(schoolDays['excused']);
    cards.add(TodayItem(
      key: 'attendance',
      value: '${absent + excused}',
      text: tr('marta darsga kelmagan (30 kun)'),
      hint: excused > 0 ? tr('{0} tasi sababli', <Object?>[excused]) : '',
      tone: absent > 0 ? TodayTone.warning : TodayTone.success,
      icon: 'calendar',
    ));
  } else if (insights['school'] is Map) {
    final absent = asInt(asMap(school['absence_totals'])['absent']);
    cards.add(TodayItem(
      key: 'school',
      value: '$absent',
      text: tr('ta dars qoldirilgan (maktab)'),
      tone: absent > 0 ? TodayTone.warning : TodayTone.success,
      target: guardian ? 'child.diary' : null,
      icon: 'book',
    ));
  }
  return cards.take(todayLimit).toList();
}

void _testingCards(List<TodayItem> cards, Map<String, dynamic> testing, bool present, {required bool mine}) {
  if (!present) return;
  final review = asInt(testing['needs_review']);
  if (review > 0) {
    cards.add(TodayItem(key: 'review', value: '$review', text: tr('ta varaqa tekshirishni kutmoqda'), tone: TodayTone.warning, target: 'scans', icon: 'camera'));
  }
  cards.add(TodayItem(
    key: 'exams',
    value: '${asInt(testing['open_exams'])}',
    text: mine ? tr('ta testingiz ochiq') : tr('ta test hozir ochiq'),
    hint: tr('7 kunda {0} ta natija', <Object?>[asInt(testing['finished_week'])]),
    target: 'exams',
    icon: 'clipboard-list',
  ));
}

/// Tezkor harakatlar (veb bosh sahifalari bilan bir xil tartib), ko'pi bilan 6 ta. Kalit — nav yorlig'i yoki maxsus amal
/// (`payment.take` — to'lov qabul qilish, `pay` — onlayn to'lash).
List<QuickAction> quickActions(String role, bool Function(String permission) can, {bool debt = false, int pendingTests = 0}) {
  final list = <QuickAction>[];
  switch (role) {
    case 'director':
    case 'admin':
      if (can('crm')) {
        if (can('take_payments')) list.add(QuickAction(key: 'payment.take', label: tr("To'lov qabul qilish"), hint: tr('Naqd, karta yoki Click/Payme'), icon: 'banknote', primary: true));
        if (can('students')) list.add(QuickAction(key: 'students', label: tr("O'quvchilar"), hint: tr('Qidirish va karta'), icon: 'academic-cap'));
        if (can('attendance')) list.add(QuickAction(key: 'attendance', label: tr('Davomat qilish'), hint: tr("Bugungi darslar bo'yicha"), icon: 'check-circle'));
        if (can('leads')) list.add(QuickAction(key: 'crm.leads', label: tr('Murojaatlar'), hint: tr('Yangi lidlarga javob berish'), icon: 'columns'));
      } else if (can('students')) {
        list.add(QuickAction(key: 'students', label: tr("O'quvchilar"), icon: 'academic-cap', primary: true));
      }
      if (can('testing')) list.add(QuickAction(key: 'exams', label: tr('Test yaratish'), hint: tr("Onlayn yoki qog'oz"), icon: 'clipboard-list'));
      if (can('scan')) list.add(QuickAction(key: 'scanner', label: tr('Varaqa tekshirish'), hint: tr('Kamera bilan'), icon: 'camera'));
      if (can('lms_staff')) list.add(QuickAction(key: 'lms.questions', label: tr("O'quvchi savollari"), icon: 'question'));
    case 'teacher':
      if (can('attendance')) list.add(QuickAction(key: 'attendance', label: tr('Davomat qilish'), hint: tr('Kim keldi, kim kelmadi'), icon: 'check-circle', primary: true));
      if (can('journal')) list.add(QuickAction(key: 'school.journal', label: tr('Jurnal'), hint: tr('Baho va davomat'), icon: 'pen-line', primary: !list.any((item) => item.primary)));
      if (can('lms_staff')) list.add(QuickAction(key: 'lms.questions', label: tr('Savollarga javob berish'), icon: 'question'));
      if (can('lms_staff')) list.add(QuickAction(key: 'lms.announcements', label: tr("E'lon yozish"), hint: tr("Kurs o'quvchilariga"), icon: 'megaphone'));
      if (can('testing')) list.add(QuickAction(key: 'exams', label: tr('Test yaratish'), hint: tr("Onlayn yoki qog'oz"), icon: 'clipboard-list'));
      if (can('scan')) list.add(QuickAction(key: 'scanner', label: tr('Varaqa tekshirish'), icon: 'camera'));
      if (list.isEmpty && can('students')) list.add(QuickAction(key: 'students', label: tr("O'quvchilarim"), icon: 'academic-cap', primary: true));
    case 'cashier':
      // CRMsiz (maktab + LMS) — faqat kartaga o'tkazmalar: to'lov qabul qilish va qarzdorlar CRM sahifalari.
      if (can('crm')) {
        list.add(QuickAction(key: 'payment.take', label: tr("To'lov qabul qilish"), hint: tr("O'quvchini toping va summani yozing"), icon: 'banknote', primary: true));
        list.add(QuickAction(key: 'crm.debtors', label: tr('Qarzdorlar'), hint: tr('Eslatma yuborish'), icon: 'warning'));
      }
      if (can('p2p')) list.add(QuickAction(key: 'pay.p2p', label: tr("Kartaga o'tkazmalar"), hint: tr('Tasdiqlash va biriktirish'), icon: 'card', primary: !can('crm')));
      if (can('crm')) list.add(QuickAction(key: 'crm.payments', label: tr('Kassa'), hint: tr("Bugungi to'lovlar"), icon: 'wallet'));
    case 'marketer':
      list.add(QuickAction(key: 'crm.leads', label: tr('Murojaatlarga javob berish'), hint: tr("Yangi lidlar ro'yxati"), icon: 'columns', primary: true));
      if (can('callcenter')) list.add(QuickAction(key: 'crm.callcenter', label: tr('Call markazi'), icon: 'headphones'));
      if (can('tasks')) list.add(QuickAction(key: 'crm.tasks', label: tr('Topshiriqlar'), icon: 'list-checks'));
    case 'student':
      if (can('testing')) list.add(QuickAction(key: 'my', label: pendingTests > 0 ? tr('Testni boshlash') : tr('Testlarim'), icon: 'clipboard-list', primary: pendingTests > 0));
      if (can('lms')) list.add(QuickAction(key: 'lms.my.courses', label: tr('Kurslarim'), hint: tr('Darslarni davom ettirish'), icon: 'book'));
      if (can('lms')) list.add(QuickAction(key: 'lms.my.assignments', label: tr('Uy vazifalari'), icon: 'pencil'));
      if (can('school')) list.add(QuickAction(key: 'school.diary', label: tr('Kundalik'), hint: tr('Baholar va dars jadvali'), icon: 'pen-line'));
      if (can('crm')) list.add(QuickAction(key: 'pay', label: debt ? tr("To'lash") : tr("Onlayn to'lov"), icon: 'wallet', primary: debt && !list.any((item) => item.primary)));
      if (can('fun')) list.add(QuickAction(key: 'fun.labs', label: tr('Laboratoriya'), hint: tr('Virtual tajribalar'), icon: 'science'));
    case 'guardian':
      if (can('crm')) list.add(QuickAction(key: 'pay', label: debt ? tr("To'lov qilish") : tr("To'lov va davomat"), hint: debt ? tr("Onlayn to'lov") : '', icon: 'wallet', primary: debt));
      if (can('school')) list.add(QuickAction(key: 'child.diary', label: tr('Kundalik'), hint: tr('Baholar va uy vazifasi'), icon: 'pen-line'));
      if (can('testing')) list.add(QuickAction(key: 'child.tests', label: tr('Test natijalari'), icon: 'clipboard-list'));
      if (can('lms')) list.add(QuickAction(key: 'child.courses', label: tr('Kurslar'), hint: tr("O'zlashtirish"), icon: 'book'));
      // 3.22 (server 2.54–2.55): dars hisobotlari va uyda mashq.
      if (can('crm')) list.add(QuickAction(key: 'child.lessons', label: tr('Dars hisobotlari'), hint: tr('Mavzu va uy vazifasi'), icon: 'book'));
      if (can('crm')) list.add(QuickAction(key: 'child.practice', label: tr('Uyda mashq'), icon: 'check-circle'));
      if (can('crm')) list.add(QuickAction(key: 'child.booking', label: tr('Yakka darslar'), icon: 'calendar'));
  }
  return list.take(6).toList();
}

/// Direktor/administrator hero faktlari (veb: ManagerHome heroFacts).
List<HeroFact> managerFacts(Map<String, dynamic> overview, {Map<String, dynamic> dashboard = const <String, dynamic>{}, List<Map<String, dynamic>> lessons = const <Map<String, dynamic>>[]}) {
  final facts = <HeroFact>[];
  if (overview['crm'] is Map) {
    facts.add(HeroFact('${lessons.length}', tr('ta dars bugun')));
    final debtors = asInt(asMap(dashboard['counters'])['debtors'] ?? asMap(overview['crm'])['debtors']);
    facts.add(HeroFact('$debtors', tr("o'quvchining qarzi bor"), tone: debtors > 0 ? TodayTone.danger : TodayTone.success));
  } else if (overview['testing'] is Map) {
    final testing = asMap(overview['testing']);
    facts.add(HeroFact('${asInt(testing['open_exams'])}', tr('ta test hozir ochiq')));
    if (asInt(testing['needs_review']) > 0) facts.add(HeroFact('${asInt(testing['needs_review'])}', tr('ta varaqa tekshirishni kutmoqda'), tone: TodayTone.warning));
  }
  return facts;
}

/// O'qituvchi hero faktlari (veb: TeacherHome heroFacts).
List<HeroFact> teacherFacts(Map<String, dynamic> overview, {List<Map<String, dynamic>> lessons = const <Map<String, dynamic>>[], DateTime? now}) {
  final facts = <HeroFact>[];
  final total = lessonTotal(overview, lessons);
  final upcoming = upcomingLessons(lessons, now: now);
  final next = upcoming.isEmpty ? null : upcoming.first;
  if (next != null) {
    final at = now ?? DateTime.now();
    final live = _minutes(next['start']) <= at.hour * 60 + at.minute;
    final group = asText(asMap(next['group'])['name']);
    facts.add(HeroFact(live ? '${asText(next['start'])}–${asText(next['end'])}' : asText(next['start']),
        live ? tr('hozir: {0}', <Object?>[group]) : tr('keyingisi: {0}', <Object?>[group])));
  } else if (total > 0 && lessons.isNotEmpty) {
    facts.add(HeroFact('$total', tr("ta dars bugun o'tdi")));
  } else if (overview['crm'] is Map || overview['school'] is Map) {
    facts.add(HeroFact('$total', tr('ta darsingiz bor bugun')));
  }
  if (asInt(asMap(overview['lms'])['to_grade']) > 0) {
    facts.add(HeroFact('${asInt(asMap(overview['lms'])['to_grade'])}', tr('ta uy vazifasini baholash kerak'), tone: TodayTone.warning));
  }
  return facts;
}

/// Kassir hero faktlari.
List<HeroFact> cashierFacts(Map<String, dynamic> payments, Map<String, dynamic> debtors) {
  final summary = asMap(payments['summary']);
  final debtorCount = asInt(debtors['count']);
  return <HeroFact>[
    HeroFact(money(asInt(summary['amount'])), tr('bugun qabul qilindi'), tone: asInt(summary['count']) > 0 ? TodayTone.success : TodayTone.none),
    HeroFact('$debtorCount', tr("o'quvchining qarzi bor"), tone: debtorCount > 0 ? TodayTone.danger : TodayTone.success),
  ];
}

/// O'quvchi va ota-ona hero faktlari (veb: lib/studentHero.js): qarz → test → muddati o'tgan vazifa → keyingi dars.
List<HeroFact> studentFacts(Map<String, dynamic> insights, {bool guardian = false, List<Map<String, dynamic>> upcoming = const <Map<String, dynamic>>[]}) {
  final facts = <HeroFact>[];
  final crm = asMap(insights['crm']);
  if (insights['crm'] is Map) {
    final balance = asInt(crm['balance']);
    facts.add(balance < 0
        ? HeroFact(money(balance.abs()), tr("to'lash kerak"), tone: TodayTone.danger)
        : HeroFact(tr("Qarz yo'q"), '', tone: TodayTone.success));
  }
  final pending = asList(asMap(insights['testing'])['pending'], 'pending').length;
  if (pending > 0) {
    facts.add(HeroFact('$pending', guardian ? tr('ta test hali ishlanmagan') : tr('ta test ishlash kerak'), tone: TodayTone.warning));
  }
  final overdue = asList(asMap(asMap(insights['lms'])['assignments'])['pending'], 'pending').where((item) => item['overdue'] == true).length;
  if (overdue > 0 && facts.length < 2) facts.add(HeroFact('$overdue', tr("uy vazifasining muddati o'tgan"), tone: TodayTone.danger));
  if (upcoming.isNotEmpty && facts.length < 2) {
    facts.add(HeroFact(asText(upcoming.first['start']), tr('keyingi dars: {0}', <Object?>[asText(upcoming.first['group'])])));
  }
  return facts.take(2).toList();
}

/// Direktor «Diqqat talab qiladi» (veb: ManagerHome attention).
List<AttentionItem> managerAttention(Map<String, dynamic> overview, {Map<String, dynamic> dashboard = const <String, dynamic>{}}) {
  final list = <AttentionItem>[];
  final crm = asMap(overview['crm']);
  final counters = asMap(dashboard['counters']);
  if (overview['crm'] is Map) {
    list.add(AttentionItem(key: 'overdue', tone: 'danger', count: asInt(dashboard['tasks_overdue']), text: tr("topshiriqning muddati o'tgan"), target: 'crm.tasks'));
    final debtors = asInt(counters['debtors'] ?? crm['debtors']);
    list.add(AttentionItem(
      key: 'debtors',
      tone: 'danger',
      count: debtors,
      text: tr("o'quvchining qarzi bor"),
      hint: debtors > 0 ? tr('Jami: {0}', <Object?>[money(asInt(counters['debt_total'] ?? crm['debt_total']))]) : '',
      target: 'crm.debtors',
    ));
    list.add(AttentionItem(key: 'leads', tone: 'warning', count: asInt(crm['open_leads']), text: tr('ta murojaat javob kutmoqda'), target: 'crm.leads'));
    list.add(AttentionItem(key: 'trial', tone: 'info', count: asInt(counters['trial']), text: tr("o'quvchi sinov darsida"), hint: tr("Guruhga o'tkazishni unutmang"), target: 'students'));
    list.add(AttentionItem(key: 'birthdays', tone: 'info', count: asRawList(dashboard['birthdays']).length, text: tr("o'quvchining bugun tug'ilgan kuni")));
  }
  final testing = asMap(overview['testing']);
  if (asInt(testing['needs_review']) > 0) {
    list.add(AttentionItem(key: 'review', tone: 'warning', count: asInt(testing['needs_review']), text: tr('ta varaqa tekshirishni kutmoqda'), target: 'scans'));
  }
  final grade = asInt(asMap(overview['lms'])['to_grade']);
  if (grade > 0) list.add(AttentionItem(key: 'grade', tone: 'warning', count: grade, text: tr('ta uy vazifasi baholanmagan'), target: 'lms.questions'));
  return sortAttention(list);
}

/// O'qituvchi «Diqqat talab qiladi» (veb: TeacherHome attention).
List<AttentionItem> teacherAttention(Map<String, dynamic> overview) {
  return sortAttention(<AttentionItem>[
    AttentionItem(key: 'grade', tone: 'warning', count: asInt(asMap(overview['lms'])['to_grade']), text: tr('ta uy vazifasini baholash kerak'), target: 'lms.questions'),
    AttentionItem(key: 'review', tone: 'warning', count: asInt(asMap(overview['testing'])['needs_review']), text: tr('ta varaqa tekshirishni kutmoqda'), target: 'scans'),
    AttentionItem(key: 'tasks', tone: 'danger', count: asInt(asMap(overview['crm'])['tasks_today']), text: tr('ta topshiriq bajarilishi kerak'), target: 'crm.tasks'),
    AttentionItem(key: 'trial', tone: 'info', count: asInt(asMap(overview['crm'])['trial']), text: tr("o'quvchi sinov darsida"), target: 'students'),
  ]);
}

/// Salomlashish soatga qarab (veb: HomeHeader).
String greetingFor(DateTime now) => now.hour < 11 ? tr('Xayrli tong') : (now.hour < 18 ? tr('Xayrli kun') : tr('Xayrli kech'));

/// «Familiya Ism Otasining ismi» → ism.
String firstNameOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) return '';
  return parts.length > 1 ? parts[1] : parts.first;
}
