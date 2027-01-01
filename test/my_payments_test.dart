import 'package:edux/features/student/my_payments_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('balans 0: hisob-kitob bor yoki yo\'qligiga qarab holat matni', () {
    expect(MyPaymentsPage.zeroBalanceText(true), "Hammasi to'langan");
    expect(MyPaymentsPage.zeroBalanceText(false), "Hisob-kitob hali yo'q");
  });

  test("hisob nomi: guruh, izoh, so'ng umumiy nom", () {
    expect(MyPaymentsPage.chargeTitle(<String, dynamic>{'group': <String, dynamic>{'name': 'ING-5'}}), 'ING-5');
    expect(MyPaymentsPage.chargeTitle(<String, dynamic>{'description': 'Kitob'}), 'Kitob');
    expect(MyPaymentsPage.chargeTitle(<String, dynamic>{}), "O'qish to'lovi");
  });
}
