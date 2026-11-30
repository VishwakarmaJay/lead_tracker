import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_launcher.dart';

void main() {
  test('dialer uses the normalised number when there is one', () async {
    final opener = FakeOpener();
    await opener.launcher.openDialer(
      phone: '98765 43210',
      normalizedPhone: '+919876543210',
    );
    expect(opener.opened.single.toString(), 'tel:+919876543210');
  });

  test('dialer falls back to the typed number without spaces', () async {
    final opener = FakeOpener();
    await opener.launcher.openDialer(phone: '(022) 2345-6789 ext');
    expect(opener.opened.single.toString(), 'tel:02223456789');
  });

  test('dialer refuses a number with no digits', () async {
    final opener = FakeOpener();
    expect(await opener.launcher.openDialer(phone: 'n/a'), isFalse);
    expect(opener.opened, isEmpty);
  });

  test('WhatsApp opens wa.me with digits only', () async {
    final opener = FakeOpener();
    await opener.launcher.openWhatsApp('+919876543210');
    expect(opener.opened.single.toString(), 'https://wa.me/919876543210');
  });

  test('email opens a mailto link', () async {
    final opener = FakeOpener();
    await opener.launcher.openEmail(' asha@pixelworks.in ');
    expect(opener.opened.single.toString(), 'mailto:asha@pixelworks.in');
    expect(await opener.launcher.openEmail('  '), isFalse);
  });

  test('website adds https and only opens web links', () async {
    final opener = FakeOpener();
    await opener.launcher.openWebsite('pixelworks.in');
    await opener.launcher.openWebsite('http://shah.example/about');
    expect(opener.opened.map((u) => u.toString()), [
      'https://pixelworks.in',
      'http://shah.example/about',
    ]);
    expect(await opener.launcher.openWebsite('javascript://alert(1)'), isFalse);
    expect(await opener.launcher.openWebsite('file:///sdcard/x'), isFalse);
    expect(await opener.launcher.openWebsite(''), isFalse);
    expect(opener.opened, hasLength(2));
  });

  test('reports when no app could open the link', () async {
    final opener = FakeOpener(succeeds: false);
    expect(await opener.launcher.openDialer(phone: '9876543210'), isFalse);
  });
}
