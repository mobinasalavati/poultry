import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/security/pin_service.dart';

void main() {
  late PinService service;

  setUp(() {
    service = PinService();
  });

  test('same PIN verifies with its stored salt and hash', () async {
    final stored = await service.create('۱۲۳۴');

    expect(await service.verify('۱۲۳۴', stored), isTrue);
  });

  test('Latin and Persian digits normalize to the same PIN', () async {
    final stored = await service.create('۱۲۳۴');

    expect(await service.verify('1234', stored), isTrue);
  });

  test('different PIN does not verify', () async {
    final stored = await service.create('۱۲۳۴');

    expect(await service.verify('۱۲۳۵', stored), isFalse);
  });

  test('two creations use different salts', () async {
    final first = await service.create('۱۲۳۴');
    final second = await service.create('۱۲۳۴');

    expect(first.saltBase64, isNot(second.saltBase64));
  });

  test('PIN shorter than four digits is rejected', () async {
    try {
      await service.create('۱۲۳');
      fail('Expected a short PIN to be rejected');
    } on PinValidationException {
      // Expected validation failure.
    }
  });

  test('non-numeric PIN is rejected', () async {
    try {
      await service.create('12a4');
      fail('Expected a non-numeric PIN to be rejected');
    } on PinValidationException {
      // Expected validation failure.
    }
  });
}
