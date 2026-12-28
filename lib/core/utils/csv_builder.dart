/// Builds CSV text that opens correctly in Excel or Google Sheets.
class CsvBuilder {
  CsvBuilder._();

  static String encode(List<List<String>> rows) =>
      rows.map((row) => row.map(_cell).join(',')).join('\n');

  static String _cell(String value) {
    final needsQuotes =
        value.contains(',') || value.contains('"') || value.contains('\n');
    final escaped = value.replaceAll('"', '""');
    return needsQuotes ? '"$escaped"' : escaped;
  }
}
