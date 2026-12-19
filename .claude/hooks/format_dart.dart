// Claude Code PostToolUse hook: runs `dart format` on the .dart file that was
// just written or edited, so formatting never fails CI.
//
// Input: the hook payload as JSON on stdin, which holds tool_input.file_path.
// It exits 0 silently for non-Dart files.
import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final raw = await stdin.transform(utf8.decoder).join();
  final Object? payload = jsonDecode(raw);
  if (payload is! Map<String, Object?>) return;

  final toolInput = payload['tool_input'];
  final path = toolInput is Map<String, Object?>
      ? toolInput['file_path']
      : null;
  if (path is! String || !path.endsWith('.dart') || !File(path).existsSync()) {
    return;
  }

  // Platform.resolvedExecutable is the dart binary running this script, so it
  // works the same on Windows (no dart.bat lookup) and in CI.
  final result = await Process.run(Platform.resolvedExecutable, [
    'format',
    path,
  ]);
  if (result.exitCode != 0) {
    stderr.write(result.stderr);
    exit(1); // Non-blocking error: shown to the user, the tool call stands.
  }
}
