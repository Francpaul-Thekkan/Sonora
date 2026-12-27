import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';

import '../models/apollo_models.dart';

/// Reads and writes Apollo Music's `apollo_backup_*.zip` (`backup.json`) format.
class BackupService {
  static ApolloBackup parseBytes(List<int> bytes, {required bool isZip}) {
    late final String jsonText;
    if (isZip) {
      final archive = ZipDecoder().decodeBytes(bytes);
      final entry = archive.files.firstWhere(
        (f) => f.isFile && f.name.endsWith('backup.json'),
        orElse: () => throw const FormatException(
          'No backup.json found inside the selected zip archive.',
        ),
      );
      jsonText = utf8.decode(entry.content as List<int>);
    } else {
      jsonText = utf8.decode(bytes);
    }

    final decoded = jsonDecode(jsonText);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup.json root object.');
    }
    return ApolloBackup.fromJson(decoded);
  }

  static Future<File> exportZip(ApolloBackup backup) async {
    final jsonBytes = utf8.encode(
      const JsonEncoder.withIndent('  ').convert(backup.toJson()),
    );
    final archive = Archive()
      ..addFile(ArchiveFile('backup.json', jsonBytes.length, jsonBytes));
    final zipBytes = ZipEncoder().encode(archive);

    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File('${dir.path}/apollo_backup_$stamp.zip');
    return file.writeAsBytes(zipBytes, flush: true);
  }
}
