class FrappeReportFilterMetadata {
  const FrappeReportFilterMetadata({
    required this.fieldname,
    required this.label,
    this.fieldtype,
    this.options,
    this.required = false,
    this.hidden = false,
    this.defaultValue,
  });

  final String fieldname;
  final String label;
  final String? fieldtype;
  final String? options;
  final bool required;
  final bool hidden;
  final dynamic defaultValue;

  bool get hasDefaultValue {
    final dynamic value = defaultValue;
    if (value == null) {
      return false;
    }
    if (value is String) {
      return value.trim().isNotEmpty;
    }
    return true;
  }

  FrappeReportFilterMetadata copyWith({
    String? fieldname,
    String? label,
    String? fieldtype,
    String? options,
    bool? required,
    bool? hidden,
    dynamic defaultValue = _reportFilterNoValue,
  }) {
    return FrappeReportFilterMetadata(
      fieldname: fieldname ?? this.fieldname,
      label: label ?? this.label,
      fieldtype: fieldtype ?? this.fieldtype,
      options: options ?? this.options,
      required: required ?? this.required,
      hidden: hidden ?? this.hidden,
      defaultValue: identical(defaultValue, _reportFilterNoValue)
          ? this.defaultValue
          : defaultValue,
    );
  }
}

class FrappeReportMetadata {
  const FrappeReportMetadata({
    required this.reportName,
    required this.filters,
    this.isTree = false,
    this.parentField,
    this.areDefaultFilters,
  });

  final String reportName;
  final List<FrappeReportFilterMetadata> filters;
  final bool isTree;
  final String? parentField;
  final bool? areDefaultFilters;

  FrappeReportMetadata merge(FrappeReportMetadata other) {
    final Map<String, FrappeReportFilterMetadata> merged =
        <String, FrappeReportFilterMetadata>{};

    for (final FrappeReportFilterMetadata filter in filters) {
      merged[filter.fieldname] = filter;
    }
    for (final FrappeReportFilterMetadata filter in other.filters) {
      final FrappeReportFilterMetadata? existing = merged[filter.fieldname];
      if (existing == null) {
        merged[filter.fieldname] = filter;
        continue;
      }
      merged[filter.fieldname] = existing.copyWith(
        label: filter.label.isNotEmpty ? filter.label : existing.label,
        fieldtype: filter.fieldtype ?? existing.fieldtype,
        options: filter.options ?? existing.options,
        required: existing.required || filter.required,
        hidden: existing.hidden || filter.hidden,
        defaultValue: filter.hasDefaultValue
            ? filter.defaultValue
            : existing.defaultValue,
      );
    }

    return FrappeReportMetadata(
      reportName: other.reportName.isNotEmpty ? other.reportName : reportName,
      filters: merged.values.toList(growable: false),
      isTree: isTree || other.isTree,
      parentField: (other.parentField?.trim().isNotEmpty ?? false)
          ? other.parentField?.trim()
          : parentField,
      areDefaultFilters: other.areDefaultFilters ?? areDefaultFilters,
    );
  }
}

const Object _reportFilterNoValue = Object();
