import '../entities/item_uom_row.dart';

List<ItemUomRow> normalizeItemUomRows({
  required String stockUom,
  Iterable<dynamic>? rawRows,
}) {
  final List<ItemUomRow> mapped = <ItemUomRow>[];

  for (final dynamic raw in rawRows ?? const <dynamic>[]) {
    if (raw is ItemUomRow) {
      final String normalizedUom = raw.uom.trim();
      if (normalizedUom.isEmpty) {
        continue;
      }
      mapped.add(
        ItemUomRow(
          uom: normalizedUom,
          conversionFactor: raw.conversionFactor > 0 ? raw.conversionFactor : 1,
        ),
      );
      continue;
    }

    final Map<String, dynamic>? row = switch (raw) {
      Map<String, dynamic>() => raw,
      Map() => raw.map(
        (dynamic key, dynamic value) =>
            MapEntry<String, dynamic>(key.toString(), value),
      ),
      _ => null,
    };

    if (row == null) {
      continue;
    }

    final String uom = (row['uom'] as String? ?? '').trim();
    if (uom.isEmpty) {
      continue;
    }
    final double conversionFactor = _toDouble(row['conversion_factor']) ?? 1;
    mapped.add(
      ItemUomRow(
        uom: uom,
        conversionFactor: conversionFactor > 0 ? conversionFactor : 1,
      ),
    );
  }

  final String normalizedStockUom = stockUom.trim();
  if (normalizedStockUom.isNotEmpty) {
    final int stockIndex = mapped.indexWhere(
      (ItemUomRow row) =>
          row.uom.trim().toLowerCase() == normalizedStockUom.toLowerCase(),
    );
    if (stockIndex == -1) {
      mapped.insert(
        0,
        ItemUomRow(uom: normalizedStockUom, conversionFactor: 1),
      );
    } else {
      mapped[stockIndex] = mapped[stockIndex].copyWith(conversionFactor: 1);
    }
  }

  final Map<String, ItemUomRow> byUom = <String, ItemUomRow>{};
  for (final ItemUomRow row in mapped) {
    byUom[row.uom.trim().toLowerCase()] = row;
  }
  return byUom.values.toList(growable: false);
}

List<ItemUomRow> mergeItemUomRows(
  Iterable<ItemUomRow> rows, {
  String? currentUom,
  double? currentConversionFactor,
}) {
  final List<ItemUomRow> merged = rows
      .where((ItemUomRow row) => row.uom.trim().isNotEmpty)
      .map(
        (ItemUomRow row) => ItemUomRow(
          uom: row.uom.trim(),
          conversionFactor: row.conversionFactor > 0 ? row.conversionFactor : 1,
        ),
      )
      .toList(growable: true);

  final String normalizedCurrentUom = (currentUom ?? '').trim();
  if (normalizedCurrentUom.isNotEmpty) {
    final int existingIndex = merged.indexWhere(
      (ItemUomRow row) =>
          row.uom.trim().toLowerCase() == normalizedCurrentUom.toLowerCase(),
    );
    final double normalizedFactor =
        (currentConversionFactor != null && currentConversionFactor > 0)
        ? currentConversionFactor
        : 1;
    if (existingIndex == -1) {
      merged.add(
        ItemUomRow(
          uom: normalizedCurrentUom,
          conversionFactor: normalizedFactor,
        ),
      );
    } else if (normalizedFactor > 0) {
      merged[existingIndex] = merged[existingIndex].copyWith(
        conversionFactor: normalizedFactor,
      );
    }
  }

  return merged.toList(growable: false);
}

String resolveSelectedItemUom(
  Iterable<ItemUomRow> rows, {
  String? preferredUom,
}) {
  final String normalizedPreferred = (preferredUom ?? '').trim();
  if (normalizedPreferred.isNotEmpty) {
    for (final ItemUomRow row in rows) {
      if (row.uom.trim().toLowerCase() == normalizedPreferred.toLowerCase()) {
        return row.uom.trim();
      }
    }
  }

  for (final ItemUomRow row in rows) {
    final String normalized = row.uom.trim();
    if (normalized.isNotEmpty) {
      return normalized;
    }
  }
  return '';
}

double resolveItemConversionFactor(
  Iterable<ItemUomRow> rows,
  String? uom, {
  double fallback = 1,
}) {
  final String normalizedUom = (uom ?? '').trim();
  if (normalizedUom.isEmpty) {
    return fallback;
  }

  for (final ItemUomRow row in rows) {
    if (row.uom.trim().toLowerCase() == normalizedUom.toLowerCase()) {
      return row.conversionFactor > 0 ? row.conversionFactor : fallback;
    }
  }
  return fallback;
}

double? _toDouble(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value.trim());
  }
  return null;
}
