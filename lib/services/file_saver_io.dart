import 'dart:io';
import 'package:path_provider/path_provider.dart';

enum LaunchMode { externalApplication }

Future<bool> launchUrl(Uri uri, {required LaunchMode mode}) async {
  if (Platform.isWindows) {
    return Process.start('start', [uri.toString()], runInShell: true).then((_) => true);
  } else if (Platform.isMacOS) {
    return Process.start('open', [uri.toString()]).then((_) => true);
  } else if (Platform.isLinux) {
    return Process.start('xdg-open', [uri.toString()]).then((_) => true);
  }
  return false;
}

Future<void> saveFileOnPlatform(List<int> bytes, String fileName, String mimeType) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$fileName');
  await file.writeAsBytes(bytes);
  final uri = Uri.file(file.path);
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
