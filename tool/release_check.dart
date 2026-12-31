// Release checks for release.yml (M1). Run from the repo root:
//
//   dart run tool/release_check.dart v2.0.0 notes.md
//
// It fails (exit code 1) unless the tag matches `version:` in pubspec.yaml and
// CHANGELOG.md has a non-empty `## [2.0.0]` section. On success it writes that
// section to notes.md, which becomes the GitHub Release's notes.
//
// Plain Dart (dart:io only), so it runs without Flutter and the pure functions
// below are unit-tested in test/tool/release_check_test.dart.
import 'dart:io';

/// Thrown when a release must not go ahead. The message says why.
class ReleaseCheckError implements Exception {
  ReleaseCheckError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The `version:` value of a pubspec, such as `2.0.0+2`.
String pubspecVersion(String pubspec) {
  // `multiLine` makes `^` match at each line start, like Python's re.M.
  final match = RegExp(
    r'^version:\s*([^\s#]+)',
    multiLine: true,
  ).firstMatch(pubspec);
  if (match == null) {
    throw ReleaseCheckError('pubspec.yaml has no `version:` line.');
  }
  return match.group(1)!;
}

/// Checks that [tag] (`v2.0.0`) names the pubspec [version] (`2.0.0+2`).
/// The build number after `+` isn't part of the tag. Returns `2.0.0`.
String checkTag(String tag, String version) {
  if (!tag.startsWith('v')) {
    throw ReleaseCheckError('Tag "$tag" must look like v1.2.3.');
  }
  final name = version.split('+').first;
  if (tag.substring(1) != name) {
    throw ReleaseCheckError(
      'Tag "$tag" does not match pubspec.yaml version "$version" '
      '(expected tag v$name).',
    );
  }
  if (!version.contains('+')) {
    throw ReleaseCheckError(
      'pubspec.yaml version "$version" needs a build number, such as $name+2.',
    );
  }
  return name;
}

/// The body of the `## [name]` section of a Keep a Changelog file: everything
/// up to the next `## ` heading, trimmed.
String changelogSection(String changelog, String name) {
  final lines = changelog.split(RegExp(r'\r?\n'));
  // `## [2.0.0] - 2026-12-31` or `## [2.0.0]`; the bracket stops `2.0.0`
  // matching `2.0.01`.
  final start = lines.indexWhere((l) => l.startsWith('## [$name]'));
  if (start == -1) {
    throw ReleaseCheckError('CHANGELOG.md has no "## [$name]" section.');
  }
  final rest = lines.skip(start + 1);
  final body = rest.takeWhile((l) => !l.startsWith('## ')).join('\n').trim();
  if (body.isEmpty) {
    throw ReleaseCheckError('CHANGELOG.md\'s "## [$name]" section is empty.');
  }
  return body;
}

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('Usage: dart run tool/release_check.dart <tag> <notes-out>');
    exit(64);
  }
  try {
    final version = pubspecVersion(File('pubspec.yaml').readAsStringSync());
    final name = checkTag(args[0], version);
    final notes = changelogSection(
      File('CHANGELOG.md').readAsStringSync(),
      name,
    );
    File(args[1]).writeAsStringSync('$notes\n');
    stdout.writeln('Release $name ($version): notes written to ${args[1]}.');
  } on ReleaseCheckError catch (e) {
    // `::error::` makes GitHub Actions show the message on the run's summary.
    stderr.writeln('::error::$e');
    exit(1);
  }
}
