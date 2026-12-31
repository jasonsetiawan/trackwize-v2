import 'package:flutter_test/flutter_test.dart';

// tool/ isn't part of the app's lib/, so it's imported by relative path.
import '../../tool/release_check.dart';

void main() {
  group('pubspecVersion', () {
    test('reads the version line', () {
      expect(pubspecVersion('name: x\nversion: 2.0.0+2\n'), '2.0.0+2');
    });

    test('ignores a trailing comment', () {
      expect(pubspecVersion('version: 2.0.0+2 # bump me\n'), '2.0.0+2');
    });

    test('fails without a version line', () {
      expect(
        () => pubspecVersion('name: x\n'),
        throwsA(isA<ReleaseCheckError>()),
      );
    });
  });

  group('checkTag', () {
    test('accepts the matching tag and drops the build number', () {
      expect(checkTag('v2.0.0', '2.0.0+2'), '2.0.0');
    });

    test('accepts a pre-release', () {
      expect(checkTag('v2.1.0-rc.1', '2.1.0-rc.1+5'), '2.1.0-rc.1');
    });

    test('refuses a tag for another version', () {
      expect(
        () => checkTag('v2.0.1', '2.0.0+2'),
        throwsA(
          isA<ReleaseCheckError>().having(
            (e) => e.message,
            'message',
            contains('expected tag v2.0.0'),
          ),
        ),
      );
    });

    test('refuses a tag without the v', () {
      expect(
        () => checkTag('2.0.0', '2.0.0+2'),
        throwsA(isA<ReleaseCheckError>()),
      );
    });

    test('refuses a version without a build number', () {
      expect(
        () => checkTag('v2.0.0', '2.0.0'),
        throwsA(isA<ReleaseCheckError>()),
      );
    });
  });

  group('changelogSection', () {
    const changelog = '''
# Changelog

## [Unreleased]

### Added

- Something new.

## [2.0.0] - 2026-12-31

### Added

- The first release.
- With a second line.

## [2.0.01] - 2026-12-30

- A look-alike version.
''';

    test('cuts the section up to the next heading', () {
      expect(
        changelogSection(changelog, '2.0.0'),
        '### Added\n\n- The first release.\n- With a second line.',
      );
    });

    test('reads the last section to the end of the file', () {
      expect(changelogSection(changelog, '2.0.01'), '- A look-alike version.');
    });

    test('handles Windows line endings', () {
      expect(
        changelogSection(changelog.replaceAll('\n', '\r\n'), '2.0.0'),
        '### Added\n\n- The first release.\n- With a second line.',
      );
    });

    test('fails for a missing section', () {
      expect(
        () => changelogSection(changelog, '1.0.0'),
        throwsA(isA<ReleaseCheckError>()),
      );
    });

    test('fails for an empty section', () {
      expect(
        () => changelogSection('## [2.0.0]\n\n## [1.0.0]\n- x\n', '2.0.0'),
        throwsA(isA<ReleaseCheckError>()),
      );
    });
  });
}
