import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/data/models/models.dart';
import 'package:frontend/ui/kasir/sales_date_filter.dart';

void main() {
  test('uses local calendar date for ISO UTC sale timestamps', () {
    final sales = [
      sale(1, '2026-12-13T23:30:00Z'),
      sale(2, '2026-12-12T23:30:00Z'),
    ];
    final local = DateTime.parse('2026-12-13T23:30:00Z').toLocal();
    final expected = sales.where((s) {
      final date = DateTime.parse(s.saleDate!).toLocal();
      return date.year == local.year &&
          date.month == local.month &&
          date.day == local.day;
    }).map((s) => s.id);
    expect(
      filterSalesByDates(sales, DateTime(local.year, local.month, local.day),
              DateTime(local.year, local.month, local.day))
          .map((s) => s.id),
      expected,
    );
  });

  test('filters sales inclusively by selected calendar dates', () {
    final sales = [
      sale(1, '2026-12-11T23:59:00'),
      sale(2, '2026-12-12T00:00:00'),
      sale(3, '2026-12-13T23:59:00'),
      sale(4, '2026-12-14T00:00:00'),
      sale(5, null),
    ];

    expect(
        filterSalesByDates(
                sales, DateTime(2026, 12, 12), DateTime(2026, 12, 13))
            .map((s) => s.id),
        [2, 3]);
  });
}

Sale sale(int id, String? date) => Sale(
      id: id,
      total: 10,
      discount: 0,
      cashPaid: 10,
      changeGiven: 0,
      saleDate: date,
      items: const [],
    );
