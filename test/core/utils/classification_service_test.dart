// test/core/utils/classification_service_test.dart
import 'package:kopit/core/enums/clip_type.dart';
import 'package:kopit/core/utils/classification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ML Kit has no platform plugin in unit tests; classify() falls back to regex.
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = ClassificationService();

  // Obviously fake values, built in pieces so secret scanners don't trip on them.
  final sensitive = <String, String>{
    'PEM private key':
        '-----BEGIN RSA PRIVATE KEY-----\nMIIEFAKEFAKEFAKE\n-----END RSA PRIVATE KEY-----',
    'OpenSSH private key':
        '-----BEGIN OPENSSH PRIVATE KEY-----\nb3BlbnNzaC1rZXktFAKE\n-----END OPENSSH PRIVATE KEY-----',
    'AWS access key id': 'AKIA${'FAKE' * 4}',
    'AWS temp key id': 'ASIA${'EXAMPLE0' * 2}',
    'GitHub classic token': 'ghp_${'a1B2c3D4e5' * 4}',
    'GitHub fine-grained token': 'github_pat_${'11FAKE0000' * 3}',
    'Stripe secret key': 'sk_live_${'fakefake12' * 3}',
    'Stripe test key': 'sk_test_${'fakefake12' * 3}',
    'Stripe restricted key': 'rk_live_${'fakefake12' * 3}',
    'Google API key': 'AIza${'FakeKey_12' * 3}abcde',
    'Slack token': 'xoxb-${'0000000000'}-fakefakefake',
    'OpenAI key': 'sk-proj-${'fakeFAKE00' * 3}',
    'Anthropic key': 'sk-ant-api03-${'fakeFAKE00' * 3}',
    'JWT':
        'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJmYWtlIn0.ZmFrZXNpZ25hdHVyZWZha2U',
    'token inside a command': 'export GITHUB_TOKEN=ghp_${'a1B2c3D4e5' * 4}',
    'password-like': 'Tr0ub4dor&3',
    'password-like, no symbol': 'hunter2Hunter',
    'password-like, max length': 'aB3!' * 32,
    'high-entropy lower+digit': 'k3j9x0q2m7v8b1n4z6c5w8',
    'hex secret': '9f86d081884c7d659a2feaa0c55ad015',
    'OTP': '482913',
  };

  final notSensitive = <String, String>{
    'sentence': 'Pick up milk and eggs on the way home.',
    'short word': 'hello',
    'plain word with punctuation': 'Wonderful!',
    'number': '3.14159',
    'long number': '1234567890123',
    'URL': 'https://example.com/Path1?q=Search',
    'www URL': 'www.Example.com/page1',
    'domain': 'MyDomain.com',
    'email': 'Jane.Doe42@example.com',
    'phone': '+62 812-3456-7890',
    'hex colour': '#FF00aa',
    'rgb colour': 'rgb(12, 34, 56)',
    'address': '1600 Amphitheatre Parkway, Mountain View, CA',
    'code with spaces': 'final int count = items.length; // Total1',
    'file path': '/Users/Jane/Documents/Report2024.pdf',
    'long lowercase identifier': 'this_is_a_very_long_identifier_name',
    'repetitive token': 'ab12ab12ab12ab12ab12ab12',
    'BTC address': '1A1zP1eP5QGefi2DMPTfTL5SLmv7DivfNa',
  };

  sensitive['URL with password'] = 'https://admin:Hunter2pass@db.example.com/app';
  sensitive['user:password@host'] = 'deploy:s3cretPass@example.com';

  group('sensitive', () {
    sensitive.forEach((name, value) {
      test(name, () async {
        expect((await service.classify(value)).isSensitive, isTrue, reason: value);
      });
    });
  });

  group('not sensitive', () {
    notSensitive.forEach((name, value) {
      test(name, () async {
        expect((await service.classify(value)).isSensitive, isFalse, reason: value);
      });
    });
  });

  test('keeps the detected type when marking a clip sensitive', () async {
    final result = await service.classify('https://example.com/?key=AIza${'FakeKey_12' * 3}abcde');
    expect(result.type, ClipType.url);
    expect(result.isSensitive, isTrue);
  });

  test('crypto addresses stay public', () async {
    final result = await service.classify('0x${'ab12' * 10}');
    expect(result.type, ClipType.crypto);
    expect(result.isSensitive, isFalse);
  });
}
