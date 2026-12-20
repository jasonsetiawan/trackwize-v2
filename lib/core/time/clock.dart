import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Now", as a provider. Code that needs today's date asks for this instead
/// of calling `DateTime.now()`, so tests can pin the date:
/// `clockProvider.overrideWithValue(() => DateTime(2026, 12, 20))`.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
