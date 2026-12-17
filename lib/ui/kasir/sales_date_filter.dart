import '../../../data/models/models.dart';

List<Sale> filterSalesByDates(List<Sale> sales, DateTime start, DateTime end) {
  final startDate = DateTime(start.year, start.month, start.day);
  final endExclusive = DateTime(end.year, end.month, end.day + 1);
  return sales.where((sale) {
    final value = sale.saleDate;
    if (value == null) return false;
    final parsed = DateTime.tryParse(value);
    final date = parsed?.toLocal();
    return date != null &&
        !date.isBefore(startDate) &&
        date.isBefore(endExclusive);
  }).toList();
}
