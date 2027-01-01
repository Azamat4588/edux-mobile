import 'package:edux/features/student/diary_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("to'liq ta'til haftasi: barcha kunlar chorakdan tashqarida va darssiz", () {
    Map<String, dynamic> day(bool inTerm, [List<dynamic> items = const <dynamic>[]]) =>
        <String, dynamic>{'in_term': inTerm, 'items': items};
    expect(isHolidayWeek(List<Map<String, dynamic>>.generate(6, (_) => day(false))), isTrue);
    expect(isHolidayWeek(<Map<String, dynamic>>[day(false), day(true)]), isFalse);
    expect(isHolidayWeek(<Map<String, dynamic>>[day(false, <dynamic>[<String, dynamic>{'subject': 'Fizika'}])]), isFalse);
    expect(isHolidayWeek(<Map<String, dynamic>>[]), isFalse);
  });
}
