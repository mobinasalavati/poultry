import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

/// Creates static hosting metadata from an already signed APK.
Future<void> main(List<String> arguments) async {
  try {
    final options = <String, String>{};
    for (var i = 0; i < arguments.length; i += 2) {
      if (i + 1 >= arguments.length || !arguments[i].startsWith('--')) {
        throw const FormatException('Expected --option value pairs.');
      }
      options[arguments[i].substring(2)] = arguments[i + 1];
    }
    final apk = File(options['apk'] ?? '');
    final uri = Uri.parse(options['url'] ?? '');
    final versionCode = int.tryParse(options['version-code'] ?? '') ?? 0;
    final versionName = options['version-name'] ?? '';
    final output = options['output'] ?? '';
    if (!apk.existsSync() ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        versionCode <= 0 ||
        versionName.trim().isEmpty ||
        versionName.length > 80 ||
        output.isEmpty) {
      throw const FormatException(
        'Provide --apk, --url (HTTPS), --version-code, --version-name and --output.',
      );
    }
    final length = await apk.length();
    if (File(output).absolute.uri.normalizePath() ==
        apk.absolute.uri.normalizePath()) {
      throw const FormatException('The output must not overwrite the APK.');
    }
    if (length <= 0 || length > 512 * 1024 * 1024) {
      throw const FormatException('Unsupported APK size.');
    }
    final sink = Sha256().toSync().newHashSink();
    await for (final bytes in apk.openRead()) {
      sink.add(bytes);
    }
    sink.close();
    final digest = await sink.hash();
    final manifest = {
      'versionCode': versionCode,
      'versionName': versionName,
      'apkUrl': uri.toString(),
      'sha256': digest.bytes
          .map((value) => value.toRadixString(16).padLeft(2, '0'))
          .join(),
      'sizeBytes': length,
    };
    await File(output).writeAsString(
      '${const JsonEncoder.withIndent('  ').convert(manifest)}\n',
    );
    stdout.writeln('Update manifest written to $output');
  } on Object catch (error) {
    stderr.writeln('Cannot create update manifest: $error');
    exitCode = 1;
  }
}
