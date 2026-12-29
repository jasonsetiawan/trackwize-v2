import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A file the owner picked to open: its name and its bytes.
class OpenedFile {
  const OpenedFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Saving and opening files through Android's own dialogs (the Storage
/// Access Framework), so the owner picks the folder, Drive included, and
/// the app needs no storage permission.
///
/// An interface, so widget tests can use a fake instead of the dialogs.
//
// Flutter (Dart): `abstract interface class` is a pure interface, like a
// Rust trait or a C++ class of pure virtual functions: other classes
// `implements` it, and it can't be extended or built directly.
abstract interface class FileStore {
  /// Asks where to save [bytes], offering [suggestedName], then writes
  /// them. Returns the saved file's name, or null if the owner cancelled.
  Future<String?> save({
    required String suggestedName,
    required Uint8List bytes,
    required String mimeType,
  });

  /// Asks for a file to open and reads it. Returns null if the owner
  /// cancelled.
  Future<OpenedFile?> open();
}

final fileStoreProvider = Provider<FileStore>((ref) => const PickerFileStore());

/// The [FileStore] on the phone, using the `file_picker` plugin.
class PickerFileStore implements FileStore {
  const PickerFileStore();

  @override
  Future<String?> save({
    required String suggestedName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    // Flutter: a plugin call crosses to Android code (a "method channel")
    // and back, so it is async; this one waits while the dialog is open.
    final uri = await FilePicker.saveFile(
      fileName: suggestedName,
      bytes: bytes,
      mimeType: mimeType,
    );
    if (uri == null) return null;
    return savedName(uri, suggestedName: suggestedName);
  }

  @override
  Future<OpenedFile?> open() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    return OpenedFile(name: file.name, bytes: await file.readAsBytes());
  }
}

/// The name the dialog saved under, from the file's [uri].
///
/// On Android it is a `content://` address whose last part names the
/// document, like `primary:Download/trackwize-backup-2026-12-26 (1).json`
/// (`pathSegments` has already undone the `%3A`-style escapes). Some
/// providers (Drive) use an opaque id instead; then [suggestedName] is the
/// best guess, since the dialog starts with it.
String savedName(Uri uri, {required String suggestedName}) {
  final last = uri.pathSegments.isEmpty ? '' : uri.pathSegments.last;
  final name = last.split(RegExp('[/:]')).last;
  final extension = suggestedName.substring(suggestedName.lastIndexOf('.'));
  return name.toLowerCase().endsWith(extension) ? name : suggestedName;
}
