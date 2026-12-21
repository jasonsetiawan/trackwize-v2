import 'package:intl/intl.dart';

// Flutter: a top-level `final` is created lazily, on first use, and then
// reused (like a function-local `static` in C++ or a `OnceLock` in Rust).
// Building a NumberFormat parses a locale pattern, so we do it once.
final NumberFormat _rupiah = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

/// Formats whole rupiah as `Rp 1.250.000` (D3: money is always `int`).
String formatRupiah(int amount) => _rupiah.format(amount);

/// Like [formatRupiah], with a `+` on amounts above zero: `+Rp 150.000`,
/// `-Rp 87.000`, `Rp 0`. For totals that can go either way.
String formatSignedRupiah(int amount) =>
    amount > 0 ? '+${formatRupiah(amount)}' : formatRupiah(amount);
