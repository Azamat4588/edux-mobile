import 'package:edux/core/design.dart';
import 'package:edux/core/format.dart';
import 'package:edux/core/home_today.dart';
import 'package:edux/core/i18n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('direktor: CRM bo\'yicha 4 ta karta, qarzdorlar qizil', () {
    final cards = managerToday(
      <String, dynamic>{
        'crm': <String, dynamic>{'debtors': 3, 'debt_total': 450000, 'income_today': 1200000, 'new_leads_today': 2, 'open_leads': 5, 'tasks_today': 1},
        'testing': <String, dynamic>{'open_exams': 2, 'finished_week': 10, 'needs_review': 4},
      },
      lessons: <Map<String, dynamic>>[
        <String, dynamic>{'status': 'done', 'start': '09:00', 'group': <String, dynamic>{'name': 'A1'}},
        <String, dynamic>{'status': 'planned', 'start': '14:00', 'end': '15:30', 'group': <String, dynamic>{'name': 'B2'}},
      ],
      now: DateTime(2026, 12, 31, 10, 0),
    );
    expect(cards.map((card) => card.key).toList(), <String>['debtors', 'income', 'lessons', 'leads']);
    expect(cards.first.tone, TodayTone.danger);
    expect(cards.first.value, '3');
    expect(cards.first.target, 'crm.debtors');
    expect(cards[2].hint, contains('14:00'));
    expect(cards[3].tone, TodayTone.warning);
  });

  test('direktor CRMsiz: testlar va varaqalar', () {
    final cards = managerToday(<String, dynamic>{'testing': <String, dynamic>{'open_exams': 1, 'finished_week': 0, 'needs_review': 2}});
    expect(cards.map((card) => card.key).toList(), <String>['review', 'exams']);
  });

  test('kassir va marketolog', () {
    final cashier = cashierToday(<String, dynamic>{'summary': <String, dynamic>{'amount': 300000, 'count': 2}}, <String, dynamic>{'count': 0, 'total_debt': 0});
    expect(cashier.first.tone, TodayTone.success);
    expect(cashier.last.tone, TodayTone.success);
    final marketer = marketerToday(<String, dynamic>{'new': 4, 'enrolled': 1});
    expect(marketer.map((card) => card.value).toList(), <String>['4', '0', '0', '1']);
  });

  test('o\'quvchi: qarz, testlar, uy vazifasi, keyingi dars', () {
    final cards = studentToday(
      <String, dynamic>{
        'crm': <String, dynamic>{'balance': -150000, 'attendance_30d': <String, dynamic>{'absent': 1}},
        'testing': <String, dynamic>{'pending': <dynamic>[1, 2], 'average_percent': null},
        'lms': <String, dynamic>{'assignments': <String, dynamic>{'pending': <dynamic>[<String, dynamic>{'overdue': true}]}},
      },
      upcoming: <Map<String, dynamic>>[<String, dynamic>{'start': '15:00', 'group': 'IELTS', 'date': '2026-10-23'}],
    );
    expect(cards.map((card) => card.key).toList(), <String>['balance', 'tests', 'homework', 'next']);
    expect(cards.first.tone, TodayTone.danger);
    expect(cards[2].tone, TodayTone.danger);
    final guardian = studentToday(<String, dynamic>{'crm': <String, dynamic>{'balance': 0, 'attendance_30d': <String, dynamic>{'absent': 0}}}, guardian: true);
    expect(guardian.map((card) => card.key).toList(), <String>['balance', 'attendance']);
    expect(guardian.first.target, 'child.payments');
    // 3.51: balans 0 — holat matni (has_charges bo'lmasa eski server: «Hammasi to'langan»).
    expect(guardian.first.text, "Hammasi to'langan");
    final fresh = studentToday(<String, dynamic>{'crm': <String, dynamic>{'balance': 0, 'has_charges': false}});
    expect(<String>[fresh.first.value, fresh.first.text], <String>['—', "Hisob-kitob hali yo'q"]);
    expect(fresh.first.tone, TodayTone.none);
    // Server 2.117: maktabda qoldirilgan darslar ham sanaladi, sababli alohida yoziladi.
    final mixed = studentToday(<String, dynamic>{
      'crm': <String, dynamic>{'balance': 0, 'attendance_30d': <String, dynamic>{'absent': 0, 'excused': 0}},
      'school': <String, dynamic>{'absences_30d': <String, dynamic>{'absent': 2, 'excused': 1, 'late': 3}},
    }, guardian: true);
    final attendance = mixed.firstWhere((card) => card.key == 'attendance');
    expect(attendance.value, '3');
    expect(attendance.tone, TodayTone.warning);
    expect(attendance.hint, isNotEmpty);
  });

  test("o'qituvchi: maktab darslari ikki marta sanalmaydi, keyingi dars vaqt bo'yicha", () {
    final overview = <String, dynamic>{
      'crm': <String, dynamic>{'active_students': 0, 'trial': 0},
      'school': <String, dynamic>{'lessons_today': 2},
    };
    // crm/timetable maktab darslarini ham qaytaradi: 2 ta dars — 2 (ilgari 4).
    final lessons = <Map<String, dynamic>>[
      <String, dynamic>{'kind': 'school', 'status': 'planned', 'start': '08:00', 'end': '08:45', 'group': <String, dynamic>{'name': 'M-11'}},
      <String, dynamic>{'kind': 'school', 'status': 'planned', 'start': '08:55', 'end': '09:40', 'group': <String, dynamic>{'name': 'M-11'}},
    ];
    final morning = teacherToday(overview, lessons: lessons, now: DateTime(2026, 12, 31, 8, 30));
    expect(morning.first.value, '2');
    expect(morning.map((card) => card.key), isNot(contains('students'))); // o'z guruhi yo'q
    final live = teacherFacts(overview, lessons: lessons, now: DateTime(2026, 12, 31, 8, 30));
    expect(live.first.value, '08:00–08:45');
    final later = teacherFacts(overview, lessons: lessons, now: DateTime(2026, 12, 31, 12, 20));
    expect(later.first.value, '2'); // ikkalasi o'tdi
    expect(upcomingLessons(lessons, now: DateTime(2026, 12, 31, 8, 50)).length, 1);
    // CRM yo'q: son maktab jadvalidan.
    expect(lessonTotal(<String, dynamic>{'school': <String, dynamic>{'lessons_today': 5}}, const <Map<String, dynamic>>[]), 5);
  });

  test("direktor: maktab darslari o'z kartasida, dars kartasida faqat guruh darslari", () {
    final lessons = <Map<String, dynamic>>[
      <String, dynamic>{'kind': 'crm', 'status': 'planned', 'start': '14:00', 'end': '15:30', 'group': <String, dynamic>{'name': 'IELTS'}},
      <String, dynamic>{'kind': 'school', 'status': 'planned', 'start': '08:00', 'end': '08:45', 'group': <String, dynamic>{'name': 'M-11'}},
    ];
    final cards = managerToday(<String, dynamic>{
      'crm': <String, dynamic>{'new_leads_today': 0, 'open_leads': 0},
      'school': <String, dynamic>{'lessons_today': 1, 'year': '2026–2027'},
    }, lessons: lessons, now: DateTime(2026, 12, 31, 12, 0));
    final lesson = cards.firstWhere((card) => card.key == 'lessons');
    expect(lesson.value, '1');
    expect(cards.firstWhere((card) => card.key == 'school').value, '1');
    // Maktabsiz markazda — hammasi bitta kartada.
    final center = managerToday(<String, dynamic>{'crm': <String, dynamic>{}}, lessons: lessons.take(1).toList(), now: DateTime(2026, 12, 31, 16, 0));
    expect(center.firstWhere((card) => card.key == 'lessons').value, '1');
  });

  test("tushum foizi: o'tgan oyning shu kunigacha (teng davr)", () {
    final cards = managerToday(
      <String, dynamic>{'crm': <String, dynamic>{'income_today': 0}},
      dashboard: <String, dynamic>{
        'month': <String, dynamic>{'income': 300000, 'previous_to_date': 200000},
        'series': <dynamic>[<String, dynamic>{'income': 5000000}, <String, dynamic>{'income': 300000}],
      },
    );
    final income = cards.firstWhere((card) => card.key == 'income');
    expect(income.delta, 50); // 300 000 / 200 000 (oylik qatordan −94% chiqardi)
  });

  test('tezkor harakatlar: ko\'pi bilan 6 ta, asosiysi birinchi', () {
    final all = <String>{'crm', 'take_payments', 'students', 'attendance', 'leads', 'testing', 'scan', 'lms_staff'};
    final actions = quickActions('director', all.contains);
    expect(actions.length, 6);
    expect(actions.first.key, 'payment.take');
    expect(actions.first.primary, isTrue);
    final student = quickActions('student', <String>{'testing', 'crm'}.contains, debt: true);
    expect(student.map((item) => item.key).toList(), <String>['my', 'pay']);
    expect(student.last.primary, isTrue);
  });

  test('notPassedLessons: bugun tugagan dars chiqarib tashlanadi, ertangi qoladi', () {
    final lessons = <Map<String, dynamic>>[
      <String, dynamic>{'date': '2027-01-01', 'start': '09:00', 'end': '10:30', 'group': 'A'},
      <String, dynamic>{'date': '2027-01-01', 'start': '15:00', 'end': '16:30', 'group': 'B'},
      <String, dynamic>{'date': '2027-01-04', 'start': '09:00', 'end': '10:30', 'group': 'A'},
    ];
    final left = notPassedLessons(lessons, now: DateTime(2027, 1, 1, 12, 40));
    expect(left.map((l) => l['group']).toList(), <String>['B', 'A']);
    expect(notPassedLessons(lessons, now: DateTime(2027, 1, 1, 17)).length, 1);
    expect(studentToday(<String, dynamic>{}, upcoming: left).any((c) => c.key == 'next' && c.value == '15:00'), isTrue);
  });

  test('cashierToday: kassa qoldig\'i va smena (veb 2.120)', () {
    final cards = cashierToday(<String, dynamic>{'summary': <String, dynamic>{'amount': 0, 'count': 0}}, <String, dynamic>{'count': 0},
        cash: <String, dynamic>{'accounts': <Object?>[<String, dynamic>{'name': 'Naqd', 'balance': 5000000, 'open_shift': <String, dynamic>{'id': 1}}, <String, dynamic>{'name': 'Karta', 'balance': 3663000}], 'pending': <Object?>[]});
    final cash = cards.firstWhere((c) => c.key == 'cash');
    expect(cash.value, money(8663000));
    expect(cash.hint, tr('Smena ochiq: {0}', <Object?>['Naqd']));
    expect(cashierToday(<String, dynamic>{}, <String, dynamic>{}).any((c) => c.key == 'cash'), isFalse);
  });
}
