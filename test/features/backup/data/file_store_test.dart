import 'package:flutter_test/flutter_test.dart';
import 'package:trackwize/features/backup/data/file_store.dart';

void main() {
  const suggested = 'trackwize-backup-2026-12-26.json';

  test('the saved name comes from an Android document address', () {
    expect(
      savedName(
        Uri.parse(
          'content://com.android.externalstorage.documents/document/'
          'primary%3ADownload%2Ftrackwize-backup-2026-12-26%20(1).json',
        ),
        suggestedName: suggested,
      ),
      'trackwize-backup-2026-12-26 (1).json',
    );
    expect(
      savedName(
        Uri.parse('file:///storage/emulated/0/Download/my-backup.JSON'),
        suggestedName: suggested,
      ),
      'my-backup.JSON',
    );
  });

  test('an address without a readable name falls back to the suggested', () {
    expect(
      savedName(
        Uri.parse(
          'content://com.google.android.apps.docs.storage/document/'
          'acc%3D1%3Bdoc%3Dencoded%3DAbC123',
        ),
        suggestedName: suggested,
      ),
      suggested,
    );
    expect(
      savedName(Uri.parse('content://x'), suggestedName: suggested),
      suggested,
    );
  });
}
