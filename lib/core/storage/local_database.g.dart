// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_database.dart';

// ignore_for_file: type=lint
class $CachedItemsTable extends CachedItems
    with TableInfo<$CachedItemsTable, CachedItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemCodeMeta = const VerificationMeta(
    'itemCode',
  );
  @override
  late final GeneratedColumn<String> itemCode = GeneratedColumn<String>(
    'item_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _itemNameMeta = const VerificationMeta(
    'itemName',
  );
  @override
  late final GeneratedColumn<String> itemName = GeneratedColumn<String>(
    'item_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemGroupMeta = const VerificationMeta(
    'itemGroup',
  );
  @override
  late final GeneratedColumn<String> itemGroup = GeneratedColumn<String>(
    'item_group',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stockUomMeta = const VerificationMeta(
    'stockUom',
  );
  @override
  late final GeneratedColumn<String> stockUom = GeneratedColumn<String>(
    'stock_uom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _disabledMeta = const VerificationMeta(
    'disabled',
  );
  @override
  late final GeneratedColumn<bool> disabled = GeneratedColumn<bool>(
    'disabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("disabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasVariantsMeta = const VerificationMeta(
    'hasVariants',
  );
  @override
  late final GeneratedColumn<bool> hasVariants = GeneratedColumn<bool>(
    'has_variants',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_variants" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _valuationRateMeta = const VerificationMeta(
    'valuationRate',
  );
  @override
  late final GeneratedColumn<double> valuationRate = GeneratedColumn<double>(
    'valuation_rate',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modifiedMeta = const VerificationMeta(
    'modified',
  );
  @override
  late final GeneratedColumn<DateTime> modified = GeneratedColumn<DateTime>(
    'modified',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    itemCode,
    itemName,
    itemGroup,
    stockUom,
    description,
    disabled,
    hasVariants,
    valuationRate,
    modified,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('item_code')) {
      context.handle(
        _itemCodeMeta,
        itemCode.isAcceptableOrUnknown(data['item_code']!, _itemCodeMeta),
      );
    }
    if (data.containsKey('item_name')) {
      context.handle(
        _itemNameMeta,
        itemName.isAcceptableOrUnknown(data['item_name']!, _itemNameMeta),
      );
    } else if (isInserting) {
      context.missing(_itemNameMeta);
    }
    if (data.containsKey('item_group')) {
      context.handle(
        _itemGroupMeta,
        itemGroup.isAcceptableOrUnknown(data['item_group']!, _itemGroupMeta),
      );
    } else if (isInserting) {
      context.missing(_itemGroupMeta);
    }
    if (data.containsKey('stock_uom')) {
      context.handle(
        _stockUomMeta,
        stockUom.isAcceptableOrUnknown(data['stock_uom']!, _stockUomMeta),
      );
    } else if (isInserting) {
      context.missing(_stockUomMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('disabled')) {
      context.handle(
        _disabledMeta,
        disabled.isAcceptableOrUnknown(data['disabled']!, _disabledMeta),
      );
    }
    if (data.containsKey('has_variants')) {
      context.handle(
        _hasVariantsMeta,
        hasVariants.isAcceptableOrUnknown(
          data['has_variants']!,
          _hasVariantsMeta,
        ),
      );
    }
    if (data.containsKey('valuation_rate')) {
      context.handle(
        _valuationRateMeta,
        valuationRate.isAcceptableOrUnknown(
          data['valuation_rate']!,
          _valuationRateMeta,
        ),
      );
    }
    if (data.containsKey('modified')) {
      context.handle(
        _modifiedMeta,
        modified.isAcceptableOrUnknown(data['modified']!, _modifiedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      itemCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_code'],
      ),
      itemName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_name'],
      )!,
      itemGroup: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_group'],
      )!,
      stockUom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stock_uom'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      disabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}disabled'],
      )!,
      hasVariants: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_variants'],
      )!,
      valuationRate: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}valuation_rate'],
      ),
      modified: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}modified'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CachedItemsTable createAlias(String alias) {
    return $CachedItemsTable(attachedDatabase, alias);
  }
}

class CachedItem extends DataClass implements Insertable<CachedItem> {
  final String id;
  final String? itemCode;
  final String itemName;
  final String itemGroup;
  final String stockUom;
  final String? description;
  final bool disabled;
  final bool hasVariants;
  final double? valuationRate;
  final DateTime? modified;
  final DateTime updatedAt;
  const CachedItem({
    required this.id,
    this.itemCode,
    required this.itemName,
    required this.itemGroup,
    required this.stockUom,
    this.description,
    required this.disabled,
    required this.hasVariants,
    this.valuationRate,
    this.modified,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || itemCode != null) {
      map['item_code'] = Variable<String>(itemCode);
    }
    map['item_name'] = Variable<String>(itemName);
    map['item_group'] = Variable<String>(itemGroup);
    map['stock_uom'] = Variable<String>(stockUom);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['disabled'] = Variable<bool>(disabled);
    map['has_variants'] = Variable<bool>(hasVariants);
    if (!nullToAbsent || valuationRate != null) {
      map['valuation_rate'] = Variable<double>(valuationRate);
    }
    if (!nullToAbsent || modified != null) {
      map['modified'] = Variable<DateTime>(modified);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CachedItemsCompanion toCompanion(bool nullToAbsent) {
    return CachedItemsCompanion(
      id: Value(id),
      itemCode: itemCode == null && nullToAbsent
          ? const Value.absent()
          : Value(itemCode),
      itemName: Value(itemName),
      itemGroup: Value(itemGroup),
      stockUom: Value(stockUom),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      disabled: Value(disabled),
      hasVariants: Value(hasVariants),
      valuationRate: valuationRate == null && nullToAbsent
          ? const Value.absent()
          : Value(valuationRate),
      modified: modified == null && nullToAbsent
          ? const Value.absent()
          : Value(modified),
      updatedAt: Value(updatedAt),
    );
  }

  factory CachedItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedItem(
      id: serializer.fromJson<String>(json['id']),
      itemCode: serializer.fromJson<String?>(json['itemCode']),
      itemName: serializer.fromJson<String>(json['itemName']),
      itemGroup: serializer.fromJson<String>(json['itemGroup']),
      stockUom: serializer.fromJson<String>(json['stockUom']),
      description: serializer.fromJson<String?>(json['description']),
      disabled: serializer.fromJson<bool>(json['disabled']),
      hasVariants: serializer.fromJson<bool>(json['hasVariants']),
      valuationRate: serializer.fromJson<double?>(json['valuationRate']),
      modified: serializer.fromJson<DateTime?>(json['modified']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'itemCode': serializer.toJson<String?>(itemCode),
      'itemName': serializer.toJson<String>(itemName),
      'itemGroup': serializer.toJson<String>(itemGroup),
      'stockUom': serializer.toJson<String>(stockUom),
      'description': serializer.toJson<String?>(description),
      'disabled': serializer.toJson<bool>(disabled),
      'hasVariants': serializer.toJson<bool>(hasVariants),
      'valuationRate': serializer.toJson<double?>(valuationRate),
      'modified': serializer.toJson<DateTime?>(modified),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CachedItem copyWith({
    String? id,
    Value<String?> itemCode = const Value.absent(),
    String? itemName,
    String? itemGroup,
    String? stockUom,
    Value<String?> description = const Value.absent(),
    bool? disabled,
    bool? hasVariants,
    Value<double?> valuationRate = const Value.absent(),
    Value<DateTime?> modified = const Value.absent(),
    DateTime? updatedAt,
  }) => CachedItem(
    id: id ?? this.id,
    itemCode: itemCode.present ? itemCode.value : this.itemCode,
    itemName: itemName ?? this.itemName,
    itemGroup: itemGroup ?? this.itemGroup,
    stockUom: stockUom ?? this.stockUom,
    description: description.present ? description.value : this.description,
    disabled: disabled ?? this.disabled,
    hasVariants: hasVariants ?? this.hasVariants,
    valuationRate: valuationRate.present
        ? valuationRate.value
        : this.valuationRate,
    modified: modified.present ? modified.value : this.modified,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CachedItem copyWithCompanion(CachedItemsCompanion data) {
    return CachedItem(
      id: data.id.present ? data.id.value : this.id,
      itemCode: data.itemCode.present ? data.itemCode.value : this.itemCode,
      itemName: data.itemName.present ? data.itemName.value : this.itemName,
      itemGroup: data.itemGroup.present ? data.itemGroup.value : this.itemGroup,
      stockUom: data.stockUom.present ? data.stockUom.value : this.stockUom,
      description: data.description.present
          ? data.description.value
          : this.description,
      disabled: data.disabled.present ? data.disabled.value : this.disabled,
      hasVariants: data.hasVariants.present
          ? data.hasVariants.value
          : this.hasVariants,
      valuationRate: data.valuationRate.present
          ? data.valuationRate.value
          : this.valuationRate,
      modified: data.modified.present ? data.modified.value : this.modified,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedItem(')
          ..write('id: $id, ')
          ..write('itemCode: $itemCode, ')
          ..write('itemName: $itemName, ')
          ..write('itemGroup: $itemGroup, ')
          ..write('stockUom: $stockUom, ')
          ..write('description: $description, ')
          ..write('disabled: $disabled, ')
          ..write('hasVariants: $hasVariants, ')
          ..write('valuationRate: $valuationRate, ')
          ..write('modified: $modified, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    itemCode,
    itemName,
    itemGroup,
    stockUom,
    description,
    disabled,
    hasVariants,
    valuationRate,
    modified,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedItem &&
          other.id == this.id &&
          other.itemCode == this.itemCode &&
          other.itemName == this.itemName &&
          other.itemGroup == this.itemGroup &&
          other.stockUom == this.stockUom &&
          other.description == this.description &&
          other.disabled == this.disabled &&
          other.hasVariants == this.hasVariants &&
          other.valuationRate == this.valuationRate &&
          other.modified == this.modified &&
          other.updatedAt == this.updatedAt);
}

class CachedItemsCompanion extends UpdateCompanion<CachedItem> {
  final Value<String> id;
  final Value<String?> itemCode;
  final Value<String> itemName;
  final Value<String> itemGroup;
  final Value<String> stockUom;
  final Value<String?> description;
  final Value<bool> disabled;
  final Value<bool> hasVariants;
  final Value<double?> valuationRate;
  final Value<DateTime?> modified;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CachedItemsCompanion({
    this.id = const Value.absent(),
    this.itemCode = const Value.absent(),
    this.itemName = const Value.absent(),
    this.itemGroup = const Value.absent(),
    this.stockUom = const Value.absent(),
    this.description = const Value.absent(),
    this.disabled = const Value.absent(),
    this.hasVariants = const Value.absent(),
    this.valuationRate = const Value.absent(),
    this.modified = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedItemsCompanion.insert({
    required String id,
    this.itemCode = const Value.absent(),
    required String itemName,
    required String itemGroup,
    required String stockUom,
    this.description = const Value.absent(),
    this.disabled = const Value.absent(),
    this.hasVariants = const Value.absent(),
    this.valuationRate = const Value.absent(),
    this.modified = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       itemName = Value(itemName),
       itemGroup = Value(itemGroup),
       stockUom = Value(stockUom);
  static Insertable<CachedItem> custom({
    Expression<String>? id,
    Expression<String>? itemCode,
    Expression<String>? itemName,
    Expression<String>? itemGroup,
    Expression<String>? stockUom,
    Expression<String>? description,
    Expression<bool>? disabled,
    Expression<bool>? hasVariants,
    Expression<double>? valuationRate,
    Expression<DateTime>? modified,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemCode != null) 'item_code': itemCode,
      if (itemName != null) 'item_name': itemName,
      if (itemGroup != null) 'item_group': itemGroup,
      if (stockUom != null) 'stock_uom': stockUom,
      if (description != null) 'description': description,
      if (disabled != null) 'disabled': disabled,
      if (hasVariants != null) 'has_variants': hasVariants,
      if (valuationRate != null) 'valuation_rate': valuationRate,
      if (modified != null) 'modified': modified,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedItemsCompanion copyWith({
    Value<String>? id,
    Value<String?>? itemCode,
    Value<String>? itemName,
    Value<String>? itemGroup,
    Value<String>? stockUom,
    Value<String?>? description,
    Value<bool>? disabled,
    Value<bool>? hasVariants,
    Value<double?>? valuationRate,
    Value<DateTime?>? modified,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CachedItemsCompanion(
      id: id ?? this.id,
      itemCode: itemCode ?? this.itemCode,
      itemName: itemName ?? this.itemName,
      itemGroup: itemGroup ?? this.itemGroup,
      stockUom: stockUom ?? this.stockUom,
      description: description ?? this.description,
      disabled: disabled ?? this.disabled,
      hasVariants: hasVariants ?? this.hasVariants,
      valuationRate: valuationRate ?? this.valuationRate,
      modified: modified ?? this.modified,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (itemCode.present) {
      map['item_code'] = Variable<String>(itemCode.value);
    }
    if (itemName.present) {
      map['item_name'] = Variable<String>(itemName.value);
    }
    if (itemGroup.present) {
      map['item_group'] = Variable<String>(itemGroup.value);
    }
    if (stockUom.present) {
      map['stock_uom'] = Variable<String>(stockUom.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (disabled.present) {
      map['disabled'] = Variable<bool>(disabled.value);
    }
    if (hasVariants.present) {
      map['has_variants'] = Variable<bool>(hasVariants.value);
    }
    if (valuationRate.present) {
      map['valuation_rate'] = Variable<double>(valuationRate.value);
    }
    if (modified.present) {
      map['modified'] = Variable<DateTime>(modified.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedItemsCompanion(')
          ..write('id: $id, ')
          ..write('itemCode: $itemCode, ')
          ..write('itemName: $itemName, ')
          ..write('itemGroup: $itemGroup, ')
          ..write('stockUom: $stockUom, ')
          ..write('description: $description, ')
          ..write('disabled: $disabled, ')
          ..write('hasVariants: $hasVariants, ')
          ..write('valuationRate: $valuationRate, ')
          ..write('modified: $modified, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PosCartsTable extends PosCarts with TableInfo<$PosCartsTable, PosCart> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PosCartsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _companyMeta = const VerificationMeta(
    'company',
  );
  @override
  late final GeneratedColumn<String> company = GeneratedColumn<String>(
    'company',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customerMeta = const VerificationMeta(
    'customer',
  );
  @override
  late final GeneratedColumn<String> customer = GeneratedColumn<String>(
    'customer',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _warehouseMeta = const VerificationMeta(
    'warehouse',
  );
  @override
  late final GeneratedColumn<String> warehouse = GeneratedColumn<String>(
    'warehouse',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _postingDateMeta = const VerificationMeta(
    'postingDate',
  );
  @override
  late final GeneratedColumn<String> postingDate = GeneratedColumn<String>(
    'posting_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priceListMeta = const VerificationMeta(
    'priceList',
  );
  @override
  late final GeneratedColumn<String> priceList = GeneratedColumn<String>(
    'price_list',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _campaignMeta = const VerificationMeta(
    'campaign',
  );
  @override
  late final GeneratedColumn<String> campaign = GeneratedColumn<String>(
    'campaign',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _phoneNumberMeta = const VerificationMeta(
    'phoneNumber',
  );
  @override
  late final GeneratedColumn<String> phoneNumber = GeneratedColumn<String>(
    'phone_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paymentModeMeta = const VerificationMeta(
    'paymentMode',
  );
  @override
  late final GeneratedColumn<String> paymentMode = GeneratedColumn<String>(
    'payment_mode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taxAmountMeta = const VerificationMeta(
    'taxAmount',
  );
  @override
  late final GeneratedColumn<double> taxAmount = GeneratedColumn<double>(
    'tax_amount',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('open'),
  );
  static const VerificationMeta _serverInvoiceIdMeta = const VerificationMeta(
    'serverInvoiceId',
  );
  @override
  late final GeneratedColumn<String> serverInvoiceId = GeneratedColumn<String>(
    'server_invoice_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    company,
    customer,
    warehouse,
    postingDate,
    currency,
    priceList,
    campaign,
    email,
    phoneNumber,
    paymentMode,
    taxAmount,
    status,
    serverInvoiceId,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pos_carts';
  @override
  VerificationContext validateIntegrity(
    Insertable<PosCart> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('company')) {
      context.handle(
        _companyMeta,
        company.isAcceptableOrUnknown(data['company']!, _companyMeta),
      );
    }
    if (data.containsKey('customer')) {
      context.handle(
        _customerMeta,
        customer.isAcceptableOrUnknown(data['customer']!, _customerMeta),
      );
    }
    if (data.containsKey('warehouse')) {
      context.handle(
        _warehouseMeta,
        warehouse.isAcceptableOrUnknown(data['warehouse']!, _warehouseMeta),
      );
    }
    if (data.containsKey('posting_date')) {
      context.handle(
        _postingDateMeta,
        postingDate.isAcceptableOrUnknown(
          data['posting_date']!,
          _postingDateMeta,
        ),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('price_list')) {
      context.handle(
        _priceListMeta,
        priceList.isAcceptableOrUnknown(data['price_list']!, _priceListMeta),
      );
    }
    if (data.containsKey('campaign')) {
      context.handle(
        _campaignMeta,
        campaign.isAcceptableOrUnknown(data['campaign']!, _campaignMeta),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('phone_number')) {
      context.handle(
        _phoneNumberMeta,
        phoneNumber.isAcceptableOrUnknown(
          data['phone_number']!,
          _phoneNumberMeta,
        ),
      );
    }
    if (data.containsKey('payment_mode')) {
      context.handle(
        _paymentModeMeta,
        paymentMode.isAcceptableOrUnknown(
          data['payment_mode']!,
          _paymentModeMeta,
        ),
      );
    }
    if (data.containsKey('tax_amount')) {
      context.handle(
        _taxAmountMeta,
        taxAmount.isAcceptableOrUnknown(data['tax_amount']!, _taxAmountMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('server_invoice_id')) {
      context.handle(
        _serverInvoiceIdMeta,
        serverInvoiceId.isAcceptableOrUnknown(
          data['server_invoice_id']!,
          _serverInvoiceIdMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PosCart map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PosCart(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      company: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}company'],
      ),
      customer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer'],
      ),
      warehouse: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}warehouse'],
      ),
      postingDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}posting_date'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      priceList: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}price_list'],
      ),
      campaign: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}campaign'],
      ),
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      phoneNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone_number'],
      ),
      paymentMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_mode'],
      ),
      taxAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}tax_amount'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      serverInvoiceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_invoice_id'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PosCartsTable createAlias(String alias) {
    return $PosCartsTable(attachedDatabase, alias);
  }
}

class PosCart extends DataClass implements Insertable<PosCart> {
  final String id;
  final String userId;
  final String? company;
  final String? customer;
  final String? warehouse;
  final String? postingDate;
  final String? currency;
  final String? priceList;
  final String? campaign;
  final String? email;
  final String? phoneNumber;
  final String? paymentMode;
  final double? taxAmount;
  final String status;
  final String? serverInvoiceId;
  final DateTime updatedAt;
  const PosCart({
    required this.id,
    required this.userId,
    this.company,
    this.customer,
    this.warehouse,
    this.postingDate,
    this.currency,
    this.priceList,
    this.campaign,
    this.email,
    this.phoneNumber,
    this.paymentMode,
    this.taxAmount,
    required this.status,
    this.serverInvoiceId,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || company != null) {
      map['company'] = Variable<String>(company);
    }
    if (!nullToAbsent || customer != null) {
      map['customer'] = Variable<String>(customer);
    }
    if (!nullToAbsent || warehouse != null) {
      map['warehouse'] = Variable<String>(warehouse);
    }
    if (!nullToAbsent || postingDate != null) {
      map['posting_date'] = Variable<String>(postingDate);
    }
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    if (!nullToAbsent || priceList != null) {
      map['price_list'] = Variable<String>(priceList);
    }
    if (!nullToAbsent || campaign != null) {
      map['campaign'] = Variable<String>(campaign);
    }
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    if (!nullToAbsent || phoneNumber != null) {
      map['phone_number'] = Variable<String>(phoneNumber);
    }
    if (!nullToAbsent || paymentMode != null) {
      map['payment_mode'] = Variable<String>(paymentMode);
    }
    if (!nullToAbsent || taxAmount != null) {
      map['tax_amount'] = Variable<double>(taxAmount);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || serverInvoiceId != null) {
      map['server_invoice_id'] = Variable<String>(serverInvoiceId);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PosCartsCompanion toCompanion(bool nullToAbsent) {
    return PosCartsCompanion(
      id: Value(id),
      userId: Value(userId),
      company: company == null && nullToAbsent
          ? const Value.absent()
          : Value(company),
      customer: customer == null && nullToAbsent
          ? const Value.absent()
          : Value(customer),
      warehouse: warehouse == null && nullToAbsent
          ? const Value.absent()
          : Value(warehouse),
      postingDate: postingDate == null && nullToAbsent
          ? const Value.absent()
          : Value(postingDate),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      priceList: priceList == null && nullToAbsent
          ? const Value.absent()
          : Value(priceList),
      campaign: campaign == null && nullToAbsent
          ? const Value.absent()
          : Value(campaign),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      phoneNumber: phoneNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(phoneNumber),
      paymentMode: paymentMode == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentMode),
      taxAmount: taxAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(taxAmount),
      status: Value(status),
      serverInvoiceId: serverInvoiceId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverInvoiceId),
      updatedAt: Value(updatedAt),
    );
  }

  factory PosCart.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PosCart(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      company: serializer.fromJson<String?>(json['company']),
      customer: serializer.fromJson<String?>(json['customer']),
      warehouse: serializer.fromJson<String?>(json['warehouse']),
      postingDate: serializer.fromJson<String?>(json['postingDate']),
      currency: serializer.fromJson<String?>(json['currency']),
      priceList: serializer.fromJson<String?>(json['priceList']),
      campaign: serializer.fromJson<String?>(json['campaign']),
      email: serializer.fromJson<String?>(json['email']),
      phoneNumber: serializer.fromJson<String?>(json['phoneNumber']),
      paymentMode: serializer.fromJson<String?>(json['paymentMode']),
      taxAmount: serializer.fromJson<double?>(json['taxAmount']),
      status: serializer.fromJson<String>(json['status']),
      serverInvoiceId: serializer.fromJson<String?>(json['serverInvoiceId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'company': serializer.toJson<String?>(company),
      'customer': serializer.toJson<String?>(customer),
      'warehouse': serializer.toJson<String?>(warehouse),
      'postingDate': serializer.toJson<String?>(postingDate),
      'currency': serializer.toJson<String?>(currency),
      'priceList': serializer.toJson<String?>(priceList),
      'campaign': serializer.toJson<String?>(campaign),
      'email': serializer.toJson<String?>(email),
      'phoneNumber': serializer.toJson<String?>(phoneNumber),
      'paymentMode': serializer.toJson<String?>(paymentMode),
      'taxAmount': serializer.toJson<double?>(taxAmount),
      'status': serializer.toJson<String>(status),
      'serverInvoiceId': serializer.toJson<String?>(serverInvoiceId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PosCart copyWith({
    String? id,
    String? userId,
    Value<String?> company = const Value.absent(),
    Value<String?> customer = const Value.absent(),
    Value<String?> warehouse = const Value.absent(),
    Value<String?> postingDate = const Value.absent(),
    Value<String?> currency = const Value.absent(),
    Value<String?> priceList = const Value.absent(),
    Value<String?> campaign = const Value.absent(),
    Value<String?> email = const Value.absent(),
    Value<String?> phoneNumber = const Value.absent(),
    Value<String?> paymentMode = const Value.absent(),
    Value<double?> taxAmount = const Value.absent(),
    String? status,
    Value<String?> serverInvoiceId = const Value.absent(),
    DateTime? updatedAt,
  }) => PosCart(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    company: company.present ? company.value : this.company,
    customer: customer.present ? customer.value : this.customer,
    warehouse: warehouse.present ? warehouse.value : this.warehouse,
    postingDate: postingDate.present ? postingDate.value : this.postingDate,
    currency: currency.present ? currency.value : this.currency,
    priceList: priceList.present ? priceList.value : this.priceList,
    campaign: campaign.present ? campaign.value : this.campaign,
    email: email.present ? email.value : this.email,
    phoneNumber: phoneNumber.present ? phoneNumber.value : this.phoneNumber,
    paymentMode: paymentMode.present ? paymentMode.value : this.paymentMode,
    taxAmount: taxAmount.present ? taxAmount.value : this.taxAmount,
    status: status ?? this.status,
    serverInvoiceId: serverInvoiceId.present
        ? serverInvoiceId.value
        : this.serverInvoiceId,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PosCart copyWithCompanion(PosCartsCompanion data) {
    return PosCart(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      company: data.company.present ? data.company.value : this.company,
      customer: data.customer.present ? data.customer.value : this.customer,
      warehouse: data.warehouse.present ? data.warehouse.value : this.warehouse,
      postingDate: data.postingDate.present
          ? data.postingDate.value
          : this.postingDate,
      currency: data.currency.present ? data.currency.value : this.currency,
      priceList: data.priceList.present ? data.priceList.value : this.priceList,
      campaign: data.campaign.present ? data.campaign.value : this.campaign,
      email: data.email.present ? data.email.value : this.email,
      phoneNumber: data.phoneNumber.present
          ? data.phoneNumber.value
          : this.phoneNumber,
      paymentMode: data.paymentMode.present
          ? data.paymentMode.value
          : this.paymentMode,
      taxAmount: data.taxAmount.present ? data.taxAmount.value : this.taxAmount,
      status: data.status.present ? data.status.value : this.status,
      serverInvoiceId: data.serverInvoiceId.present
          ? data.serverInvoiceId.value
          : this.serverInvoiceId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PosCart(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('company: $company, ')
          ..write('customer: $customer, ')
          ..write('warehouse: $warehouse, ')
          ..write('postingDate: $postingDate, ')
          ..write('currency: $currency, ')
          ..write('priceList: $priceList, ')
          ..write('campaign: $campaign, ')
          ..write('email: $email, ')
          ..write('phoneNumber: $phoneNumber, ')
          ..write('paymentMode: $paymentMode, ')
          ..write('taxAmount: $taxAmount, ')
          ..write('status: $status, ')
          ..write('serverInvoiceId: $serverInvoiceId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    company,
    customer,
    warehouse,
    postingDate,
    currency,
    priceList,
    campaign,
    email,
    phoneNumber,
    paymentMode,
    taxAmount,
    status,
    serverInvoiceId,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PosCart &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.company == this.company &&
          other.customer == this.customer &&
          other.warehouse == this.warehouse &&
          other.postingDate == this.postingDate &&
          other.currency == this.currency &&
          other.priceList == this.priceList &&
          other.campaign == this.campaign &&
          other.email == this.email &&
          other.phoneNumber == this.phoneNumber &&
          other.paymentMode == this.paymentMode &&
          other.taxAmount == this.taxAmount &&
          other.status == this.status &&
          other.serverInvoiceId == this.serverInvoiceId &&
          other.updatedAt == this.updatedAt);
}

class PosCartsCompanion extends UpdateCompanion<PosCart> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String?> company;
  final Value<String?> customer;
  final Value<String?> warehouse;
  final Value<String?> postingDate;
  final Value<String?> currency;
  final Value<String?> priceList;
  final Value<String?> campaign;
  final Value<String?> email;
  final Value<String?> phoneNumber;
  final Value<String?> paymentMode;
  final Value<double?> taxAmount;
  final Value<String> status;
  final Value<String?> serverInvoiceId;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PosCartsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.company = const Value.absent(),
    this.customer = const Value.absent(),
    this.warehouse = const Value.absent(),
    this.postingDate = const Value.absent(),
    this.currency = const Value.absent(),
    this.priceList = const Value.absent(),
    this.campaign = const Value.absent(),
    this.email = const Value.absent(),
    this.phoneNumber = const Value.absent(),
    this.paymentMode = const Value.absent(),
    this.taxAmount = const Value.absent(),
    this.status = const Value.absent(),
    this.serverInvoiceId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PosCartsCompanion.insert({
    required String id,
    required String userId,
    this.company = const Value.absent(),
    this.customer = const Value.absent(),
    this.warehouse = const Value.absent(),
    this.postingDate = const Value.absent(),
    this.currency = const Value.absent(),
    this.priceList = const Value.absent(),
    this.campaign = const Value.absent(),
    this.email = const Value.absent(),
    this.phoneNumber = const Value.absent(),
    this.paymentMode = const Value.absent(),
    this.taxAmount = const Value.absent(),
    this.status = const Value.absent(),
    this.serverInvoiceId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       userId = Value(userId);
  static Insertable<PosCart> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? company,
    Expression<String>? customer,
    Expression<String>? warehouse,
    Expression<String>? postingDate,
    Expression<String>? currency,
    Expression<String>? priceList,
    Expression<String>? campaign,
    Expression<String>? email,
    Expression<String>? phoneNumber,
    Expression<String>? paymentMode,
    Expression<double>? taxAmount,
    Expression<String>? status,
    Expression<String>? serverInvoiceId,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (company != null) 'company': company,
      if (customer != null) 'customer': customer,
      if (warehouse != null) 'warehouse': warehouse,
      if (postingDate != null) 'posting_date': postingDate,
      if (currency != null) 'currency': currency,
      if (priceList != null) 'price_list': priceList,
      if (campaign != null) 'campaign': campaign,
      if (email != null) 'email': email,
      if (phoneNumber != null) 'phone_number': phoneNumber,
      if (paymentMode != null) 'payment_mode': paymentMode,
      if (taxAmount != null) 'tax_amount': taxAmount,
      if (status != null) 'status': status,
      if (serverInvoiceId != null) 'server_invoice_id': serverInvoiceId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PosCartsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String?>? company,
    Value<String?>? customer,
    Value<String?>? warehouse,
    Value<String?>? postingDate,
    Value<String?>? currency,
    Value<String?>? priceList,
    Value<String?>? campaign,
    Value<String?>? email,
    Value<String?>? phoneNumber,
    Value<String?>? paymentMode,
    Value<double?>? taxAmount,
    Value<String>? status,
    Value<String?>? serverInvoiceId,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PosCartsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      company: company ?? this.company,
      customer: customer ?? this.customer,
      warehouse: warehouse ?? this.warehouse,
      postingDate: postingDate ?? this.postingDate,
      currency: currency ?? this.currency,
      priceList: priceList ?? this.priceList,
      campaign: campaign ?? this.campaign,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      paymentMode: paymentMode ?? this.paymentMode,
      taxAmount: taxAmount ?? this.taxAmount,
      status: status ?? this.status,
      serverInvoiceId: serverInvoiceId ?? this.serverInvoiceId,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (company.present) {
      map['company'] = Variable<String>(company.value);
    }
    if (customer.present) {
      map['customer'] = Variable<String>(customer.value);
    }
    if (warehouse.present) {
      map['warehouse'] = Variable<String>(warehouse.value);
    }
    if (postingDate.present) {
      map['posting_date'] = Variable<String>(postingDate.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (priceList.present) {
      map['price_list'] = Variable<String>(priceList.value);
    }
    if (campaign.present) {
      map['campaign'] = Variable<String>(campaign.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (phoneNumber.present) {
      map['phone_number'] = Variable<String>(phoneNumber.value);
    }
    if (paymentMode.present) {
      map['payment_mode'] = Variable<String>(paymentMode.value);
    }
    if (taxAmount.present) {
      map['tax_amount'] = Variable<double>(taxAmount.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (serverInvoiceId.present) {
      map['server_invoice_id'] = Variable<String>(serverInvoiceId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PosCartsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('company: $company, ')
          ..write('customer: $customer, ')
          ..write('warehouse: $warehouse, ')
          ..write('postingDate: $postingDate, ')
          ..write('currency: $currency, ')
          ..write('priceList: $priceList, ')
          ..write('campaign: $campaign, ')
          ..write('email: $email, ')
          ..write('phoneNumber: $phoneNumber, ')
          ..write('paymentMode: $paymentMode, ')
          ..write('taxAmount: $taxAmount, ')
          ..write('status: $status, ')
          ..write('serverInvoiceId: $serverInvoiceId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PosCartLinesTable extends PosCartLines
    with TableInfo<$PosCartLinesTable, PosCartLine> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PosCartLinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cartIdMeta = const VerificationMeta('cartId');
  @override
  late final GeneratedColumn<String> cartId = GeneratedColumn<String>(
    'cart_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemCodeMeta = const VerificationMeta(
    'itemCode',
  );
  @override
  late final GeneratedColumn<String> itemCode = GeneratedColumn<String>(
    'item_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _itemNameMeta = const VerificationMeta(
    'itemName',
  );
  @override
  late final GeneratedColumn<String> itemName = GeneratedColumn<String>(
    'item_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemGroupMeta = const VerificationMeta(
    'itemGroup',
  );
  @override
  late final GeneratedColumn<String> itemGroup = GeneratedColumn<String>(
    'item_group',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stockUomMeta = const VerificationMeta(
    'stockUom',
  );
  @override
  late final GeneratedColumn<String> stockUom = GeneratedColumn<String>(
    'stock_uom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _imageMeta = const VerificationMeta('image');
  @override
  late final GeneratedColumn<String> image = GeneratedColumn<String>(
    'image',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hasBatchNoMeta = const VerificationMeta(
    'hasBatchNo',
  );
  @override
  late final GeneratedColumn<bool> hasBatchNo = GeneratedColumn<bool>(
    'has_batch_no',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_batch_no" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasSerialNoMeta = const VerificationMeta(
    'hasSerialNo',
  );
  @override
  late final GeneratedColumn<bool> hasSerialNo = GeneratedColumn<bool>(
    'has_serial_no',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_serial_no" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _standardRateMeta = const VerificationMeta(
    'standardRate',
  );
  @override
  late final GeneratedColumn<double> standardRate = GeneratedColumn<double>(
    'standard_rate',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uomMeta = const VerificationMeta('uom');
  @override
  late final GeneratedColumn<String> uom = GeneratedColumn<String>(
    'uom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversionFactorMeta = const VerificationMeta(
    'conversionFactor',
  );
  @override
  late final GeneratedColumn<double> conversionFactor = GeneratedColumn<double>(
    'conversion_factor',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _batchNoMeta = const VerificationMeta(
    'batchNo',
  );
  @override
  late final GeneratedColumn<String> batchNo = GeneratedColumn<String>(
    'batch_no',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serialNoMeta = const VerificationMeta(
    'serialNo',
  );
  @override
  late final GeneratedColumn<String> serialNo = GeneratedColumn<String>(
    'serial_no',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expiryDateMeta = const VerificationMeta(
    'expiryDate',
  );
  @override
  late final GeneratedColumn<String> expiryDate = GeneratedColumn<String>(
    'expiry_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _qtyMeta = const VerificationMeta('qty');
  @override
  late final GeneratedColumn<double> qty = GeneratedColumn<double>(
    'qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rateMeta = const VerificationMeta('rate');
  @override
  late final GeneratedColumn<double> rate = GeneratedColumn<double>(
    'rate',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cartId,
    itemId,
    itemCode,
    itemName,
    itemGroup,
    stockUom,
    image,
    currency,
    hasBatchNo,
    hasSerialNo,
    standardRate,
    uom,
    conversionFactor,
    batchNo,
    serialNo,
    expiryDate,
    qty,
    rate,
    amount,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pos_cart_lines';
  @override
  VerificationContext validateIntegrity(
    Insertable<PosCartLine> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('cart_id')) {
      context.handle(
        _cartIdMeta,
        cartId.isAcceptableOrUnknown(data['cart_id']!, _cartIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cartIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('item_code')) {
      context.handle(
        _itemCodeMeta,
        itemCode.isAcceptableOrUnknown(data['item_code']!, _itemCodeMeta),
      );
    }
    if (data.containsKey('item_name')) {
      context.handle(
        _itemNameMeta,
        itemName.isAcceptableOrUnknown(data['item_name']!, _itemNameMeta),
      );
    } else if (isInserting) {
      context.missing(_itemNameMeta);
    }
    if (data.containsKey('item_group')) {
      context.handle(
        _itemGroupMeta,
        itemGroup.isAcceptableOrUnknown(data['item_group']!, _itemGroupMeta),
      );
    } else if (isInserting) {
      context.missing(_itemGroupMeta);
    }
    if (data.containsKey('stock_uom')) {
      context.handle(
        _stockUomMeta,
        stockUom.isAcceptableOrUnknown(data['stock_uom']!, _stockUomMeta),
      );
    } else if (isInserting) {
      context.missing(_stockUomMeta);
    }
    if (data.containsKey('image')) {
      context.handle(
        _imageMeta,
        image.isAcceptableOrUnknown(data['image']!, _imageMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('has_batch_no')) {
      context.handle(
        _hasBatchNoMeta,
        hasBatchNo.isAcceptableOrUnknown(
          data['has_batch_no']!,
          _hasBatchNoMeta,
        ),
      );
    }
    if (data.containsKey('has_serial_no')) {
      context.handle(
        _hasSerialNoMeta,
        hasSerialNo.isAcceptableOrUnknown(
          data['has_serial_no']!,
          _hasSerialNoMeta,
        ),
      );
    }
    if (data.containsKey('standard_rate')) {
      context.handle(
        _standardRateMeta,
        standardRate.isAcceptableOrUnknown(
          data['standard_rate']!,
          _standardRateMeta,
        ),
      );
    }
    if (data.containsKey('uom')) {
      context.handle(
        _uomMeta,
        uom.isAcceptableOrUnknown(data['uom']!, _uomMeta),
      );
    } else if (isInserting) {
      context.missing(_uomMeta);
    }
    if (data.containsKey('conversion_factor')) {
      context.handle(
        _conversionFactorMeta,
        conversionFactor.isAcceptableOrUnknown(
          data['conversion_factor']!,
          _conversionFactorMeta,
        ),
      );
    }
    if (data.containsKey('batch_no')) {
      context.handle(
        _batchNoMeta,
        batchNo.isAcceptableOrUnknown(data['batch_no']!, _batchNoMeta),
      );
    }
    if (data.containsKey('serial_no')) {
      context.handle(
        _serialNoMeta,
        serialNo.isAcceptableOrUnknown(data['serial_no']!, _serialNoMeta),
      );
    }
    if (data.containsKey('expiry_date')) {
      context.handle(
        _expiryDateMeta,
        expiryDate.isAcceptableOrUnknown(data['expiry_date']!, _expiryDateMeta),
      );
    }
    if (data.containsKey('qty')) {
      context.handle(
        _qtyMeta,
        qty.isAcceptableOrUnknown(data['qty']!, _qtyMeta),
      );
    } else if (isInserting) {
      context.missing(_qtyMeta);
    }
    if (data.containsKey('rate')) {
      context.handle(
        _rateMeta,
        rate.isAcceptableOrUnknown(data['rate']!, _rateMeta),
      );
    } else if (isInserting) {
      context.missing(_rateMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PosCartLine map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PosCartLine(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      cartId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cart_id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      itemCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_code'],
      ),
      itemName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_name'],
      )!,
      itemGroup: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_group'],
      )!,
      stockUom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stock_uom'],
      )!,
      image: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      hasBatchNo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_batch_no'],
      )!,
      hasSerialNo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_serial_no'],
      )!,
      standardRate: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}standard_rate'],
      ),
      uom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uom'],
      )!,
      conversionFactor: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}conversion_factor'],
      )!,
      batchNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_no'],
      ),
      serialNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}serial_no'],
      ),
      expiryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expiry_date'],
      ),
      qty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}qty'],
      )!,
      rate: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rate'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PosCartLinesTable createAlias(String alias) {
    return $PosCartLinesTable(attachedDatabase, alias);
  }
}

class PosCartLine extends DataClass implements Insertable<PosCartLine> {
  final String id;
  final String cartId;
  final String itemId;
  final String? itemCode;
  final String itemName;
  final String itemGroup;
  final String stockUom;
  final String? image;
  final String? currency;
  final bool hasBatchNo;
  final bool hasSerialNo;
  final double? standardRate;
  final String uom;
  final double conversionFactor;
  final String? batchNo;
  final String? serialNo;
  final String? expiryDate;
  final double qty;
  final double rate;
  final double amount;
  final DateTime updatedAt;
  const PosCartLine({
    required this.id,
    required this.cartId,
    required this.itemId,
    this.itemCode,
    required this.itemName,
    required this.itemGroup,
    required this.stockUom,
    this.image,
    this.currency,
    required this.hasBatchNo,
    required this.hasSerialNo,
    this.standardRate,
    required this.uom,
    required this.conversionFactor,
    this.batchNo,
    this.serialNo,
    this.expiryDate,
    required this.qty,
    required this.rate,
    required this.amount,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['cart_id'] = Variable<String>(cartId);
    map['item_id'] = Variable<String>(itemId);
    if (!nullToAbsent || itemCode != null) {
      map['item_code'] = Variable<String>(itemCode);
    }
    map['item_name'] = Variable<String>(itemName);
    map['item_group'] = Variable<String>(itemGroup);
    map['stock_uom'] = Variable<String>(stockUom);
    if (!nullToAbsent || image != null) {
      map['image'] = Variable<String>(image);
    }
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    map['has_batch_no'] = Variable<bool>(hasBatchNo);
    map['has_serial_no'] = Variable<bool>(hasSerialNo);
    if (!nullToAbsent || standardRate != null) {
      map['standard_rate'] = Variable<double>(standardRate);
    }
    map['uom'] = Variable<String>(uom);
    map['conversion_factor'] = Variable<double>(conversionFactor);
    if (!nullToAbsent || batchNo != null) {
      map['batch_no'] = Variable<String>(batchNo);
    }
    if (!nullToAbsent || serialNo != null) {
      map['serial_no'] = Variable<String>(serialNo);
    }
    if (!nullToAbsent || expiryDate != null) {
      map['expiry_date'] = Variable<String>(expiryDate);
    }
    map['qty'] = Variable<double>(qty);
    map['rate'] = Variable<double>(rate);
    map['amount'] = Variable<double>(amount);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PosCartLinesCompanion toCompanion(bool nullToAbsent) {
    return PosCartLinesCompanion(
      id: Value(id),
      cartId: Value(cartId),
      itemId: Value(itemId),
      itemCode: itemCode == null && nullToAbsent
          ? const Value.absent()
          : Value(itemCode),
      itemName: Value(itemName),
      itemGroup: Value(itemGroup),
      stockUom: Value(stockUom),
      image: image == null && nullToAbsent
          ? const Value.absent()
          : Value(image),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      hasBatchNo: Value(hasBatchNo),
      hasSerialNo: Value(hasSerialNo),
      standardRate: standardRate == null && nullToAbsent
          ? const Value.absent()
          : Value(standardRate),
      uom: Value(uom),
      conversionFactor: Value(conversionFactor),
      batchNo: batchNo == null && nullToAbsent
          ? const Value.absent()
          : Value(batchNo),
      serialNo: serialNo == null && nullToAbsent
          ? const Value.absent()
          : Value(serialNo),
      expiryDate: expiryDate == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryDate),
      qty: Value(qty),
      rate: Value(rate),
      amount: Value(amount),
      updatedAt: Value(updatedAt),
    );
  }

  factory PosCartLine.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PosCartLine(
      id: serializer.fromJson<String>(json['id']),
      cartId: serializer.fromJson<String>(json['cartId']),
      itemId: serializer.fromJson<String>(json['itemId']),
      itemCode: serializer.fromJson<String?>(json['itemCode']),
      itemName: serializer.fromJson<String>(json['itemName']),
      itemGroup: serializer.fromJson<String>(json['itemGroup']),
      stockUom: serializer.fromJson<String>(json['stockUom']),
      image: serializer.fromJson<String?>(json['image']),
      currency: serializer.fromJson<String?>(json['currency']),
      hasBatchNo: serializer.fromJson<bool>(json['hasBatchNo']),
      hasSerialNo: serializer.fromJson<bool>(json['hasSerialNo']),
      standardRate: serializer.fromJson<double?>(json['standardRate']),
      uom: serializer.fromJson<String>(json['uom']),
      conversionFactor: serializer.fromJson<double>(json['conversionFactor']),
      batchNo: serializer.fromJson<String?>(json['batchNo']),
      serialNo: serializer.fromJson<String?>(json['serialNo']),
      expiryDate: serializer.fromJson<String?>(json['expiryDate']),
      qty: serializer.fromJson<double>(json['qty']),
      rate: serializer.fromJson<double>(json['rate']),
      amount: serializer.fromJson<double>(json['amount']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'cartId': serializer.toJson<String>(cartId),
      'itemId': serializer.toJson<String>(itemId),
      'itemCode': serializer.toJson<String?>(itemCode),
      'itemName': serializer.toJson<String>(itemName),
      'itemGroup': serializer.toJson<String>(itemGroup),
      'stockUom': serializer.toJson<String>(stockUom),
      'image': serializer.toJson<String?>(image),
      'currency': serializer.toJson<String?>(currency),
      'hasBatchNo': serializer.toJson<bool>(hasBatchNo),
      'hasSerialNo': serializer.toJson<bool>(hasSerialNo),
      'standardRate': serializer.toJson<double?>(standardRate),
      'uom': serializer.toJson<String>(uom),
      'conversionFactor': serializer.toJson<double>(conversionFactor),
      'batchNo': serializer.toJson<String?>(batchNo),
      'serialNo': serializer.toJson<String?>(serialNo),
      'expiryDate': serializer.toJson<String?>(expiryDate),
      'qty': serializer.toJson<double>(qty),
      'rate': serializer.toJson<double>(rate),
      'amount': serializer.toJson<double>(amount),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PosCartLine copyWith({
    String? id,
    String? cartId,
    String? itemId,
    Value<String?> itemCode = const Value.absent(),
    String? itemName,
    String? itemGroup,
    String? stockUom,
    Value<String?> image = const Value.absent(),
    Value<String?> currency = const Value.absent(),
    bool? hasBatchNo,
    bool? hasSerialNo,
    Value<double?> standardRate = const Value.absent(),
    String? uom,
    double? conversionFactor,
    Value<String?> batchNo = const Value.absent(),
    Value<String?> serialNo = const Value.absent(),
    Value<String?> expiryDate = const Value.absent(),
    double? qty,
    double? rate,
    double? amount,
    DateTime? updatedAt,
  }) => PosCartLine(
    id: id ?? this.id,
    cartId: cartId ?? this.cartId,
    itemId: itemId ?? this.itemId,
    itemCode: itemCode.present ? itemCode.value : this.itemCode,
    itemName: itemName ?? this.itemName,
    itemGroup: itemGroup ?? this.itemGroup,
    stockUom: stockUom ?? this.stockUom,
    image: image.present ? image.value : this.image,
    currency: currency.present ? currency.value : this.currency,
    hasBatchNo: hasBatchNo ?? this.hasBatchNo,
    hasSerialNo: hasSerialNo ?? this.hasSerialNo,
    standardRate: standardRate.present ? standardRate.value : this.standardRate,
    uom: uom ?? this.uom,
    conversionFactor: conversionFactor ?? this.conversionFactor,
    batchNo: batchNo.present ? batchNo.value : this.batchNo,
    serialNo: serialNo.present ? serialNo.value : this.serialNo,
    expiryDate: expiryDate.present ? expiryDate.value : this.expiryDate,
    qty: qty ?? this.qty,
    rate: rate ?? this.rate,
    amount: amount ?? this.amount,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PosCartLine copyWithCompanion(PosCartLinesCompanion data) {
    return PosCartLine(
      id: data.id.present ? data.id.value : this.id,
      cartId: data.cartId.present ? data.cartId.value : this.cartId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      itemCode: data.itemCode.present ? data.itemCode.value : this.itemCode,
      itemName: data.itemName.present ? data.itemName.value : this.itemName,
      itemGroup: data.itemGroup.present ? data.itemGroup.value : this.itemGroup,
      stockUom: data.stockUom.present ? data.stockUom.value : this.stockUom,
      image: data.image.present ? data.image.value : this.image,
      currency: data.currency.present ? data.currency.value : this.currency,
      hasBatchNo: data.hasBatchNo.present
          ? data.hasBatchNo.value
          : this.hasBatchNo,
      hasSerialNo: data.hasSerialNo.present
          ? data.hasSerialNo.value
          : this.hasSerialNo,
      standardRate: data.standardRate.present
          ? data.standardRate.value
          : this.standardRate,
      uom: data.uom.present ? data.uom.value : this.uom,
      conversionFactor: data.conversionFactor.present
          ? data.conversionFactor.value
          : this.conversionFactor,
      batchNo: data.batchNo.present ? data.batchNo.value : this.batchNo,
      serialNo: data.serialNo.present ? data.serialNo.value : this.serialNo,
      expiryDate: data.expiryDate.present
          ? data.expiryDate.value
          : this.expiryDate,
      qty: data.qty.present ? data.qty.value : this.qty,
      rate: data.rate.present ? data.rate.value : this.rate,
      amount: data.amount.present ? data.amount.value : this.amount,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PosCartLine(')
          ..write('id: $id, ')
          ..write('cartId: $cartId, ')
          ..write('itemId: $itemId, ')
          ..write('itemCode: $itemCode, ')
          ..write('itemName: $itemName, ')
          ..write('itemGroup: $itemGroup, ')
          ..write('stockUom: $stockUom, ')
          ..write('image: $image, ')
          ..write('currency: $currency, ')
          ..write('hasBatchNo: $hasBatchNo, ')
          ..write('hasSerialNo: $hasSerialNo, ')
          ..write('standardRate: $standardRate, ')
          ..write('uom: $uom, ')
          ..write('conversionFactor: $conversionFactor, ')
          ..write('batchNo: $batchNo, ')
          ..write('serialNo: $serialNo, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('qty: $qty, ')
          ..write('rate: $rate, ')
          ..write('amount: $amount, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    cartId,
    itemId,
    itemCode,
    itemName,
    itemGroup,
    stockUom,
    image,
    currency,
    hasBatchNo,
    hasSerialNo,
    standardRate,
    uom,
    conversionFactor,
    batchNo,
    serialNo,
    expiryDate,
    qty,
    rate,
    amount,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PosCartLine &&
          other.id == this.id &&
          other.cartId == this.cartId &&
          other.itemId == this.itemId &&
          other.itemCode == this.itemCode &&
          other.itemName == this.itemName &&
          other.itemGroup == this.itemGroup &&
          other.stockUom == this.stockUom &&
          other.image == this.image &&
          other.currency == this.currency &&
          other.hasBatchNo == this.hasBatchNo &&
          other.hasSerialNo == this.hasSerialNo &&
          other.standardRate == this.standardRate &&
          other.uom == this.uom &&
          other.conversionFactor == this.conversionFactor &&
          other.batchNo == this.batchNo &&
          other.serialNo == this.serialNo &&
          other.expiryDate == this.expiryDate &&
          other.qty == this.qty &&
          other.rate == this.rate &&
          other.amount == this.amount &&
          other.updatedAt == this.updatedAt);
}

class PosCartLinesCompanion extends UpdateCompanion<PosCartLine> {
  final Value<String> id;
  final Value<String> cartId;
  final Value<String> itemId;
  final Value<String?> itemCode;
  final Value<String> itemName;
  final Value<String> itemGroup;
  final Value<String> stockUom;
  final Value<String?> image;
  final Value<String?> currency;
  final Value<bool> hasBatchNo;
  final Value<bool> hasSerialNo;
  final Value<double?> standardRate;
  final Value<String> uom;
  final Value<double> conversionFactor;
  final Value<String?> batchNo;
  final Value<String?> serialNo;
  final Value<String?> expiryDate;
  final Value<double> qty;
  final Value<double> rate;
  final Value<double> amount;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PosCartLinesCompanion({
    this.id = const Value.absent(),
    this.cartId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.itemCode = const Value.absent(),
    this.itemName = const Value.absent(),
    this.itemGroup = const Value.absent(),
    this.stockUom = const Value.absent(),
    this.image = const Value.absent(),
    this.currency = const Value.absent(),
    this.hasBatchNo = const Value.absent(),
    this.hasSerialNo = const Value.absent(),
    this.standardRate = const Value.absent(),
    this.uom = const Value.absent(),
    this.conversionFactor = const Value.absent(),
    this.batchNo = const Value.absent(),
    this.serialNo = const Value.absent(),
    this.expiryDate = const Value.absent(),
    this.qty = const Value.absent(),
    this.rate = const Value.absent(),
    this.amount = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PosCartLinesCompanion.insert({
    required String id,
    required String cartId,
    required String itemId,
    this.itemCode = const Value.absent(),
    required String itemName,
    required String itemGroup,
    required String stockUom,
    this.image = const Value.absent(),
    this.currency = const Value.absent(),
    this.hasBatchNo = const Value.absent(),
    this.hasSerialNo = const Value.absent(),
    this.standardRate = const Value.absent(),
    required String uom,
    this.conversionFactor = const Value.absent(),
    this.batchNo = const Value.absent(),
    this.serialNo = const Value.absent(),
    this.expiryDate = const Value.absent(),
    required double qty,
    required double rate,
    required double amount,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       cartId = Value(cartId),
       itemId = Value(itemId),
       itemName = Value(itemName),
       itemGroup = Value(itemGroup),
       stockUom = Value(stockUom),
       uom = Value(uom),
       qty = Value(qty),
       rate = Value(rate),
       amount = Value(amount);
  static Insertable<PosCartLine> custom({
    Expression<String>? id,
    Expression<String>? cartId,
    Expression<String>? itemId,
    Expression<String>? itemCode,
    Expression<String>? itemName,
    Expression<String>? itemGroup,
    Expression<String>? stockUom,
    Expression<String>? image,
    Expression<String>? currency,
    Expression<bool>? hasBatchNo,
    Expression<bool>? hasSerialNo,
    Expression<double>? standardRate,
    Expression<String>? uom,
    Expression<double>? conversionFactor,
    Expression<String>? batchNo,
    Expression<String>? serialNo,
    Expression<String>? expiryDate,
    Expression<double>? qty,
    Expression<double>? rate,
    Expression<double>? amount,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cartId != null) 'cart_id': cartId,
      if (itemId != null) 'item_id': itemId,
      if (itemCode != null) 'item_code': itemCode,
      if (itemName != null) 'item_name': itemName,
      if (itemGroup != null) 'item_group': itemGroup,
      if (stockUom != null) 'stock_uom': stockUom,
      if (image != null) 'image': image,
      if (currency != null) 'currency': currency,
      if (hasBatchNo != null) 'has_batch_no': hasBatchNo,
      if (hasSerialNo != null) 'has_serial_no': hasSerialNo,
      if (standardRate != null) 'standard_rate': standardRate,
      if (uom != null) 'uom': uom,
      if (conversionFactor != null) 'conversion_factor': conversionFactor,
      if (batchNo != null) 'batch_no': batchNo,
      if (serialNo != null) 'serial_no': serialNo,
      if (expiryDate != null) 'expiry_date': expiryDate,
      if (qty != null) 'qty': qty,
      if (rate != null) 'rate': rate,
      if (amount != null) 'amount': amount,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PosCartLinesCompanion copyWith({
    Value<String>? id,
    Value<String>? cartId,
    Value<String>? itemId,
    Value<String?>? itemCode,
    Value<String>? itemName,
    Value<String>? itemGroup,
    Value<String>? stockUom,
    Value<String?>? image,
    Value<String?>? currency,
    Value<bool>? hasBatchNo,
    Value<bool>? hasSerialNo,
    Value<double?>? standardRate,
    Value<String>? uom,
    Value<double>? conversionFactor,
    Value<String?>? batchNo,
    Value<String?>? serialNo,
    Value<String?>? expiryDate,
    Value<double>? qty,
    Value<double>? rate,
    Value<double>? amount,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PosCartLinesCompanion(
      id: id ?? this.id,
      cartId: cartId ?? this.cartId,
      itemId: itemId ?? this.itemId,
      itemCode: itemCode ?? this.itemCode,
      itemName: itemName ?? this.itemName,
      itemGroup: itemGroup ?? this.itemGroup,
      stockUom: stockUom ?? this.stockUom,
      image: image ?? this.image,
      currency: currency ?? this.currency,
      hasBatchNo: hasBatchNo ?? this.hasBatchNo,
      hasSerialNo: hasSerialNo ?? this.hasSerialNo,
      standardRate: standardRate ?? this.standardRate,
      uom: uom ?? this.uom,
      conversionFactor: conversionFactor ?? this.conversionFactor,
      batchNo: batchNo ?? this.batchNo,
      serialNo: serialNo ?? this.serialNo,
      expiryDate: expiryDate ?? this.expiryDate,
      qty: qty ?? this.qty,
      rate: rate ?? this.rate,
      amount: amount ?? this.amount,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (cartId.present) {
      map['cart_id'] = Variable<String>(cartId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (itemCode.present) {
      map['item_code'] = Variable<String>(itemCode.value);
    }
    if (itemName.present) {
      map['item_name'] = Variable<String>(itemName.value);
    }
    if (itemGroup.present) {
      map['item_group'] = Variable<String>(itemGroup.value);
    }
    if (stockUom.present) {
      map['stock_uom'] = Variable<String>(stockUom.value);
    }
    if (image.present) {
      map['image'] = Variable<String>(image.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (hasBatchNo.present) {
      map['has_batch_no'] = Variable<bool>(hasBatchNo.value);
    }
    if (hasSerialNo.present) {
      map['has_serial_no'] = Variable<bool>(hasSerialNo.value);
    }
    if (standardRate.present) {
      map['standard_rate'] = Variable<double>(standardRate.value);
    }
    if (uom.present) {
      map['uom'] = Variable<String>(uom.value);
    }
    if (conversionFactor.present) {
      map['conversion_factor'] = Variable<double>(conversionFactor.value);
    }
    if (batchNo.present) {
      map['batch_no'] = Variable<String>(batchNo.value);
    }
    if (serialNo.present) {
      map['serial_no'] = Variable<String>(serialNo.value);
    }
    if (expiryDate.present) {
      map['expiry_date'] = Variable<String>(expiryDate.value);
    }
    if (qty.present) {
      map['qty'] = Variable<double>(qty.value);
    }
    if (rate.present) {
      map['rate'] = Variable<double>(rate.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PosCartLinesCompanion(')
          ..write('id: $id, ')
          ..write('cartId: $cartId, ')
          ..write('itemId: $itemId, ')
          ..write('itemCode: $itemCode, ')
          ..write('itemName: $itemName, ')
          ..write('itemGroup: $itemGroup, ')
          ..write('stockUom: $stockUom, ')
          ..write('image: $image, ')
          ..write('currency: $currency, ')
          ..write('hasBatchNo: $hasBatchNo, ')
          ..write('hasSerialNo: $hasSerialNo, ')
          ..write('standardRate: $standardRate, ')
          ..write('uom: $uom, ')
          ..write('conversionFactor: $conversionFactor, ')
          ..write('batchNo: $batchNo, ')
          ..write('serialNo: $serialNo, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('qty: $qty, ')
          ..write('rate: $rate, ')
          ..write('amount: $amount, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PopCartsTable extends PopCarts with TableInfo<$PopCartsTable, PopCart> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PopCartsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _supplierMeta = const VerificationMeta(
    'supplier',
  );
  @override
  late final GeneratedColumn<String> supplier = GeneratedColumn<String>(
    'supplier',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _companyMeta = const VerificationMeta(
    'company',
  );
  @override
  late final GeneratedColumn<String> company = GeneratedColumn<String>(
    'company',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _warehouseMeta = const VerificationMeta(
    'warehouse',
  );
  @override
  late final GeneratedColumn<String> warehouse = GeneratedColumn<String>(
    'warehouse',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _postingDateMeta = const VerificationMeta(
    'postingDate',
  );
  @override
  late final GeneratedColumn<String> postingDate = GeneratedColumn<String>(
    'posting_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<String> dueDate = GeneratedColumn<String>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isPaidMeta = const VerificationMeta('isPaid');
  @override
  late final GeneratedColumn<bool> isPaid = GeneratedColumn<bool>(
    'is_paid',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_paid" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _paymentModeMeta = const VerificationMeta(
    'paymentMode',
  );
  @override
  late final GeneratedColumn<String> paymentMode = GeneratedColumn<String>(
    'payment_mode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cashBankAccountMeta = const VerificationMeta(
    'cashBankAccount',
  );
  @override
  late final GeneratedColumn<String> cashBankAccount = GeneratedColumn<String>(
    'cash_bank_account',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paidAmountMeta = const VerificationMeta(
    'paidAmount',
  );
  @override
  late final GeneratedColumn<double> paidAmount = GeneratedColumn<double>(
    'paid_amount',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('open'),
  );
  static const VerificationMeta _serverInvoiceIdMeta = const VerificationMeta(
    'serverInvoiceId',
  );
  @override
  late final GeneratedColumn<String> serverInvoiceId = GeneratedColumn<String>(
    'server_invoice_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    supplier,
    company,
    warehouse,
    postingDate,
    dueDate,
    currency,
    isPaid,
    paymentMode,
    cashBankAccount,
    paidAmount,
    status,
    serverInvoiceId,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pop_carts';
  @override
  VerificationContext validateIntegrity(
    Insertable<PopCart> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('supplier')) {
      context.handle(
        _supplierMeta,
        supplier.isAcceptableOrUnknown(data['supplier']!, _supplierMeta),
      );
    }
    if (data.containsKey('company')) {
      context.handle(
        _companyMeta,
        company.isAcceptableOrUnknown(data['company']!, _companyMeta),
      );
    }
    if (data.containsKey('warehouse')) {
      context.handle(
        _warehouseMeta,
        warehouse.isAcceptableOrUnknown(data['warehouse']!, _warehouseMeta),
      );
    }
    if (data.containsKey('posting_date')) {
      context.handle(
        _postingDateMeta,
        postingDate.isAcceptableOrUnknown(
          data['posting_date']!,
          _postingDateMeta,
        ),
      );
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('is_paid')) {
      context.handle(
        _isPaidMeta,
        isPaid.isAcceptableOrUnknown(data['is_paid']!, _isPaidMeta),
      );
    }
    if (data.containsKey('payment_mode')) {
      context.handle(
        _paymentModeMeta,
        paymentMode.isAcceptableOrUnknown(
          data['payment_mode']!,
          _paymentModeMeta,
        ),
      );
    }
    if (data.containsKey('cash_bank_account')) {
      context.handle(
        _cashBankAccountMeta,
        cashBankAccount.isAcceptableOrUnknown(
          data['cash_bank_account']!,
          _cashBankAccountMeta,
        ),
      );
    }
    if (data.containsKey('paid_amount')) {
      context.handle(
        _paidAmountMeta,
        paidAmount.isAcceptableOrUnknown(data['paid_amount']!, _paidAmountMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('server_invoice_id')) {
      context.handle(
        _serverInvoiceIdMeta,
        serverInvoiceId.isAcceptableOrUnknown(
          data['server_invoice_id']!,
          _serverInvoiceIdMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PopCart map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PopCart(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      supplier: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}supplier'],
      ),
      company: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}company'],
      ),
      warehouse: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}warehouse'],
      ),
      postingDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}posting_date'],
      ),
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}due_date'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      isPaid: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_paid'],
      )!,
      paymentMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_mode'],
      ),
      cashBankAccount: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cash_bank_account'],
      ),
      paidAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}paid_amount'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      serverInvoiceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_invoice_id'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PopCartsTable createAlias(String alias) {
    return $PopCartsTable(attachedDatabase, alias);
  }
}

class PopCart extends DataClass implements Insertable<PopCart> {
  final String id;
  final String userId;
  final String? supplier;
  final String? company;
  final String? warehouse;
  final String? postingDate;
  final String? dueDate;
  final String? currency;
  final bool isPaid;
  final String? paymentMode;
  final String? cashBankAccount;
  final double? paidAmount;
  final String status;
  final String? serverInvoiceId;
  final DateTime updatedAt;
  const PopCart({
    required this.id,
    required this.userId,
    this.supplier,
    this.company,
    this.warehouse,
    this.postingDate,
    this.dueDate,
    this.currency,
    required this.isPaid,
    this.paymentMode,
    this.cashBankAccount,
    this.paidAmount,
    required this.status,
    this.serverInvoiceId,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || supplier != null) {
      map['supplier'] = Variable<String>(supplier);
    }
    if (!nullToAbsent || company != null) {
      map['company'] = Variable<String>(company);
    }
    if (!nullToAbsent || warehouse != null) {
      map['warehouse'] = Variable<String>(warehouse);
    }
    if (!nullToAbsent || postingDate != null) {
      map['posting_date'] = Variable<String>(postingDate);
    }
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<String>(dueDate);
    }
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    map['is_paid'] = Variable<bool>(isPaid);
    if (!nullToAbsent || paymentMode != null) {
      map['payment_mode'] = Variable<String>(paymentMode);
    }
    if (!nullToAbsent || cashBankAccount != null) {
      map['cash_bank_account'] = Variable<String>(cashBankAccount);
    }
    if (!nullToAbsent || paidAmount != null) {
      map['paid_amount'] = Variable<double>(paidAmount);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || serverInvoiceId != null) {
      map['server_invoice_id'] = Variable<String>(serverInvoiceId);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PopCartsCompanion toCompanion(bool nullToAbsent) {
    return PopCartsCompanion(
      id: Value(id),
      userId: Value(userId),
      supplier: supplier == null && nullToAbsent
          ? const Value.absent()
          : Value(supplier),
      company: company == null && nullToAbsent
          ? const Value.absent()
          : Value(company),
      warehouse: warehouse == null && nullToAbsent
          ? const Value.absent()
          : Value(warehouse),
      postingDate: postingDate == null && nullToAbsent
          ? const Value.absent()
          : Value(postingDate),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      isPaid: Value(isPaid),
      paymentMode: paymentMode == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentMode),
      cashBankAccount: cashBankAccount == null && nullToAbsent
          ? const Value.absent()
          : Value(cashBankAccount),
      paidAmount: paidAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(paidAmount),
      status: Value(status),
      serverInvoiceId: serverInvoiceId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverInvoiceId),
      updatedAt: Value(updatedAt),
    );
  }

  factory PopCart.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PopCart(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      supplier: serializer.fromJson<String?>(json['supplier']),
      company: serializer.fromJson<String?>(json['company']),
      warehouse: serializer.fromJson<String?>(json['warehouse']),
      postingDate: serializer.fromJson<String?>(json['postingDate']),
      dueDate: serializer.fromJson<String?>(json['dueDate']),
      currency: serializer.fromJson<String?>(json['currency']),
      isPaid: serializer.fromJson<bool>(json['isPaid']),
      paymentMode: serializer.fromJson<String?>(json['paymentMode']),
      cashBankAccount: serializer.fromJson<String?>(json['cashBankAccount']),
      paidAmount: serializer.fromJson<double?>(json['paidAmount']),
      status: serializer.fromJson<String>(json['status']),
      serverInvoiceId: serializer.fromJson<String?>(json['serverInvoiceId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'supplier': serializer.toJson<String?>(supplier),
      'company': serializer.toJson<String?>(company),
      'warehouse': serializer.toJson<String?>(warehouse),
      'postingDate': serializer.toJson<String?>(postingDate),
      'dueDate': serializer.toJson<String?>(dueDate),
      'currency': serializer.toJson<String?>(currency),
      'isPaid': serializer.toJson<bool>(isPaid),
      'paymentMode': serializer.toJson<String?>(paymentMode),
      'cashBankAccount': serializer.toJson<String?>(cashBankAccount),
      'paidAmount': serializer.toJson<double?>(paidAmount),
      'status': serializer.toJson<String>(status),
      'serverInvoiceId': serializer.toJson<String?>(serverInvoiceId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PopCart copyWith({
    String? id,
    String? userId,
    Value<String?> supplier = const Value.absent(),
    Value<String?> company = const Value.absent(),
    Value<String?> warehouse = const Value.absent(),
    Value<String?> postingDate = const Value.absent(),
    Value<String?> dueDate = const Value.absent(),
    Value<String?> currency = const Value.absent(),
    bool? isPaid,
    Value<String?> paymentMode = const Value.absent(),
    Value<String?> cashBankAccount = const Value.absent(),
    Value<double?> paidAmount = const Value.absent(),
    String? status,
    Value<String?> serverInvoiceId = const Value.absent(),
    DateTime? updatedAt,
  }) => PopCart(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    supplier: supplier.present ? supplier.value : this.supplier,
    company: company.present ? company.value : this.company,
    warehouse: warehouse.present ? warehouse.value : this.warehouse,
    postingDate: postingDate.present ? postingDate.value : this.postingDate,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    currency: currency.present ? currency.value : this.currency,
    isPaid: isPaid ?? this.isPaid,
    paymentMode: paymentMode.present ? paymentMode.value : this.paymentMode,
    cashBankAccount: cashBankAccount.present
        ? cashBankAccount.value
        : this.cashBankAccount,
    paidAmount: paidAmount.present ? paidAmount.value : this.paidAmount,
    status: status ?? this.status,
    serverInvoiceId: serverInvoiceId.present
        ? serverInvoiceId.value
        : this.serverInvoiceId,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PopCart copyWithCompanion(PopCartsCompanion data) {
    return PopCart(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      supplier: data.supplier.present ? data.supplier.value : this.supplier,
      company: data.company.present ? data.company.value : this.company,
      warehouse: data.warehouse.present ? data.warehouse.value : this.warehouse,
      postingDate: data.postingDate.present
          ? data.postingDate.value
          : this.postingDate,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      currency: data.currency.present ? data.currency.value : this.currency,
      isPaid: data.isPaid.present ? data.isPaid.value : this.isPaid,
      paymentMode: data.paymentMode.present
          ? data.paymentMode.value
          : this.paymentMode,
      cashBankAccount: data.cashBankAccount.present
          ? data.cashBankAccount.value
          : this.cashBankAccount,
      paidAmount: data.paidAmount.present
          ? data.paidAmount.value
          : this.paidAmount,
      status: data.status.present ? data.status.value : this.status,
      serverInvoiceId: data.serverInvoiceId.present
          ? data.serverInvoiceId.value
          : this.serverInvoiceId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PopCart(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('supplier: $supplier, ')
          ..write('company: $company, ')
          ..write('warehouse: $warehouse, ')
          ..write('postingDate: $postingDate, ')
          ..write('dueDate: $dueDate, ')
          ..write('currency: $currency, ')
          ..write('isPaid: $isPaid, ')
          ..write('paymentMode: $paymentMode, ')
          ..write('cashBankAccount: $cashBankAccount, ')
          ..write('paidAmount: $paidAmount, ')
          ..write('status: $status, ')
          ..write('serverInvoiceId: $serverInvoiceId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    supplier,
    company,
    warehouse,
    postingDate,
    dueDate,
    currency,
    isPaid,
    paymentMode,
    cashBankAccount,
    paidAmount,
    status,
    serverInvoiceId,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PopCart &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.supplier == this.supplier &&
          other.company == this.company &&
          other.warehouse == this.warehouse &&
          other.postingDate == this.postingDate &&
          other.dueDate == this.dueDate &&
          other.currency == this.currency &&
          other.isPaid == this.isPaid &&
          other.paymentMode == this.paymentMode &&
          other.cashBankAccount == this.cashBankAccount &&
          other.paidAmount == this.paidAmount &&
          other.status == this.status &&
          other.serverInvoiceId == this.serverInvoiceId &&
          other.updatedAt == this.updatedAt);
}

class PopCartsCompanion extends UpdateCompanion<PopCart> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String?> supplier;
  final Value<String?> company;
  final Value<String?> warehouse;
  final Value<String?> postingDate;
  final Value<String?> dueDate;
  final Value<String?> currency;
  final Value<bool> isPaid;
  final Value<String?> paymentMode;
  final Value<String?> cashBankAccount;
  final Value<double?> paidAmount;
  final Value<String> status;
  final Value<String?> serverInvoiceId;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PopCartsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.supplier = const Value.absent(),
    this.company = const Value.absent(),
    this.warehouse = const Value.absent(),
    this.postingDate = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.currency = const Value.absent(),
    this.isPaid = const Value.absent(),
    this.paymentMode = const Value.absent(),
    this.cashBankAccount = const Value.absent(),
    this.paidAmount = const Value.absent(),
    this.status = const Value.absent(),
    this.serverInvoiceId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PopCartsCompanion.insert({
    required String id,
    required String userId,
    this.supplier = const Value.absent(),
    this.company = const Value.absent(),
    this.warehouse = const Value.absent(),
    this.postingDate = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.currency = const Value.absent(),
    this.isPaid = const Value.absent(),
    this.paymentMode = const Value.absent(),
    this.cashBankAccount = const Value.absent(),
    this.paidAmount = const Value.absent(),
    this.status = const Value.absent(),
    this.serverInvoiceId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       userId = Value(userId);
  static Insertable<PopCart> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? supplier,
    Expression<String>? company,
    Expression<String>? warehouse,
    Expression<String>? postingDate,
    Expression<String>? dueDate,
    Expression<String>? currency,
    Expression<bool>? isPaid,
    Expression<String>? paymentMode,
    Expression<String>? cashBankAccount,
    Expression<double>? paidAmount,
    Expression<String>? status,
    Expression<String>? serverInvoiceId,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (supplier != null) 'supplier': supplier,
      if (company != null) 'company': company,
      if (warehouse != null) 'warehouse': warehouse,
      if (postingDate != null) 'posting_date': postingDate,
      if (dueDate != null) 'due_date': dueDate,
      if (currency != null) 'currency': currency,
      if (isPaid != null) 'is_paid': isPaid,
      if (paymentMode != null) 'payment_mode': paymentMode,
      if (cashBankAccount != null) 'cash_bank_account': cashBankAccount,
      if (paidAmount != null) 'paid_amount': paidAmount,
      if (status != null) 'status': status,
      if (serverInvoiceId != null) 'server_invoice_id': serverInvoiceId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PopCartsCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String?>? supplier,
    Value<String?>? company,
    Value<String?>? warehouse,
    Value<String?>? postingDate,
    Value<String?>? dueDate,
    Value<String?>? currency,
    Value<bool>? isPaid,
    Value<String?>? paymentMode,
    Value<String?>? cashBankAccount,
    Value<double?>? paidAmount,
    Value<String>? status,
    Value<String?>? serverInvoiceId,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PopCartsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      supplier: supplier ?? this.supplier,
      company: company ?? this.company,
      warehouse: warehouse ?? this.warehouse,
      postingDate: postingDate ?? this.postingDate,
      dueDate: dueDate ?? this.dueDate,
      currency: currency ?? this.currency,
      isPaid: isPaid ?? this.isPaid,
      paymentMode: paymentMode ?? this.paymentMode,
      cashBankAccount: cashBankAccount ?? this.cashBankAccount,
      paidAmount: paidAmount ?? this.paidAmount,
      status: status ?? this.status,
      serverInvoiceId: serverInvoiceId ?? this.serverInvoiceId,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (supplier.present) {
      map['supplier'] = Variable<String>(supplier.value);
    }
    if (company.present) {
      map['company'] = Variable<String>(company.value);
    }
    if (warehouse.present) {
      map['warehouse'] = Variable<String>(warehouse.value);
    }
    if (postingDate.present) {
      map['posting_date'] = Variable<String>(postingDate.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<String>(dueDate.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (isPaid.present) {
      map['is_paid'] = Variable<bool>(isPaid.value);
    }
    if (paymentMode.present) {
      map['payment_mode'] = Variable<String>(paymentMode.value);
    }
    if (cashBankAccount.present) {
      map['cash_bank_account'] = Variable<String>(cashBankAccount.value);
    }
    if (paidAmount.present) {
      map['paid_amount'] = Variable<double>(paidAmount.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (serverInvoiceId.present) {
      map['server_invoice_id'] = Variable<String>(serverInvoiceId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PopCartsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('supplier: $supplier, ')
          ..write('company: $company, ')
          ..write('warehouse: $warehouse, ')
          ..write('postingDate: $postingDate, ')
          ..write('dueDate: $dueDate, ')
          ..write('currency: $currency, ')
          ..write('isPaid: $isPaid, ')
          ..write('paymentMode: $paymentMode, ')
          ..write('cashBankAccount: $cashBankAccount, ')
          ..write('paidAmount: $paidAmount, ')
          ..write('status: $status, ')
          ..write('serverInvoiceId: $serverInvoiceId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PopCartLinesTable extends PopCartLines
    with TableInfo<$PopCartLinesTable, PopCartLine> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PopCartLinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cartIdMeta = const VerificationMeta('cartId');
  @override
  late final GeneratedColumn<String> cartId = GeneratedColumn<String>(
    'cart_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemCodeMeta = const VerificationMeta(
    'itemCode',
  );
  @override
  late final GeneratedColumn<String> itemCode = GeneratedColumn<String>(
    'item_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _itemNameMeta = const VerificationMeta(
    'itemName',
  );
  @override
  late final GeneratedColumn<String> itemName = GeneratedColumn<String>(
    'item_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stockUomMeta = const VerificationMeta(
    'stockUom',
  );
  @override
  late final GeneratedColumn<String> stockUom = GeneratedColumn<String>(
    'stock_uom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imageMeta = const VerificationMeta('image');
  @override
  late final GeneratedColumn<String> image = GeneratedColumn<String>(
    'image',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uomMeta = const VerificationMeta('uom');
  @override
  late final GeneratedColumn<String> uom = GeneratedColumn<String>(
    'uom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _conversionFactorMeta = const VerificationMeta(
    'conversionFactor',
  );
  @override
  late final GeneratedColumn<double> conversionFactor = GeneratedColumn<double>(
    'conversion_factor',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _batchNoMeta = const VerificationMeta(
    'batchNo',
  );
  @override
  late final GeneratedColumn<String> batchNo = GeneratedColumn<String>(
    'batch_no',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serialNoMeta = const VerificationMeta(
    'serialNo',
  );
  @override
  late final GeneratedColumn<String> serialNo = GeneratedColumn<String>(
    'serial_no',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expiryDateMeta = const VerificationMeta(
    'expiryDate',
  );
  @override
  late final GeneratedColumn<String> expiryDate = GeneratedColumn<String>(
    'expiry_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _qtyMeta = const VerificationMeta('qty');
  @override
  late final GeneratedColumn<double> qty = GeneratedColumn<double>(
    'qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rateMeta = const VerificationMeta('rate');
  @override
  late final GeneratedColumn<double> rate = GeneratedColumn<double>(
    'rate',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<double> amount = GeneratedColumn<double>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cartId,
    itemId,
    itemCode,
    itemName,
    stockUom,
    barcode,
    image,
    currency,
    uom,
    conversionFactor,
    batchNo,
    serialNo,
    expiryDate,
    qty,
    rate,
    amount,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pop_cart_lines';
  @override
  VerificationContext validateIntegrity(
    Insertable<PopCartLine> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('cart_id')) {
      context.handle(
        _cartIdMeta,
        cartId.isAcceptableOrUnknown(data['cart_id']!, _cartIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cartIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('item_code')) {
      context.handle(
        _itemCodeMeta,
        itemCode.isAcceptableOrUnknown(data['item_code']!, _itemCodeMeta),
      );
    }
    if (data.containsKey('item_name')) {
      context.handle(
        _itemNameMeta,
        itemName.isAcceptableOrUnknown(data['item_name']!, _itemNameMeta),
      );
    } else if (isInserting) {
      context.missing(_itemNameMeta);
    }
    if (data.containsKey('stock_uom')) {
      context.handle(
        _stockUomMeta,
        stockUom.isAcceptableOrUnknown(data['stock_uom']!, _stockUomMeta),
      );
    } else if (isInserting) {
      context.missing(_stockUomMeta);
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('image')) {
      context.handle(
        _imageMeta,
        image.isAcceptableOrUnknown(data['image']!, _imageMeta),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('uom')) {
      context.handle(
        _uomMeta,
        uom.isAcceptableOrUnknown(data['uom']!, _uomMeta),
      );
    } else if (isInserting) {
      context.missing(_uomMeta);
    }
    if (data.containsKey('conversion_factor')) {
      context.handle(
        _conversionFactorMeta,
        conversionFactor.isAcceptableOrUnknown(
          data['conversion_factor']!,
          _conversionFactorMeta,
        ),
      );
    }
    if (data.containsKey('batch_no')) {
      context.handle(
        _batchNoMeta,
        batchNo.isAcceptableOrUnknown(data['batch_no']!, _batchNoMeta),
      );
    }
    if (data.containsKey('serial_no')) {
      context.handle(
        _serialNoMeta,
        serialNo.isAcceptableOrUnknown(data['serial_no']!, _serialNoMeta),
      );
    }
    if (data.containsKey('expiry_date')) {
      context.handle(
        _expiryDateMeta,
        expiryDate.isAcceptableOrUnknown(data['expiry_date']!, _expiryDateMeta),
      );
    }
    if (data.containsKey('qty')) {
      context.handle(
        _qtyMeta,
        qty.isAcceptableOrUnknown(data['qty']!, _qtyMeta),
      );
    } else if (isInserting) {
      context.missing(_qtyMeta);
    }
    if (data.containsKey('rate')) {
      context.handle(
        _rateMeta,
        rate.isAcceptableOrUnknown(data['rate']!, _rateMeta),
      );
    } else if (isInserting) {
      context.missing(_rateMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PopCartLine map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PopCartLine(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      cartId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cart_id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      itemCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_code'],
      ),
      itemName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_name'],
      )!,
      stockUom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stock_uom'],
      )!,
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      image: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      uom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uom'],
      )!,
      conversionFactor: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}conversion_factor'],
      )!,
      batchNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_no'],
      ),
      serialNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}serial_no'],
      ),
      expiryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expiry_date'],
      ),
      qty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}qty'],
      )!,
      rate: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rate'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PopCartLinesTable createAlias(String alias) {
    return $PopCartLinesTable(attachedDatabase, alias);
  }
}

class PopCartLine extends DataClass implements Insertable<PopCartLine> {
  final String id;
  final String cartId;
  final String itemId;
  final String? itemCode;
  final String itemName;
  final String stockUom;
  final String? barcode;
  final String? image;
  final String? currency;
  final String uom;
  final double conversionFactor;
  final String? batchNo;
  final String? serialNo;
  final String? expiryDate;
  final double qty;
  final double rate;
  final double amount;
  final DateTime updatedAt;
  const PopCartLine({
    required this.id,
    required this.cartId,
    required this.itemId,
    this.itemCode,
    required this.itemName,
    required this.stockUom,
    this.barcode,
    this.image,
    this.currency,
    required this.uom,
    required this.conversionFactor,
    this.batchNo,
    this.serialNo,
    this.expiryDate,
    required this.qty,
    required this.rate,
    required this.amount,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['cart_id'] = Variable<String>(cartId);
    map['item_id'] = Variable<String>(itemId);
    if (!nullToAbsent || itemCode != null) {
      map['item_code'] = Variable<String>(itemCode);
    }
    map['item_name'] = Variable<String>(itemName);
    map['stock_uom'] = Variable<String>(stockUom);
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    if (!nullToAbsent || image != null) {
      map['image'] = Variable<String>(image);
    }
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    map['uom'] = Variable<String>(uom);
    map['conversion_factor'] = Variable<double>(conversionFactor);
    if (!nullToAbsent || batchNo != null) {
      map['batch_no'] = Variable<String>(batchNo);
    }
    if (!nullToAbsent || serialNo != null) {
      map['serial_no'] = Variable<String>(serialNo);
    }
    if (!nullToAbsent || expiryDate != null) {
      map['expiry_date'] = Variable<String>(expiryDate);
    }
    map['qty'] = Variable<double>(qty);
    map['rate'] = Variable<double>(rate);
    map['amount'] = Variable<double>(amount);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PopCartLinesCompanion toCompanion(bool nullToAbsent) {
    return PopCartLinesCompanion(
      id: Value(id),
      cartId: Value(cartId),
      itemId: Value(itemId),
      itemCode: itemCode == null && nullToAbsent
          ? const Value.absent()
          : Value(itemCode),
      itemName: Value(itemName),
      stockUom: Value(stockUom),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      image: image == null && nullToAbsent
          ? const Value.absent()
          : Value(image),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      uom: Value(uom),
      conversionFactor: Value(conversionFactor),
      batchNo: batchNo == null && nullToAbsent
          ? const Value.absent()
          : Value(batchNo),
      serialNo: serialNo == null && nullToAbsent
          ? const Value.absent()
          : Value(serialNo),
      expiryDate: expiryDate == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryDate),
      qty: Value(qty),
      rate: Value(rate),
      amount: Value(amount),
      updatedAt: Value(updatedAt),
    );
  }

  factory PopCartLine.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PopCartLine(
      id: serializer.fromJson<String>(json['id']),
      cartId: serializer.fromJson<String>(json['cartId']),
      itemId: serializer.fromJson<String>(json['itemId']),
      itemCode: serializer.fromJson<String?>(json['itemCode']),
      itemName: serializer.fromJson<String>(json['itemName']),
      stockUom: serializer.fromJson<String>(json['stockUom']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      image: serializer.fromJson<String?>(json['image']),
      currency: serializer.fromJson<String?>(json['currency']),
      uom: serializer.fromJson<String>(json['uom']),
      conversionFactor: serializer.fromJson<double>(json['conversionFactor']),
      batchNo: serializer.fromJson<String?>(json['batchNo']),
      serialNo: serializer.fromJson<String?>(json['serialNo']),
      expiryDate: serializer.fromJson<String?>(json['expiryDate']),
      qty: serializer.fromJson<double>(json['qty']),
      rate: serializer.fromJson<double>(json['rate']),
      amount: serializer.fromJson<double>(json['amount']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'cartId': serializer.toJson<String>(cartId),
      'itemId': serializer.toJson<String>(itemId),
      'itemCode': serializer.toJson<String?>(itemCode),
      'itemName': serializer.toJson<String>(itemName),
      'stockUom': serializer.toJson<String>(stockUom),
      'barcode': serializer.toJson<String?>(barcode),
      'image': serializer.toJson<String?>(image),
      'currency': serializer.toJson<String?>(currency),
      'uom': serializer.toJson<String>(uom),
      'conversionFactor': serializer.toJson<double>(conversionFactor),
      'batchNo': serializer.toJson<String?>(batchNo),
      'serialNo': serializer.toJson<String?>(serialNo),
      'expiryDate': serializer.toJson<String?>(expiryDate),
      'qty': serializer.toJson<double>(qty),
      'rate': serializer.toJson<double>(rate),
      'amount': serializer.toJson<double>(amount),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PopCartLine copyWith({
    String? id,
    String? cartId,
    String? itemId,
    Value<String?> itemCode = const Value.absent(),
    String? itemName,
    String? stockUom,
    Value<String?> barcode = const Value.absent(),
    Value<String?> image = const Value.absent(),
    Value<String?> currency = const Value.absent(),
    String? uom,
    double? conversionFactor,
    Value<String?> batchNo = const Value.absent(),
    Value<String?> serialNo = const Value.absent(),
    Value<String?> expiryDate = const Value.absent(),
    double? qty,
    double? rate,
    double? amount,
    DateTime? updatedAt,
  }) => PopCartLine(
    id: id ?? this.id,
    cartId: cartId ?? this.cartId,
    itemId: itemId ?? this.itemId,
    itemCode: itemCode.present ? itemCode.value : this.itemCode,
    itemName: itemName ?? this.itemName,
    stockUom: stockUom ?? this.stockUom,
    barcode: barcode.present ? barcode.value : this.barcode,
    image: image.present ? image.value : this.image,
    currency: currency.present ? currency.value : this.currency,
    uom: uom ?? this.uom,
    conversionFactor: conversionFactor ?? this.conversionFactor,
    batchNo: batchNo.present ? batchNo.value : this.batchNo,
    serialNo: serialNo.present ? serialNo.value : this.serialNo,
    expiryDate: expiryDate.present ? expiryDate.value : this.expiryDate,
    qty: qty ?? this.qty,
    rate: rate ?? this.rate,
    amount: amount ?? this.amount,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PopCartLine copyWithCompanion(PopCartLinesCompanion data) {
    return PopCartLine(
      id: data.id.present ? data.id.value : this.id,
      cartId: data.cartId.present ? data.cartId.value : this.cartId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      itemCode: data.itemCode.present ? data.itemCode.value : this.itemCode,
      itemName: data.itemName.present ? data.itemName.value : this.itemName,
      stockUom: data.stockUom.present ? data.stockUom.value : this.stockUom,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      image: data.image.present ? data.image.value : this.image,
      currency: data.currency.present ? data.currency.value : this.currency,
      uom: data.uom.present ? data.uom.value : this.uom,
      conversionFactor: data.conversionFactor.present
          ? data.conversionFactor.value
          : this.conversionFactor,
      batchNo: data.batchNo.present ? data.batchNo.value : this.batchNo,
      serialNo: data.serialNo.present ? data.serialNo.value : this.serialNo,
      expiryDate: data.expiryDate.present
          ? data.expiryDate.value
          : this.expiryDate,
      qty: data.qty.present ? data.qty.value : this.qty,
      rate: data.rate.present ? data.rate.value : this.rate,
      amount: data.amount.present ? data.amount.value : this.amount,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PopCartLine(')
          ..write('id: $id, ')
          ..write('cartId: $cartId, ')
          ..write('itemId: $itemId, ')
          ..write('itemCode: $itemCode, ')
          ..write('itemName: $itemName, ')
          ..write('stockUom: $stockUom, ')
          ..write('barcode: $barcode, ')
          ..write('image: $image, ')
          ..write('currency: $currency, ')
          ..write('uom: $uom, ')
          ..write('conversionFactor: $conversionFactor, ')
          ..write('batchNo: $batchNo, ')
          ..write('serialNo: $serialNo, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('qty: $qty, ')
          ..write('rate: $rate, ')
          ..write('amount: $amount, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    cartId,
    itemId,
    itemCode,
    itemName,
    stockUom,
    barcode,
    image,
    currency,
    uom,
    conversionFactor,
    batchNo,
    serialNo,
    expiryDate,
    qty,
    rate,
    amount,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PopCartLine &&
          other.id == this.id &&
          other.cartId == this.cartId &&
          other.itemId == this.itemId &&
          other.itemCode == this.itemCode &&
          other.itemName == this.itemName &&
          other.stockUom == this.stockUom &&
          other.barcode == this.barcode &&
          other.image == this.image &&
          other.currency == this.currency &&
          other.uom == this.uom &&
          other.conversionFactor == this.conversionFactor &&
          other.batchNo == this.batchNo &&
          other.serialNo == this.serialNo &&
          other.expiryDate == this.expiryDate &&
          other.qty == this.qty &&
          other.rate == this.rate &&
          other.amount == this.amount &&
          other.updatedAt == this.updatedAt);
}

class PopCartLinesCompanion extends UpdateCompanion<PopCartLine> {
  final Value<String> id;
  final Value<String> cartId;
  final Value<String> itemId;
  final Value<String?> itemCode;
  final Value<String> itemName;
  final Value<String> stockUom;
  final Value<String?> barcode;
  final Value<String?> image;
  final Value<String?> currency;
  final Value<String> uom;
  final Value<double> conversionFactor;
  final Value<String?> batchNo;
  final Value<String?> serialNo;
  final Value<String?> expiryDate;
  final Value<double> qty;
  final Value<double> rate;
  final Value<double> amount;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PopCartLinesCompanion({
    this.id = const Value.absent(),
    this.cartId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.itemCode = const Value.absent(),
    this.itemName = const Value.absent(),
    this.stockUom = const Value.absent(),
    this.barcode = const Value.absent(),
    this.image = const Value.absent(),
    this.currency = const Value.absent(),
    this.uom = const Value.absent(),
    this.conversionFactor = const Value.absent(),
    this.batchNo = const Value.absent(),
    this.serialNo = const Value.absent(),
    this.expiryDate = const Value.absent(),
    this.qty = const Value.absent(),
    this.rate = const Value.absent(),
    this.amount = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PopCartLinesCompanion.insert({
    required String id,
    required String cartId,
    required String itemId,
    this.itemCode = const Value.absent(),
    required String itemName,
    required String stockUom,
    this.barcode = const Value.absent(),
    this.image = const Value.absent(),
    this.currency = const Value.absent(),
    required String uom,
    this.conversionFactor = const Value.absent(),
    this.batchNo = const Value.absent(),
    this.serialNo = const Value.absent(),
    this.expiryDate = const Value.absent(),
    required double qty,
    required double rate,
    required double amount,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       cartId = Value(cartId),
       itemId = Value(itemId),
       itemName = Value(itemName),
       stockUom = Value(stockUom),
       uom = Value(uom),
       qty = Value(qty),
       rate = Value(rate),
       amount = Value(amount);
  static Insertable<PopCartLine> custom({
    Expression<String>? id,
    Expression<String>? cartId,
    Expression<String>? itemId,
    Expression<String>? itemCode,
    Expression<String>? itemName,
    Expression<String>? stockUom,
    Expression<String>? barcode,
    Expression<String>? image,
    Expression<String>? currency,
    Expression<String>? uom,
    Expression<double>? conversionFactor,
    Expression<String>? batchNo,
    Expression<String>? serialNo,
    Expression<String>? expiryDate,
    Expression<double>? qty,
    Expression<double>? rate,
    Expression<double>? amount,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cartId != null) 'cart_id': cartId,
      if (itemId != null) 'item_id': itemId,
      if (itemCode != null) 'item_code': itemCode,
      if (itemName != null) 'item_name': itemName,
      if (stockUom != null) 'stock_uom': stockUom,
      if (barcode != null) 'barcode': barcode,
      if (image != null) 'image': image,
      if (currency != null) 'currency': currency,
      if (uom != null) 'uom': uom,
      if (conversionFactor != null) 'conversion_factor': conversionFactor,
      if (batchNo != null) 'batch_no': batchNo,
      if (serialNo != null) 'serial_no': serialNo,
      if (expiryDate != null) 'expiry_date': expiryDate,
      if (qty != null) 'qty': qty,
      if (rate != null) 'rate': rate,
      if (amount != null) 'amount': amount,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PopCartLinesCompanion copyWith({
    Value<String>? id,
    Value<String>? cartId,
    Value<String>? itemId,
    Value<String?>? itemCode,
    Value<String>? itemName,
    Value<String>? stockUom,
    Value<String?>? barcode,
    Value<String?>? image,
    Value<String?>? currency,
    Value<String>? uom,
    Value<double>? conversionFactor,
    Value<String?>? batchNo,
    Value<String?>? serialNo,
    Value<String?>? expiryDate,
    Value<double>? qty,
    Value<double>? rate,
    Value<double>? amount,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PopCartLinesCompanion(
      id: id ?? this.id,
      cartId: cartId ?? this.cartId,
      itemId: itemId ?? this.itemId,
      itemCode: itemCode ?? this.itemCode,
      itemName: itemName ?? this.itemName,
      stockUom: stockUom ?? this.stockUom,
      barcode: barcode ?? this.barcode,
      image: image ?? this.image,
      currency: currency ?? this.currency,
      uom: uom ?? this.uom,
      conversionFactor: conversionFactor ?? this.conversionFactor,
      batchNo: batchNo ?? this.batchNo,
      serialNo: serialNo ?? this.serialNo,
      expiryDate: expiryDate ?? this.expiryDate,
      qty: qty ?? this.qty,
      rate: rate ?? this.rate,
      amount: amount ?? this.amount,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (cartId.present) {
      map['cart_id'] = Variable<String>(cartId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (itemCode.present) {
      map['item_code'] = Variable<String>(itemCode.value);
    }
    if (itemName.present) {
      map['item_name'] = Variable<String>(itemName.value);
    }
    if (stockUom.present) {
      map['stock_uom'] = Variable<String>(stockUom.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (image.present) {
      map['image'] = Variable<String>(image.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (uom.present) {
      map['uom'] = Variable<String>(uom.value);
    }
    if (conversionFactor.present) {
      map['conversion_factor'] = Variable<double>(conversionFactor.value);
    }
    if (batchNo.present) {
      map['batch_no'] = Variable<String>(batchNo.value);
    }
    if (serialNo.present) {
      map['serial_no'] = Variable<String>(serialNo.value);
    }
    if (expiryDate.present) {
      map['expiry_date'] = Variable<String>(expiryDate.value);
    }
    if (qty.present) {
      map['qty'] = Variable<double>(qty.value);
    }
    if (rate.present) {
      map['rate'] = Variable<double>(rate.value);
    }
    if (amount.present) {
      map['amount'] = Variable<double>(amount.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PopCartLinesCompanion(')
          ..write('id: $id, ')
          ..write('cartId: $cartId, ')
          ..write('itemId: $itemId, ')
          ..write('itemCode: $itemCode, ')
          ..write('itemName: $itemName, ')
          ..write('stockUom: $stockUom, ')
          ..write('barcode: $barcode, ')
          ..write('image: $image, ')
          ..write('currency: $currency, ')
          ..write('uom: $uom, ')
          ..write('conversionFactor: $conversionFactor, ')
          ..write('batchNo: $batchNo, ')
          ..write('serialNo: $serialNo, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('qty: $qty, ')
          ..write('rate: $rate, ')
          ..write('amount: $amount, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PosCatalogCacheEntriesTable extends PosCatalogCacheEntries
    with TableInfo<$PosCatalogCacheEntriesTable, PosCatalogCacheEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PosCatalogCacheEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cacheKeyMeta = const VerificationMeta(
    'cacheKey',
  );
  @override
  late final GeneratedColumn<String> cacheKey = GeneratedColumn<String>(
    'cache_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemCodeMeta = const VerificationMeta(
    'itemCode',
  );
  @override
  late final GeneratedColumn<String> itemCode = GeneratedColumn<String>(
    'item_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _itemNameMeta = const VerificationMeta(
    'itemName',
  );
  @override
  late final GeneratedColumn<String> itemName = GeneratedColumn<String>(
    'item_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemGroupMeta = const VerificationMeta(
    'itemGroup',
  );
  @override
  late final GeneratedColumn<String> itemGroup = GeneratedColumn<String>(
    'item_group',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stockUomMeta = const VerificationMeta(
    'stockUom',
  );
  @override
  late final GeneratedColumn<String> stockUom = GeneratedColumn<String>(
    'stock_uom',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imageMeta = const VerificationMeta('image');
  @override
  late final GeneratedColumn<String> image = GeneratedColumn<String>(
    'image',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stockQtyMeta = const VerificationMeta(
    'stockQty',
  );
  @override
  late final GeneratedColumn<double> stockQty = GeneratedColumn<double>(
    'stock_qty',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _openingStockMeta = const VerificationMeta(
    'openingStock',
  );
  @override
  late final GeneratedColumn<double> openingStock = GeneratedColumn<double>(
    'opening_stock',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _disabledMeta = const VerificationMeta(
    'disabled',
  );
  @override
  late final GeneratedColumn<bool> disabled = GeneratedColumn<bool>(
    'disabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("disabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasVariantsMeta = const VerificationMeta(
    'hasVariants',
  );
  @override
  late final GeneratedColumn<bool> hasVariants = GeneratedColumn<bool>(
    'has_variants',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_variants" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _maintainStockMeta = const VerificationMeta(
    'maintainStock',
  );
  @override
  late final GeneratedColumn<bool> maintainStock = GeneratedColumn<bool>(
    'maintain_stock',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("maintain_stock" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasBatchNoMeta = const VerificationMeta(
    'hasBatchNo',
  );
  @override
  late final GeneratedColumn<bool> hasBatchNo = GeneratedColumn<bool>(
    'has_batch_no',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_batch_no" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createNewBatchMeta = const VerificationMeta(
    'createNewBatch',
  );
  @override
  late final GeneratedColumn<bool> createNewBatch = GeneratedColumn<bool>(
    'create_new_batch',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("create_new_batch" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasSerialNoMeta = const VerificationMeta(
    'hasSerialNo',
  );
  @override
  late final GeneratedColumn<bool> hasSerialNo = GeneratedColumn<bool>(
    'has_serial_no',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_serial_no" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasExpiryDateMeta = const VerificationMeta(
    'hasExpiryDate',
  );
  @override
  late final GeneratedColumn<bool> hasExpiryDate = GeneratedColumn<bool>(
    'has_expiry_date',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_expiry_date" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _valuationRateMeta = const VerificationMeta(
    'valuationRate',
  );
  @override
  late final GeneratedColumn<double> valuationRate = GeneratedColumn<double>(
    'valuation_rate',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _standardRateMeta = const VerificationMeta(
    'standardRate',
  );
  @override
  late final GeneratedColumn<double> standardRate = GeneratedColumn<double>(
    'standard_rate',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modifiedMeta = const VerificationMeta(
    'modified',
  );
  @override
  late final GeneratedColumn<DateTime> modified = GeneratedColumn<DateTime>(
    'modified',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cacheKey,
    sortOrder,
    itemId,
    itemCode,
    itemName,
    itemGroup,
    stockUom,
    barcode,
    image,
    description,
    stockQty,
    openingStock,
    disabled,
    hasVariants,
    maintainStock,
    hasBatchNo,
    createNewBatch,
    hasSerialNo,
    hasExpiryDate,
    valuationRate,
    standardRate,
    currency,
    modified,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pos_catalog_cache_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<PosCatalogCacheEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('cache_key')) {
      context.handle(
        _cacheKeyMeta,
        cacheKey.isAcceptableOrUnknown(data['cache_key']!, _cacheKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_cacheKeyMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('item_code')) {
      context.handle(
        _itemCodeMeta,
        itemCode.isAcceptableOrUnknown(data['item_code']!, _itemCodeMeta),
      );
    }
    if (data.containsKey('item_name')) {
      context.handle(
        _itemNameMeta,
        itemName.isAcceptableOrUnknown(data['item_name']!, _itemNameMeta),
      );
    } else if (isInserting) {
      context.missing(_itemNameMeta);
    }
    if (data.containsKey('item_group')) {
      context.handle(
        _itemGroupMeta,
        itemGroup.isAcceptableOrUnknown(data['item_group']!, _itemGroupMeta),
      );
    } else if (isInserting) {
      context.missing(_itemGroupMeta);
    }
    if (data.containsKey('stock_uom')) {
      context.handle(
        _stockUomMeta,
        stockUom.isAcceptableOrUnknown(data['stock_uom']!, _stockUomMeta),
      );
    } else if (isInserting) {
      context.missing(_stockUomMeta);
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('image')) {
      context.handle(
        _imageMeta,
        image.isAcceptableOrUnknown(data['image']!, _imageMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('stock_qty')) {
      context.handle(
        _stockQtyMeta,
        stockQty.isAcceptableOrUnknown(data['stock_qty']!, _stockQtyMeta),
      );
    }
    if (data.containsKey('opening_stock')) {
      context.handle(
        _openingStockMeta,
        openingStock.isAcceptableOrUnknown(
          data['opening_stock']!,
          _openingStockMeta,
        ),
      );
    }
    if (data.containsKey('disabled')) {
      context.handle(
        _disabledMeta,
        disabled.isAcceptableOrUnknown(data['disabled']!, _disabledMeta),
      );
    }
    if (data.containsKey('has_variants')) {
      context.handle(
        _hasVariantsMeta,
        hasVariants.isAcceptableOrUnknown(
          data['has_variants']!,
          _hasVariantsMeta,
        ),
      );
    }
    if (data.containsKey('maintain_stock')) {
      context.handle(
        _maintainStockMeta,
        maintainStock.isAcceptableOrUnknown(
          data['maintain_stock']!,
          _maintainStockMeta,
        ),
      );
    }
    if (data.containsKey('has_batch_no')) {
      context.handle(
        _hasBatchNoMeta,
        hasBatchNo.isAcceptableOrUnknown(
          data['has_batch_no']!,
          _hasBatchNoMeta,
        ),
      );
    }
    if (data.containsKey('create_new_batch')) {
      context.handle(
        _createNewBatchMeta,
        createNewBatch.isAcceptableOrUnknown(
          data['create_new_batch']!,
          _createNewBatchMeta,
        ),
      );
    }
    if (data.containsKey('has_serial_no')) {
      context.handle(
        _hasSerialNoMeta,
        hasSerialNo.isAcceptableOrUnknown(
          data['has_serial_no']!,
          _hasSerialNoMeta,
        ),
      );
    }
    if (data.containsKey('has_expiry_date')) {
      context.handle(
        _hasExpiryDateMeta,
        hasExpiryDate.isAcceptableOrUnknown(
          data['has_expiry_date']!,
          _hasExpiryDateMeta,
        ),
      );
    }
    if (data.containsKey('valuation_rate')) {
      context.handle(
        _valuationRateMeta,
        valuationRate.isAcceptableOrUnknown(
          data['valuation_rate']!,
          _valuationRateMeta,
        ),
      );
    }
    if (data.containsKey('standard_rate')) {
      context.handle(
        _standardRateMeta,
        standardRate.isAcceptableOrUnknown(
          data['standard_rate']!,
          _standardRateMeta,
        ),
      );
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('modified')) {
      context.handle(
        _modifiedMeta,
        modified.isAcceptableOrUnknown(data['modified']!, _modifiedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PosCatalogCacheEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PosCatalogCacheEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      cacheKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cache_key'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      itemCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_code'],
      ),
      itemName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_name'],
      )!,
      itemGroup: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_group'],
      )!,
      stockUom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stock_uom'],
      )!,
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      image: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      stockQty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}stock_qty'],
      ),
      openingStock: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}opening_stock'],
      ),
      disabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}disabled'],
      )!,
      hasVariants: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_variants'],
      )!,
      maintainStock: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}maintain_stock'],
      )!,
      hasBatchNo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_batch_no'],
      )!,
      createNewBatch: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}create_new_batch'],
      )!,
      hasSerialNo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_serial_no'],
      )!,
      hasExpiryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_expiry_date'],
      )!,
      valuationRate: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}valuation_rate'],
      ),
      standardRate: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}standard_rate'],
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      modified: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}modified'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PosCatalogCacheEntriesTable createAlias(String alias) {
    return $PosCatalogCacheEntriesTable(attachedDatabase, alias);
  }
}

class PosCatalogCacheEntry extends DataClass
    implements Insertable<PosCatalogCacheEntry> {
  final String id;
  final String cacheKey;
  final int sortOrder;
  final String itemId;
  final String? itemCode;
  final String itemName;
  final String itemGroup;
  final String stockUom;
  final String? barcode;
  final String? image;
  final String? description;
  final double? stockQty;
  final double? openingStock;
  final bool disabled;
  final bool hasVariants;
  final bool maintainStock;
  final bool hasBatchNo;
  final bool createNewBatch;
  final bool hasSerialNo;
  final bool hasExpiryDate;
  final double? valuationRate;
  final double? standardRate;
  final String? currency;
  final DateTime? modified;
  final DateTime updatedAt;
  const PosCatalogCacheEntry({
    required this.id,
    required this.cacheKey,
    required this.sortOrder,
    required this.itemId,
    this.itemCode,
    required this.itemName,
    required this.itemGroup,
    required this.stockUom,
    this.barcode,
    this.image,
    this.description,
    this.stockQty,
    this.openingStock,
    required this.disabled,
    required this.hasVariants,
    required this.maintainStock,
    required this.hasBatchNo,
    required this.createNewBatch,
    required this.hasSerialNo,
    required this.hasExpiryDate,
    this.valuationRate,
    this.standardRate,
    this.currency,
    this.modified,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['cache_key'] = Variable<String>(cacheKey);
    map['sort_order'] = Variable<int>(sortOrder);
    map['item_id'] = Variable<String>(itemId);
    if (!nullToAbsent || itemCode != null) {
      map['item_code'] = Variable<String>(itemCode);
    }
    map['item_name'] = Variable<String>(itemName);
    map['item_group'] = Variable<String>(itemGroup);
    map['stock_uom'] = Variable<String>(stockUom);
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    if (!nullToAbsent || image != null) {
      map['image'] = Variable<String>(image);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || stockQty != null) {
      map['stock_qty'] = Variable<double>(stockQty);
    }
    if (!nullToAbsent || openingStock != null) {
      map['opening_stock'] = Variable<double>(openingStock);
    }
    map['disabled'] = Variable<bool>(disabled);
    map['has_variants'] = Variable<bool>(hasVariants);
    map['maintain_stock'] = Variable<bool>(maintainStock);
    map['has_batch_no'] = Variable<bool>(hasBatchNo);
    map['create_new_batch'] = Variable<bool>(createNewBatch);
    map['has_serial_no'] = Variable<bool>(hasSerialNo);
    map['has_expiry_date'] = Variable<bool>(hasExpiryDate);
    if (!nullToAbsent || valuationRate != null) {
      map['valuation_rate'] = Variable<double>(valuationRate);
    }
    if (!nullToAbsent || standardRate != null) {
      map['standard_rate'] = Variable<double>(standardRate);
    }
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    if (!nullToAbsent || modified != null) {
      map['modified'] = Variable<DateTime>(modified);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PosCatalogCacheEntriesCompanion toCompanion(bool nullToAbsent) {
    return PosCatalogCacheEntriesCompanion(
      id: Value(id),
      cacheKey: Value(cacheKey),
      sortOrder: Value(sortOrder),
      itemId: Value(itemId),
      itemCode: itemCode == null && nullToAbsent
          ? const Value.absent()
          : Value(itemCode),
      itemName: Value(itemName),
      itemGroup: Value(itemGroup),
      stockUom: Value(stockUom),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      image: image == null && nullToAbsent
          ? const Value.absent()
          : Value(image),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      stockQty: stockQty == null && nullToAbsent
          ? const Value.absent()
          : Value(stockQty),
      openingStock: openingStock == null && nullToAbsent
          ? const Value.absent()
          : Value(openingStock),
      disabled: Value(disabled),
      hasVariants: Value(hasVariants),
      maintainStock: Value(maintainStock),
      hasBatchNo: Value(hasBatchNo),
      createNewBatch: Value(createNewBatch),
      hasSerialNo: Value(hasSerialNo),
      hasExpiryDate: Value(hasExpiryDate),
      valuationRate: valuationRate == null && nullToAbsent
          ? const Value.absent()
          : Value(valuationRate),
      standardRate: standardRate == null && nullToAbsent
          ? const Value.absent()
          : Value(standardRate),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      modified: modified == null && nullToAbsent
          ? const Value.absent()
          : Value(modified),
      updatedAt: Value(updatedAt),
    );
  }

  factory PosCatalogCacheEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PosCatalogCacheEntry(
      id: serializer.fromJson<String>(json['id']),
      cacheKey: serializer.fromJson<String>(json['cacheKey']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      itemId: serializer.fromJson<String>(json['itemId']),
      itemCode: serializer.fromJson<String?>(json['itemCode']),
      itemName: serializer.fromJson<String>(json['itemName']),
      itemGroup: serializer.fromJson<String>(json['itemGroup']),
      stockUom: serializer.fromJson<String>(json['stockUom']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      image: serializer.fromJson<String?>(json['image']),
      description: serializer.fromJson<String?>(json['description']),
      stockQty: serializer.fromJson<double?>(json['stockQty']),
      openingStock: serializer.fromJson<double?>(json['openingStock']),
      disabled: serializer.fromJson<bool>(json['disabled']),
      hasVariants: serializer.fromJson<bool>(json['hasVariants']),
      maintainStock: serializer.fromJson<bool>(json['maintainStock']),
      hasBatchNo: serializer.fromJson<bool>(json['hasBatchNo']),
      createNewBatch: serializer.fromJson<bool>(json['createNewBatch']),
      hasSerialNo: serializer.fromJson<bool>(json['hasSerialNo']),
      hasExpiryDate: serializer.fromJson<bool>(json['hasExpiryDate']),
      valuationRate: serializer.fromJson<double?>(json['valuationRate']),
      standardRate: serializer.fromJson<double?>(json['standardRate']),
      currency: serializer.fromJson<String?>(json['currency']),
      modified: serializer.fromJson<DateTime?>(json['modified']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'cacheKey': serializer.toJson<String>(cacheKey),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'itemId': serializer.toJson<String>(itemId),
      'itemCode': serializer.toJson<String?>(itemCode),
      'itemName': serializer.toJson<String>(itemName),
      'itemGroup': serializer.toJson<String>(itemGroup),
      'stockUom': serializer.toJson<String>(stockUom),
      'barcode': serializer.toJson<String?>(barcode),
      'image': serializer.toJson<String?>(image),
      'description': serializer.toJson<String?>(description),
      'stockQty': serializer.toJson<double?>(stockQty),
      'openingStock': serializer.toJson<double?>(openingStock),
      'disabled': serializer.toJson<bool>(disabled),
      'hasVariants': serializer.toJson<bool>(hasVariants),
      'maintainStock': serializer.toJson<bool>(maintainStock),
      'hasBatchNo': serializer.toJson<bool>(hasBatchNo),
      'createNewBatch': serializer.toJson<bool>(createNewBatch),
      'hasSerialNo': serializer.toJson<bool>(hasSerialNo),
      'hasExpiryDate': serializer.toJson<bool>(hasExpiryDate),
      'valuationRate': serializer.toJson<double?>(valuationRate),
      'standardRate': serializer.toJson<double?>(standardRate),
      'currency': serializer.toJson<String?>(currency),
      'modified': serializer.toJson<DateTime?>(modified),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PosCatalogCacheEntry copyWith({
    String? id,
    String? cacheKey,
    int? sortOrder,
    String? itemId,
    Value<String?> itemCode = const Value.absent(),
    String? itemName,
    String? itemGroup,
    String? stockUom,
    Value<String?> barcode = const Value.absent(),
    Value<String?> image = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<double?> stockQty = const Value.absent(),
    Value<double?> openingStock = const Value.absent(),
    bool? disabled,
    bool? hasVariants,
    bool? maintainStock,
    bool? hasBatchNo,
    bool? createNewBatch,
    bool? hasSerialNo,
    bool? hasExpiryDate,
    Value<double?> valuationRate = const Value.absent(),
    Value<double?> standardRate = const Value.absent(),
    Value<String?> currency = const Value.absent(),
    Value<DateTime?> modified = const Value.absent(),
    DateTime? updatedAt,
  }) => PosCatalogCacheEntry(
    id: id ?? this.id,
    cacheKey: cacheKey ?? this.cacheKey,
    sortOrder: sortOrder ?? this.sortOrder,
    itemId: itemId ?? this.itemId,
    itemCode: itemCode.present ? itemCode.value : this.itemCode,
    itemName: itemName ?? this.itemName,
    itemGroup: itemGroup ?? this.itemGroup,
    stockUom: stockUom ?? this.stockUom,
    barcode: barcode.present ? barcode.value : this.barcode,
    image: image.present ? image.value : this.image,
    description: description.present ? description.value : this.description,
    stockQty: stockQty.present ? stockQty.value : this.stockQty,
    openingStock: openingStock.present ? openingStock.value : this.openingStock,
    disabled: disabled ?? this.disabled,
    hasVariants: hasVariants ?? this.hasVariants,
    maintainStock: maintainStock ?? this.maintainStock,
    hasBatchNo: hasBatchNo ?? this.hasBatchNo,
    createNewBatch: createNewBatch ?? this.createNewBatch,
    hasSerialNo: hasSerialNo ?? this.hasSerialNo,
    hasExpiryDate: hasExpiryDate ?? this.hasExpiryDate,
    valuationRate: valuationRate.present
        ? valuationRate.value
        : this.valuationRate,
    standardRate: standardRate.present ? standardRate.value : this.standardRate,
    currency: currency.present ? currency.value : this.currency,
    modified: modified.present ? modified.value : this.modified,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PosCatalogCacheEntry copyWithCompanion(PosCatalogCacheEntriesCompanion data) {
    return PosCatalogCacheEntry(
      id: data.id.present ? data.id.value : this.id,
      cacheKey: data.cacheKey.present ? data.cacheKey.value : this.cacheKey,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      itemCode: data.itemCode.present ? data.itemCode.value : this.itemCode,
      itemName: data.itemName.present ? data.itemName.value : this.itemName,
      itemGroup: data.itemGroup.present ? data.itemGroup.value : this.itemGroup,
      stockUom: data.stockUom.present ? data.stockUom.value : this.stockUom,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      image: data.image.present ? data.image.value : this.image,
      description: data.description.present
          ? data.description.value
          : this.description,
      stockQty: data.stockQty.present ? data.stockQty.value : this.stockQty,
      openingStock: data.openingStock.present
          ? data.openingStock.value
          : this.openingStock,
      disabled: data.disabled.present ? data.disabled.value : this.disabled,
      hasVariants: data.hasVariants.present
          ? data.hasVariants.value
          : this.hasVariants,
      maintainStock: data.maintainStock.present
          ? data.maintainStock.value
          : this.maintainStock,
      hasBatchNo: data.hasBatchNo.present
          ? data.hasBatchNo.value
          : this.hasBatchNo,
      createNewBatch: data.createNewBatch.present
          ? data.createNewBatch.value
          : this.createNewBatch,
      hasSerialNo: data.hasSerialNo.present
          ? data.hasSerialNo.value
          : this.hasSerialNo,
      hasExpiryDate: data.hasExpiryDate.present
          ? data.hasExpiryDate.value
          : this.hasExpiryDate,
      valuationRate: data.valuationRate.present
          ? data.valuationRate.value
          : this.valuationRate,
      standardRate: data.standardRate.present
          ? data.standardRate.value
          : this.standardRate,
      currency: data.currency.present ? data.currency.value : this.currency,
      modified: data.modified.present ? data.modified.value : this.modified,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PosCatalogCacheEntry(')
          ..write('id: $id, ')
          ..write('cacheKey: $cacheKey, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('itemId: $itemId, ')
          ..write('itemCode: $itemCode, ')
          ..write('itemName: $itemName, ')
          ..write('itemGroup: $itemGroup, ')
          ..write('stockUom: $stockUom, ')
          ..write('barcode: $barcode, ')
          ..write('image: $image, ')
          ..write('description: $description, ')
          ..write('stockQty: $stockQty, ')
          ..write('openingStock: $openingStock, ')
          ..write('disabled: $disabled, ')
          ..write('hasVariants: $hasVariants, ')
          ..write('maintainStock: $maintainStock, ')
          ..write('hasBatchNo: $hasBatchNo, ')
          ..write('createNewBatch: $createNewBatch, ')
          ..write('hasSerialNo: $hasSerialNo, ')
          ..write('hasExpiryDate: $hasExpiryDate, ')
          ..write('valuationRate: $valuationRate, ')
          ..write('standardRate: $standardRate, ')
          ..write('currency: $currency, ')
          ..write('modified: $modified, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    cacheKey,
    sortOrder,
    itemId,
    itemCode,
    itemName,
    itemGroup,
    stockUom,
    barcode,
    image,
    description,
    stockQty,
    openingStock,
    disabled,
    hasVariants,
    maintainStock,
    hasBatchNo,
    createNewBatch,
    hasSerialNo,
    hasExpiryDate,
    valuationRate,
    standardRate,
    currency,
    modified,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PosCatalogCacheEntry &&
          other.id == this.id &&
          other.cacheKey == this.cacheKey &&
          other.sortOrder == this.sortOrder &&
          other.itemId == this.itemId &&
          other.itemCode == this.itemCode &&
          other.itemName == this.itemName &&
          other.itemGroup == this.itemGroup &&
          other.stockUom == this.stockUom &&
          other.barcode == this.barcode &&
          other.image == this.image &&
          other.description == this.description &&
          other.stockQty == this.stockQty &&
          other.openingStock == this.openingStock &&
          other.disabled == this.disabled &&
          other.hasVariants == this.hasVariants &&
          other.maintainStock == this.maintainStock &&
          other.hasBatchNo == this.hasBatchNo &&
          other.createNewBatch == this.createNewBatch &&
          other.hasSerialNo == this.hasSerialNo &&
          other.hasExpiryDate == this.hasExpiryDate &&
          other.valuationRate == this.valuationRate &&
          other.standardRate == this.standardRate &&
          other.currency == this.currency &&
          other.modified == this.modified &&
          other.updatedAt == this.updatedAt);
}

class PosCatalogCacheEntriesCompanion
    extends UpdateCompanion<PosCatalogCacheEntry> {
  final Value<String> id;
  final Value<String> cacheKey;
  final Value<int> sortOrder;
  final Value<String> itemId;
  final Value<String?> itemCode;
  final Value<String> itemName;
  final Value<String> itemGroup;
  final Value<String> stockUom;
  final Value<String?> barcode;
  final Value<String?> image;
  final Value<String?> description;
  final Value<double?> stockQty;
  final Value<double?> openingStock;
  final Value<bool> disabled;
  final Value<bool> hasVariants;
  final Value<bool> maintainStock;
  final Value<bool> hasBatchNo;
  final Value<bool> createNewBatch;
  final Value<bool> hasSerialNo;
  final Value<bool> hasExpiryDate;
  final Value<double?> valuationRate;
  final Value<double?> standardRate;
  final Value<String?> currency;
  final Value<DateTime?> modified;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PosCatalogCacheEntriesCompanion({
    this.id = const Value.absent(),
    this.cacheKey = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.itemId = const Value.absent(),
    this.itemCode = const Value.absent(),
    this.itemName = const Value.absent(),
    this.itemGroup = const Value.absent(),
    this.stockUom = const Value.absent(),
    this.barcode = const Value.absent(),
    this.image = const Value.absent(),
    this.description = const Value.absent(),
    this.stockQty = const Value.absent(),
    this.openingStock = const Value.absent(),
    this.disabled = const Value.absent(),
    this.hasVariants = const Value.absent(),
    this.maintainStock = const Value.absent(),
    this.hasBatchNo = const Value.absent(),
    this.createNewBatch = const Value.absent(),
    this.hasSerialNo = const Value.absent(),
    this.hasExpiryDate = const Value.absent(),
    this.valuationRate = const Value.absent(),
    this.standardRate = const Value.absent(),
    this.currency = const Value.absent(),
    this.modified = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PosCatalogCacheEntriesCompanion.insert({
    required String id,
    required String cacheKey,
    required int sortOrder,
    required String itemId,
    this.itemCode = const Value.absent(),
    required String itemName,
    required String itemGroup,
    required String stockUom,
    this.barcode = const Value.absent(),
    this.image = const Value.absent(),
    this.description = const Value.absent(),
    this.stockQty = const Value.absent(),
    this.openingStock = const Value.absent(),
    this.disabled = const Value.absent(),
    this.hasVariants = const Value.absent(),
    this.maintainStock = const Value.absent(),
    this.hasBatchNo = const Value.absent(),
    this.createNewBatch = const Value.absent(),
    this.hasSerialNo = const Value.absent(),
    this.hasExpiryDate = const Value.absent(),
    this.valuationRate = const Value.absent(),
    this.standardRate = const Value.absent(),
    this.currency = const Value.absent(),
    this.modified = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       cacheKey = Value(cacheKey),
       sortOrder = Value(sortOrder),
       itemId = Value(itemId),
       itemName = Value(itemName),
       itemGroup = Value(itemGroup),
       stockUom = Value(stockUom);
  static Insertable<PosCatalogCacheEntry> custom({
    Expression<String>? id,
    Expression<String>? cacheKey,
    Expression<int>? sortOrder,
    Expression<String>? itemId,
    Expression<String>? itemCode,
    Expression<String>? itemName,
    Expression<String>? itemGroup,
    Expression<String>? stockUom,
    Expression<String>? barcode,
    Expression<String>? image,
    Expression<String>? description,
    Expression<double>? stockQty,
    Expression<double>? openingStock,
    Expression<bool>? disabled,
    Expression<bool>? hasVariants,
    Expression<bool>? maintainStock,
    Expression<bool>? hasBatchNo,
    Expression<bool>? createNewBatch,
    Expression<bool>? hasSerialNo,
    Expression<bool>? hasExpiryDate,
    Expression<double>? valuationRate,
    Expression<double>? standardRate,
    Expression<String>? currency,
    Expression<DateTime>? modified,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cacheKey != null) 'cache_key': cacheKey,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (itemId != null) 'item_id': itemId,
      if (itemCode != null) 'item_code': itemCode,
      if (itemName != null) 'item_name': itemName,
      if (itemGroup != null) 'item_group': itemGroup,
      if (stockUom != null) 'stock_uom': stockUom,
      if (barcode != null) 'barcode': barcode,
      if (image != null) 'image': image,
      if (description != null) 'description': description,
      if (stockQty != null) 'stock_qty': stockQty,
      if (openingStock != null) 'opening_stock': openingStock,
      if (disabled != null) 'disabled': disabled,
      if (hasVariants != null) 'has_variants': hasVariants,
      if (maintainStock != null) 'maintain_stock': maintainStock,
      if (hasBatchNo != null) 'has_batch_no': hasBatchNo,
      if (createNewBatch != null) 'create_new_batch': createNewBatch,
      if (hasSerialNo != null) 'has_serial_no': hasSerialNo,
      if (hasExpiryDate != null) 'has_expiry_date': hasExpiryDate,
      if (valuationRate != null) 'valuation_rate': valuationRate,
      if (standardRate != null) 'standard_rate': standardRate,
      if (currency != null) 'currency': currency,
      if (modified != null) 'modified': modified,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PosCatalogCacheEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? cacheKey,
    Value<int>? sortOrder,
    Value<String>? itemId,
    Value<String?>? itemCode,
    Value<String>? itemName,
    Value<String>? itemGroup,
    Value<String>? stockUom,
    Value<String?>? barcode,
    Value<String?>? image,
    Value<String?>? description,
    Value<double?>? stockQty,
    Value<double?>? openingStock,
    Value<bool>? disabled,
    Value<bool>? hasVariants,
    Value<bool>? maintainStock,
    Value<bool>? hasBatchNo,
    Value<bool>? createNewBatch,
    Value<bool>? hasSerialNo,
    Value<bool>? hasExpiryDate,
    Value<double?>? valuationRate,
    Value<double?>? standardRate,
    Value<String?>? currency,
    Value<DateTime?>? modified,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PosCatalogCacheEntriesCompanion(
      id: id ?? this.id,
      cacheKey: cacheKey ?? this.cacheKey,
      sortOrder: sortOrder ?? this.sortOrder,
      itemId: itemId ?? this.itemId,
      itemCode: itemCode ?? this.itemCode,
      itemName: itemName ?? this.itemName,
      itemGroup: itemGroup ?? this.itemGroup,
      stockUom: stockUom ?? this.stockUom,
      barcode: barcode ?? this.barcode,
      image: image ?? this.image,
      description: description ?? this.description,
      stockQty: stockQty ?? this.stockQty,
      openingStock: openingStock ?? this.openingStock,
      disabled: disabled ?? this.disabled,
      hasVariants: hasVariants ?? this.hasVariants,
      maintainStock: maintainStock ?? this.maintainStock,
      hasBatchNo: hasBatchNo ?? this.hasBatchNo,
      createNewBatch: createNewBatch ?? this.createNewBatch,
      hasSerialNo: hasSerialNo ?? this.hasSerialNo,
      hasExpiryDate: hasExpiryDate ?? this.hasExpiryDate,
      valuationRate: valuationRate ?? this.valuationRate,
      standardRate: standardRate ?? this.standardRate,
      currency: currency ?? this.currency,
      modified: modified ?? this.modified,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (cacheKey.present) {
      map['cache_key'] = Variable<String>(cacheKey.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (itemCode.present) {
      map['item_code'] = Variable<String>(itemCode.value);
    }
    if (itemName.present) {
      map['item_name'] = Variable<String>(itemName.value);
    }
    if (itemGroup.present) {
      map['item_group'] = Variable<String>(itemGroup.value);
    }
    if (stockUom.present) {
      map['stock_uom'] = Variable<String>(stockUom.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (image.present) {
      map['image'] = Variable<String>(image.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (stockQty.present) {
      map['stock_qty'] = Variable<double>(stockQty.value);
    }
    if (openingStock.present) {
      map['opening_stock'] = Variable<double>(openingStock.value);
    }
    if (disabled.present) {
      map['disabled'] = Variable<bool>(disabled.value);
    }
    if (hasVariants.present) {
      map['has_variants'] = Variable<bool>(hasVariants.value);
    }
    if (maintainStock.present) {
      map['maintain_stock'] = Variable<bool>(maintainStock.value);
    }
    if (hasBatchNo.present) {
      map['has_batch_no'] = Variable<bool>(hasBatchNo.value);
    }
    if (createNewBatch.present) {
      map['create_new_batch'] = Variable<bool>(createNewBatch.value);
    }
    if (hasSerialNo.present) {
      map['has_serial_no'] = Variable<bool>(hasSerialNo.value);
    }
    if (hasExpiryDate.present) {
      map['has_expiry_date'] = Variable<bool>(hasExpiryDate.value);
    }
    if (valuationRate.present) {
      map['valuation_rate'] = Variable<double>(valuationRate.value);
    }
    if (standardRate.present) {
      map['standard_rate'] = Variable<double>(standardRate.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (modified.present) {
      map['modified'] = Variable<DateTime>(modified.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PosCatalogCacheEntriesCompanion(')
          ..write('id: $id, ')
          ..write('cacheKey: $cacheKey, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('itemId: $itemId, ')
          ..write('itemCode: $itemCode, ')
          ..write('itemName: $itemName, ')
          ..write('itemGroup: $itemGroup, ')
          ..write('stockUom: $stockUom, ')
          ..write('barcode: $barcode, ')
          ..write('image: $image, ')
          ..write('description: $description, ')
          ..write('stockQty: $stockQty, ')
          ..write('openingStock: $openingStock, ')
          ..write('disabled: $disabled, ')
          ..write('hasVariants: $hasVariants, ')
          ..write('maintainStock: $maintainStock, ')
          ..write('hasBatchNo: $hasBatchNo, ')
          ..write('createNewBatch: $createNewBatch, ')
          ..write('hasSerialNo: $hasSerialNo, ')
          ..write('hasExpiryDate: $hasExpiryDate, ')
          ..write('valuationRate: $valuationRate, ')
          ..write('standardRate: $standardRate, ')
          ..write('currency: $currency, ')
          ..write('modified: $modified, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalDatabase extends GeneratedDatabase {
  _$LocalDatabase(QueryExecutor e) : super(e);
  $LocalDatabaseManager get managers => $LocalDatabaseManager(this);
  late final $CachedItemsTable cachedItems = $CachedItemsTable(this);
  late final $PosCartsTable posCarts = $PosCartsTable(this);
  late final $PosCartLinesTable posCartLines = $PosCartLinesTable(this);
  late final $PopCartsTable popCarts = $PopCartsTable(this);
  late final $PopCartLinesTable popCartLines = $PopCartLinesTable(this);
  late final $PosCatalogCacheEntriesTable posCatalogCacheEntries =
      $PosCatalogCacheEntriesTable(this);
  late final Index idxCachedItemsCode = Index(
    'idx_cached_items_code',
    'CREATE INDEX idx_cached_items_code ON cached_items (item_code)',
  );
  late final Index idxCachedItemsGroup = Index(
    'idx_cached_items_group',
    'CREATE INDEX idx_cached_items_group ON cached_items (item_group)',
  );
  late final Index idxCachedItemsDisabled = Index(
    'idx_cached_items_disabled',
    'CREATE INDEX idx_cached_items_disabled ON cached_items (disabled)',
  );
  late final Index idxPosCartsUser = Index(
    'idx_pos_carts_user',
    'CREATE INDEX idx_pos_carts_user ON pos_carts (user_id)',
  );
  late final Index idxCatalogCacheKey = Index(
    'idx_catalog_cache_key',
    'CREATE INDEX idx_catalog_cache_key ON pos_catalog_cache_entries (cache_key)',
  );
  late final Index idxCatalogCacheKeySort = Index(
    'idx_catalog_cache_key_sort',
    'CREATE INDEX idx_catalog_cache_key_sort ON pos_catalog_cache_entries (cache_key, sort_order)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedItems,
    posCarts,
    posCartLines,
    popCarts,
    popCartLines,
    posCatalogCacheEntries,
    idxCachedItemsCode,
    idxCachedItemsGroup,
    idxCachedItemsDisabled,
    idxPosCartsUser,
    idxCatalogCacheKey,
    idxCatalogCacheKeySort,
  ];
}

typedef $$CachedItemsTableCreateCompanionBuilder =
    CachedItemsCompanion Function({
      required String id,
      Value<String?> itemCode,
      required String itemName,
      required String itemGroup,
      required String stockUom,
      Value<String?> description,
      Value<bool> disabled,
      Value<bool> hasVariants,
      Value<double?> valuationRate,
      Value<DateTime?> modified,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$CachedItemsTableUpdateCompanionBuilder =
    CachedItemsCompanion Function({
      Value<String> id,
      Value<String?> itemCode,
      Value<String> itemName,
      Value<String> itemGroup,
      Value<String> stockUom,
      Value<String?> description,
      Value<bool> disabled,
      Value<bool> hasVariants,
      Value<double?> valuationRate,
      Value<DateTime?> modified,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CachedItemsTableFilterComposer
    extends Composer<_$LocalDatabase, $CachedItemsTable> {
  $$CachedItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemGroup => $composableBuilder(
    column: $table.itemGroup,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stockUom => $composableBuilder(
    column: $table.stockUom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get disabled => $composableBuilder(
    column: $table.disabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasVariants => $composableBuilder(
    column: $table.hasVariants,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get valuationRate => $composableBuilder(
    column: $table.valuationRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get modified => $composableBuilder(
    column: $table.modified,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedItemsTableOrderingComposer
    extends Composer<_$LocalDatabase, $CachedItemsTable> {
  $$CachedItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemGroup => $composableBuilder(
    column: $table.itemGroup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stockUom => $composableBuilder(
    column: $table.stockUom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get disabled => $composableBuilder(
    column: $table.disabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasVariants => $composableBuilder(
    column: $table.hasVariants,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get valuationRate => $composableBuilder(
    column: $table.valuationRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get modified => $composableBuilder(
    column: $table.modified,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedItemsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $CachedItemsTable> {
  $$CachedItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get itemCode =>
      $composableBuilder(column: $table.itemCode, builder: (column) => column);

  GeneratedColumn<String> get itemName =>
      $composableBuilder(column: $table.itemName, builder: (column) => column);

  GeneratedColumn<String> get itemGroup =>
      $composableBuilder(column: $table.itemGroup, builder: (column) => column);

  GeneratedColumn<String> get stockUom =>
      $composableBuilder(column: $table.stockUom, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get disabled =>
      $composableBuilder(column: $table.disabled, builder: (column) => column);

  GeneratedColumn<bool> get hasVariants => $composableBuilder(
    column: $table.hasVariants,
    builder: (column) => column,
  );

  GeneratedColumn<double> get valuationRate => $composableBuilder(
    column: $table.valuationRate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get modified =>
      $composableBuilder(column: $table.modified, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CachedItemsTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $CachedItemsTable,
          CachedItem,
          $$CachedItemsTableFilterComposer,
          $$CachedItemsTableOrderingComposer,
          $$CachedItemsTableAnnotationComposer,
          $$CachedItemsTableCreateCompanionBuilder,
          $$CachedItemsTableUpdateCompanionBuilder,
          (
            CachedItem,
            BaseReferences<_$LocalDatabase, $CachedItemsTable, CachedItem>,
          ),
          CachedItem,
          PrefetchHooks Function()
        > {
  $$CachedItemsTableTableManager(_$LocalDatabase db, $CachedItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> itemCode = const Value.absent(),
                Value<String> itemName = const Value.absent(),
                Value<String> itemGroup = const Value.absent(),
                Value<String> stockUom = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<bool> disabled = const Value.absent(),
                Value<bool> hasVariants = const Value.absent(),
                Value<double?> valuationRate = const Value.absent(),
                Value<DateTime?> modified = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedItemsCompanion(
                id: id,
                itemCode: itemCode,
                itemName: itemName,
                itemGroup: itemGroup,
                stockUom: stockUom,
                description: description,
                disabled: disabled,
                hasVariants: hasVariants,
                valuationRate: valuationRate,
                modified: modified,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> itemCode = const Value.absent(),
                required String itemName,
                required String itemGroup,
                required String stockUom,
                Value<String?> description = const Value.absent(),
                Value<bool> disabled = const Value.absent(),
                Value<bool> hasVariants = const Value.absent(),
                Value<double?> valuationRate = const Value.absent(),
                Value<DateTime?> modified = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedItemsCompanion.insert(
                id: id,
                itemCode: itemCode,
                itemName: itemName,
                itemGroup: itemGroup,
                stockUom: stockUom,
                description: description,
                disabled: disabled,
                hasVariants: hasVariants,
                valuationRate: valuationRate,
                modified: modified,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $CachedItemsTable,
      CachedItem,
      $$CachedItemsTableFilterComposer,
      $$CachedItemsTableOrderingComposer,
      $$CachedItemsTableAnnotationComposer,
      $$CachedItemsTableCreateCompanionBuilder,
      $$CachedItemsTableUpdateCompanionBuilder,
      (
        CachedItem,
        BaseReferences<_$LocalDatabase, $CachedItemsTable, CachedItem>,
      ),
      CachedItem,
      PrefetchHooks Function()
    >;
typedef $$PosCartsTableCreateCompanionBuilder =
    PosCartsCompanion Function({
      required String id,
      required String userId,
      Value<String?> company,
      Value<String?> customer,
      Value<String?> warehouse,
      Value<String?> postingDate,
      Value<String?> currency,
      Value<String?> priceList,
      Value<String?> campaign,
      Value<String?> email,
      Value<String?> phoneNumber,
      Value<String?> paymentMode,
      Value<double?> taxAmount,
      Value<String> status,
      Value<String?> serverInvoiceId,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$PosCartsTableUpdateCompanionBuilder =
    PosCartsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String?> company,
      Value<String?> customer,
      Value<String?> warehouse,
      Value<String?> postingDate,
      Value<String?> currency,
      Value<String?> priceList,
      Value<String?> campaign,
      Value<String?> email,
      Value<String?> phoneNumber,
      Value<String?> paymentMode,
      Value<double?> taxAmount,
      Value<String> status,
      Value<String?> serverInvoiceId,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$PosCartsTableFilterComposer
    extends Composer<_$LocalDatabase, $PosCartsTable> {
  $$PosCartsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get company => $composableBuilder(
    column: $table.company,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customer => $composableBuilder(
    column: $table.customer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get warehouse => $composableBuilder(
    column: $table.warehouse,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get postingDate => $composableBuilder(
    column: $table.postingDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priceList => $composableBuilder(
    column: $table.priceList,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get campaign => $composableBuilder(
    column: $table.campaign,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phoneNumber => $composableBuilder(
    column: $table.phoneNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentMode => $composableBuilder(
    column: $table.paymentMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get taxAmount => $composableBuilder(
    column: $table.taxAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverInvoiceId => $composableBuilder(
    column: $table.serverInvoiceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PosCartsTableOrderingComposer
    extends Composer<_$LocalDatabase, $PosCartsTable> {
  $$PosCartsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get company => $composableBuilder(
    column: $table.company,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customer => $composableBuilder(
    column: $table.customer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get warehouse => $composableBuilder(
    column: $table.warehouse,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get postingDate => $composableBuilder(
    column: $table.postingDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priceList => $composableBuilder(
    column: $table.priceList,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get campaign => $composableBuilder(
    column: $table.campaign,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phoneNumber => $composableBuilder(
    column: $table.phoneNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentMode => $composableBuilder(
    column: $table.paymentMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get taxAmount => $composableBuilder(
    column: $table.taxAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverInvoiceId => $composableBuilder(
    column: $table.serverInvoiceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PosCartsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $PosCartsTable> {
  $$PosCartsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get company =>
      $composableBuilder(column: $table.company, builder: (column) => column);

  GeneratedColumn<String> get customer =>
      $composableBuilder(column: $table.customer, builder: (column) => column);

  GeneratedColumn<String> get warehouse =>
      $composableBuilder(column: $table.warehouse, builder: (column) => column);

  GeneratedColumn<String> get postingDate => $composableBuilder(
    column: $table.postingDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get priceList =>
      $composableBuilder(column: $table.priceList, builder: (column) => column);

  GeneratedColumn<String> get campaign =>
      $composableBuilder(column: $table.campaign, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get phoneNumber => $composableBuilder(
    column: $table.phoneNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paymentMode => $composableBuilder(
    column: $table.paymentMode,
    builder: (column) => column,
  );

  GeneratedColumn<double> get taxAmount =>
      $composableBuilder(column: $table.taxAmount, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get serverInvoiceId => $composableBuilder(
    column: $table.serverInvoiceId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PosCartsTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $PosCartsTable,
          PosCart,
          $$PosCartsTableFilterComposer,
          $$PosCartsTableOrderingComposer,
          $$PosCartsTableAnnotationComposer,
          $$PosCartsTableCreateCompanionBuilder,
          $$PosCartsTableUpdateCompanionBuilder,
          (PosCart, BaseReferences<_$LocalDatabase, $PosCartsTable, PosCart>),
          PosCart,
          PrefetchHooks Function()
        > {
  $$PosCartsTableTableManager(_$LocalDatabase db, $PosCartsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PosCartsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PosCartsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PosCartsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String?> company = const Value.absent(),
                Value<String?> customer = const Value.absent(),
                Value<String?> warehouse = const Value.absent(),
                Value<String?> postingDate = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<String?> priceList = const Value.absent(),
                Value<String?> campaign = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> phoneNumber = const Value.absent(),
                Value<String?> paymentMode = const Value.absent(),
                Value<double?> taxAmount = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> serverInvoiceId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PosCartsCompanion(
                id: id,
                userId: userId,
                company: company,
                customer: customer,
                warehouse: warehouse,
                postingDate: postingDate,
                currency: currency,
                priceList: priceList,
                campaign: campaign,
                email: email,
                phoneNumber: phoneNumber,
                paymentMode: paymentMode,
                taxAmount: taxAmount,
                status: status,
                serverInvoiceId: serverInvoiceId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String userId,
                Value<String?> company = const Value.absent(),
                Value<String?> customer = const Value.absent(),
                Value<String?> warehouse = const Value.absent(),
                Value<String?> postingDate = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<String?> priceList = const Value.absent(),
                Value<String?> campaign = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> phoneNumber = const Value.absent(),
                Value<String?> paymentMode = const Value.absent(),
                Value<double?> taxAmount = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> serverInvoiceId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PosCartsCompanion.insert(
                id: id,
                userId: userId,
                company: company,
                customer: customer,
                warehouse: warehouse,
                postingDate: postingDate,
                currency: currency,
                priceList: priceList,
                campaign: campaign,
                email: email,
                phoneNumber: phoneNumber,
                paymentMode: paymentMode,
                taxAmount: taxAmount,
                status: status,
                serverInvoiceId: serverInvoiceId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PosCartsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $PosCartsTable,
      PosCart,
      $$PosCartsTableFilterComposer,
      $$PosCartsTableOrderingComposer,
      $$PosCartsTableAnnotationComposer,
      $$PosCartsTableCreateCompanionBuilder,
      $$PosCartsTableUpdateCompanionBuilder,
      (PosCart, BaseReferences<_$LocalDatabase, $PosCartsTable, PosCart>),
      PosCart,
      PrefetchHooks Function()
    >;
typedef $$PosCartLinesTableCreateCompanionBuilder =
    PosCartLinesCompanion Function({
      required String id,
      required String cartId,
      required String itemId,
      Value<String?> itemCode,
      required String itemName,
      required String itemGroup,
      required String stockUom,
      Value<String?> image,
      Value<String?> currency,
      Value<bool> hasBatchNo,
      Value<bool> hasSerialNo,
      Value<double?> standardRate,
      required String uom,
      Value<double> conversionFactor,
      Value<String?> batchNo,
      Value<String?> serialNo,
      Value<String?> expiryDate,
      required double qty,
      required double rate,
      required double amount,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$PosCartLinesTableUpdateCompanionBuilder =
    PosCartLinesCompanion Function({
      Value<String> id,
      Value<String> cartId,
      Value<String> itemId,
      Value<String?> itemCode,
      Value<String> itemName,
      Value<String> itemGroup,
      Value<String> stockUom,
      Value<String?> image,
      Value<String?> currency,
      Value<bool> hasBatchNo,
      Value<bool> hasSerialNo,
      Value<double?> standardRate,
      Value<String> uom,
      Value<double> conversionFactor,
      Value<String?> batchNo,
      Value<String?> serialNo,
      Value<String?> expiryDate,
      Value<double> qty,
      Value<double> rate,
      Value<double> amount,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$PosCartLinesTableFilterComposer
    extends Composer<_$LocalDatabase, $PosCartLinesTable> {
  $$PosCartLinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cartId => $composableBuilder(
    column: $table.cartId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemGroup => $composableBuilder(
    column: $table.itemGroup,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stockUom => $composableBuilder(
    column: $table.stockUom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasBatchNo => $composableBuilder(
    column: $table.hasBatchNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasSerialNo => $composableBuilder(
    column: $table.hasSerialNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get standardRate => $composableBuilder(
    column: $table.standardRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uom => $composableBuilder(
    column: $table.uom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get conversionFactor => $composableBuilder(
    column: $table.conversionFactor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get batchNo => $composableBuilder(
    column: $table.batchNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serialNo => $composableBuilder(
    column: $table.serialNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get qty => $composableBuilder(
    column: $table.qty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rate => $composableBuilder(
    column: $table.rate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PosCartLinesTableOrderingComposer
    extends Composer<_$LocalDatabase, $PosCartLinesTable> {
  $$PosCartLinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cartId => $composableBuilder(
    column: $table.cartId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemGroup => $composableBuilder(
    column: $table.itemGroup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stockUom => $composableBuilder(
    column: $table.stockUom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasBatchNo => $composableBuilder(
    column: $table.hasBatchNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasSerialNo => $composableBuilder(
    column: $table.hasSerialNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get standardRate => $composableBuilder(
    column: $table.standardRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uom => $composableBuilder(
    column: $table.uom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get conversionFactor => $composableBuilder(
    column: $table.conversionFactor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get batchNo => $composableBuilder(
    column: $table.batchNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serialNo => $composableBuilder(
    column: $table.serialNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get qty => $composableBuilder(
    column: $table.qty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rate => $composableBuilder(
    column: $table.rate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PosCartLinesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $PosCartLinesTable> {
  $$PosCartLinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get cartId =>
      $composableBuilder(column: $table.cartId, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get itemCode =>
      $composableBuilder(column: $table.itemCode, builder: (column) => column);

  GeneratedColumn<String> get itemName =>
      $composableBuilder(column: $table.itemName, builder: (column) => column);

  GeneratedColumn<String> get itemGroup =>
      $composableBuilder(column: $table.itemGroup, builder: (column) => column);

  GeneratedColumn<String> get stockUom =>
      $composableBuilder(column: $table.stockUom, builder: (column) => column);

  GeneratedColumn<String> get image =>
      $composableBuilder(column: $table.image, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<bool> get hasBatchNo => $composableBuilder(
    column: $table.hasBatchNo,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasSerialNo => $composableBuilder(
    column: $table.hasSerialNo,
    builder: (column) => column,
  );

  GeneratedColumn<double> get standardRate => $composableBuilder(
    column: $table.standardRate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get uom =>
      $composableBuilder(column: $table.uom, builder: (column) => column);

  GeneratedColumn<double> get conversionFactor => $composableBuilder(
    column: $table.conversionFactor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get batchNo =>
      $composableBuilder(column: $table.batchNo, builder: (column) => column);

  GeneratedColumn<String> get serialNo =>
      $composableBuilder(column: $table.serialNo, builder: (column) => column);

  GeneratedColumn<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => column,
  );

  GeneratedColumn<double> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);

  GeneratedColumn<double> get rate =>
      $composableBuilder(column: $table.rate, builder: (column) => column);

  GeneratedColumn<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PosCartLinesTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $PosCartLinesTable,
          PosCartLine,
          $$PosCartLinesTableFilterComposer,
          $$PosCartLinesTableOrderingComposer,
          $$PosCartLinesTableAnnotationComposer,
          $$PosCartLinesTableCreateCompanionBuilder,
          $$PosCartLinesTableUpdateCompanionBuilder,
          (
            PosCartLine,
            BaseReferences<_$LocalDatabase, $PosCartLinesTable, PosCartLine>,
          ),
          PosCartLine,
          PrefetchHooks Function()
        > {
  $$PosCartLinesTableTableManager(_$LocalDatabase db, $PosCartLinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PosCartLinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PosCartLinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PosCartLinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> cartId = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String?> itemCode = const Value.absent(),
                Value<String> itemName = const Value.absent(),
                Value<String> itemGroup = const Value.absent(),
                Value<String> stockUom = const Value.absent(),
                Value<String?> image = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<bool> hasBatchNo = const Value.absent(),
                Value<bool> hasSerialNo = const Value.absent(),
                Value<double?> standardRate = const Value.absent(),
                Value<String> uom = const Value.absent(),
                Value<double> conversionFactor = const Value.absent(),
                Value<String?> batchNo = const Value.absent(),
                Value<String?> serialNo = const Value.absent(),
                Value<String?> expiryDate = const Value.absent(),
                Value<double> qty = const Value.absent(),
                Value<double> rate = const Value.absent(),
                Value<double> amount = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PosCartLinesCompanion(
                id: id,
                cartId: cartId,
                itemId: itemId,
                itemCode: itemCode,
                itemName: itemName,
                itemGroup: itemGroup,
                stockUom: stockUom,
                image: image,
                currency: currency,
                hasBatchNo: hasBatchNo,
                hasSerialNo: hasSerialNo,
                standardRate: standardRate,
                uom: uom,
                conversionFactor: conversionFactor,
                batchNo: batchNo,
                serialNo: serialNo,
                expiryDate: expiryDate,
                qty: qty,
                rate: rate,
                amount: amount,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String cartId,
                required String itemId,
                Value<String?> itemCode = const Value.absent(),
                required String itemName,
                required String itemGroup,
                required String stockUom,
                Value<String?> image = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<bool> hasBatchNo = const Value.absent(),
                Value<bool> hasSerialNo = const Value.absent(),
                Value<double?> standardRate = const Value.absent(),
                required String uom,
                Value<double> conversionFactor = const Value.absent(),
                Value<String?> batchNo = const Value.absent(),
                Value<String?> serialNo = const Value.absent(),
                Value<String?> expiryDate = const Value.absent(),
                required double qty,
                required double rate,
                required double amount,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PosCartLinesCompanion.insert(
                id: id,
                cartId: cartId,
                itemId: itemId,
                itemCode: itemCode,
                itemName: itemName,
                itemGroup: itemGroup,
                stockUom: stockUom,
                image: image,
                currency: currency,
                hasBatchNo: hasBatchNo,
                hasSerialNo: hasSerialNo,
                standardRate: standardRate,
                uom: uom,
                conversionFactor: conversionFactor,
                batchNo: batchNo,
                serialNo: serialNo,
                expiryDate: expiryDate,
                qty: qty,
                rate: rate,
                amount: amount,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PosCartLinesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $PosCartLinesTable,
      PosCartLine,
      $$PosCartLinesTableFilterComposer,
      $$PosCartLinesTableOrderingComposer,
      $$PosCartLinesTableAnnotationComposer,
      $$PosCartLinesTableCreateCompanionBuilder,
      $$PosCartLinesTableUpdateCompanionBuilder,
      (
        PosCartLine,
        BaseReferences<_$LocalDatabase, $PosCartLinesTable, PosCartLine>,
      ),
      PosCartLine,
      PrefetchHooks Function()
    >;
typedef $$PopCartsTableCreateCompanionBuilder =
    PopCartsCompanion Function({
      required String id,
      required String userId,
      Value<String?> supplier,
      Value<String?> company,
      Value<String?> warehouse,
      Value<String?> postingDate,
      Value<String?> dueDate,
      Value<String?> currency,
      Value<bool> isPaid,
      Value<String?> paymentMode,
      Value<String?> cashBankAccount,
      Value<double?> paidAmount,
      Value<String> status,
      Value<String?> serverInvoiceId,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$PopCartsTableUpdateCompanionBuilder =
    PopCartsCompanion Function({
      Value<String> id,
      Value<String> userId,
      Value<String?> supplier,
      Value<String?> company,
      Value<String?> warehouse,
      Value<String?> postingDate,
      Value<String?> dueDate,
      Value<String?> currency,
      Value<bool> isPaid,
      Value<String?> paymentMode,
      Value<String?> cashBankAccount,
      Value<double?> paidAmount,
      Value<String> status,
      Value<String?> serverInvoiceId,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$PopCartsTableFilterComposer
    extends Composer<_$LocalDatabase, $PopCartsTable> {
  $$PopCartsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get supplier => $composableBuilder(
    column: $table.supplier,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get company => $composableBuilder(
    column: $table.company,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get warehouse => $composableBuilder(
    column: $table.warehouse,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get postingDate => $composableBuilder(
    column: $table.postingDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPaid => $composableBuilder(
    column: $table.isPaid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentMode => $composableBuilder(
    column: $table.paymentMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cashBankAccount => $composableBuilder(
    column: $table.cashBankAccount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get paidAmount => $composableBuilder(
    column: $table.paidAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverInvoiceId => $composableBuilder(
    column: $table.serverInvoiceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PopCartsTableOrderingComposer
    extends Composer<_$LocalDatabase, $PopCartsTable> {
  $$PopCartsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get supplier => $composableBuilder(
    column: $table.supplier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get company => $composableBuilder(
    column: $table.company,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get warehouse => $composableBuilder(
    column: $table.warehouse,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get postingDate => $composableBuilder(
    column: $table.postingDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPaid => $composableBuilder(
    column: $table.isPaid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentMode => $composableBuilder(
    column: $table.paymentMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cashBankAccount => $composableBuilder(
    column: $table.cashBankAccount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get paidAmount => $composableBuilder(
    column: $table.paidAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverInvoiceId => $composableBuilder(
    column: $table.serverInvoiceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PopCartsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $PopCartsTable> {
  $$PopCartsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get supplier =>
      $composableBuilder(column: $table.supplier, builder: (column) => column);

  GeneratedColumn<String> get company =>
      $composableBuilder(column: $table.company, builder: (column) => column);

  GeneratedColumn<String> get warehouse =>
      $composableBuilder(column: $table.warehouse, builder: (column) => column);

  GeneratedColumn<String> get postingDate => $composableBuilder(
    column: $table.postingDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<bool> get isPaid =>
      $composableBuilder(column: $table.isPaid, builder: (column) => column);

  GeneratedColumn<String> get paymentMode => $composableBuilder(
    column: $table.paymentMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cashBankAccount => $composableBuilder(
    column: $table.cashBankAccount,
    builder: (column) => column,
  );

  GeneratedColumn<double> get paidAmount => $composableBuilder(
    column: $table.paidAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get serverInvoiceId => $composableBuilder(
    column: $table.serverInvoiceId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PopCartsTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $PopCartsTable,
          PopCart,
          $$PopCartsTableFilterComposer,
          $$PopCartsTableOrderingComposer,
          $$PopCartsTableAnnotationComposer,
          $$PopCartsTableCreateCompanionBuilder,
          $$PopCartsTableUpdateCompanionBuilder,
          (PopCart, BaseReferences<_$LocalDatabase, $PopCartsTable, PopCart>),
          PopCart,
          PrefetchHooks Function()
        > {
  $$PopCartsTableTableManager(_$LocalDatabase db, $PopCartsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PopCartsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PopCartsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PopCartsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String?> supplier = const Value.absent(),
                Value<String?> company = const Value.absent(),
                Value<String?> warehouse = const Value.absent(),
                Value<String?> postingDate = const Value.absent(),
                Value<String?> dueDate = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<bool> isPaid = const Value.absent(),
                Value<String?> paymentMode = const Value.absent(),
                Value<String?> cashBankAccount = const Value.absent(),
                Value<double?> paidAmount = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> serverInvoiceId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PopCartsCompanion(
                id: id,
                userId: userId,
                supplier: supplier,
                company: company,
                warehouse: warehouse,
                postingDate: postingDate,
                dueDate: dueDate,
                currency: currency,
                isPaid: isPaid,
                paymentMode: paymentMode,
                cashBankAccount: cashBankAccount,
                paidAmount: paidAmount,
                status: status,
                serverInvoiceId: serverInvoiceId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String userId,
                Value<String?> supplier = const Value.absent(),
                Value<String?> company = const Value.absent(),
                Value<String?> warehouse = const Value.absent(),
                Value<String?> postingDate = const Value.absent(),
                Value<String?> dueDate = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<bool> isPaid = const Value.absent(),
                Value<String?> paymentMode = const Value.absent(),
                Value<String?> cashBankAccount = const Value.absent(),
                Value<double?> paidAmount = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> serverInvoiceId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PopCartsCompanion.insert(
                id: id,
                userId: userId,
                supplier: supplier,
                company: company,
                warehouse: warehouse,
                postingDate: postingDate,
                dueDate: dueDate,
                currency: currency,
                isPaid: isPaid,
                paymentMode: paymentMode,
                cashBankAccount: cashBankAccount,
                paidAmount: paidAmount,
                status: status,
                serverInvoiceId: serverInvoiceId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PopCartsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $PopCartsTable,
      PopCart,
      $$PopCartsTableFilterComposer,
      $$PopCartsTableOrderingComposer,
      $$PopCartsTableAnnotationComposer,
      $$PopCartsTableCreateCompanionBuilder,
      $$PopCartsTableUpdateCompanionBuilder,
      (PopCart, BaseReferences<_$LocalDatabase, $PopCartsTable, PopCart>),
      PopCart,
      PrefetchHooks Function()
    >;
typedef $$PopCartLinesTableCreateCompanionBuilder =
    PopCartLinesCompanion Function({
      required String id,
      required String cartId,
      required String itemId,
      Value<String?> itemCode,
      required String itemName,
      required String stockUom,
      Value<String?> barcode,
      Value<String?> image,
      Value<String?> currency,
      required String uom,
      Value<double> conversionFactor,
      Value<String?> batchNo,
      Value<String?> serialNo,
      Value<String?> expiryDate,
      required double qty,
      required double rate,
      required double amount,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$PopCartLinesTableUpdateCompanionBuilder =
    PopCartLinesCompanion Function({
      Value<String> id,
      Value<String> cartId,
      Value<String> itemId,
      Value<String?> itemCode,
      Value<String> itemName,
      Value<String> stockUom,
      Value<String?> barcode,
      Value<String?> image,
      Value<String?> currency,
      Value<String> uom,
      Value<double> conversionFactor,
      Value<String?> batchNo,
      Value<String?> serialNo,
      Value<String?> expiryDate,
      Value<double> qty,
      Value<double> rate,
      Value<double> amount,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$PopCartLinesTableFilterComposer
    extends Composer<_$LocalDatabase, $PopCartLinesTable> {
  $$PopCartLinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cartId => $composableBuilder(
    column: $table.cartId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stockUom => $composableBuilder(
    column: $table.stockUom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uom => $composableBuilder(
    column: $table.uom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get conversionFactor => $composableBuilder(
    column: $table.conversionFactor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get batchNo => $composableBuilder(
    column: $table.batchNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serialNo => $composableBuilder(
    column: $table.serialNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get qty => $composableBuilder(
    column: $table.qty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rate => $composableBuilder(
    column: $table.rate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PopCartLinesTableOrderingComposer
    extends Composer<_$LocalDatabase, $PopCartLinesTable> {
  $$PopCartLinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cartId => $composableBuilder(
    column: $table.cartId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stockUom => $composableBuilder(
    column: $table.stockUom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uom => $composableBuilder(
    column: $table.uom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get conversionFactor => $composableBuilder(
    column: $table.conversionFactor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get batchNo => $composableBuilder(
    column: $table.batchNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serialNo => $composableBuilder(
    column: $table.serialNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get qty => $composableBuilder(
    column: $table.qty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rate => $composableBuilder(
    column: $table.rate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PopCartLinesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $PopCartLinesTable> {
  $$PopCartLinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get cartId =>
      $composableBuilder(column: $table.cartId, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get itemCode =>
      $composableBuilder(column: $table.itemCode, builder: (column) => column);

  GeneratedColumn<String> get itemName =>
      $composableBuilder(column: $table.itemName, builder: (column) => column);

  GeneratedColumn<String> get stockUom =>
      $composableBuilder(column: $table.stockUom, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<String> get image =>
      $composableBuilder(column: $table.image, builder: (column) => column);

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<String> get uom =>
      $composableBuilder(column: $table.uom, builder: (column) => column);

  GeneratedColumn<double> get conversionFactor => $composableBuilder(
    column: $table.conversionFactor,
    builder: (column) => column,
  );

  GeneratedColumn<String> get batchNo =>
      $composableBuilder(column: $table.batchNo, builder: (column) => column);

  GeneratedColumn<String> get serialNo =>
      $composableBuilder(column: $table.serialNo, builder: (column) => column);

  GeneratedColumn<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => column,
  );

  GeneratedColumn<double> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);

  GeneratedColumn<double> get rate =>
      $composableBuilder(column: $table.rate, builder: (column) => column);

  GeneratedColumn<double> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PopCartLinesTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $PopCartLinesTable,
          PopCartLine,
          $$PopCartLinesTableFilterComposer,
          $$PopCartLinesTableOrderingComposer,
          $$PopCartLinesTableAnnotationComposer,
          $$PopCartLinesTableCreateCompanionBuilder,
          $$PopCartLinesTableUpdateCompanionBuilder,
          (
            PopCartLine,
            BaseReferences<_$LocalDatabase, $PopCartLinesTable, PopCartLine>,
          ),
          PopCartLine,
          PrefetchHooks Function()
        > {
  $$PopCartLinesTableTableManager(_$LocalDatabase db, $PopCartLinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PopCartLinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PopCartLinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PopCartLinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> cartId = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String?> itemCode = const Value.absent(),
                Value<String> itemName = const Value.absent(),
                Value<String> stockUom = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<String?> image = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<String> uom = const Value.absent(),
                Value<double> conversionFactor = const Value.absent(),
                Value<String?> batchNo = const Value.absent(),
                Value<String?> serialNo = const Value.absent(),
                Value<String?> expiryDate = const Value.absent(),
                Value<double> qty = const Value.absent(),
                Value<double> rate = const Value.absent(),
                Value<double> amount = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PopCartLinesCompanion(
                id: id,
                cartId: cartId,
                itemId: itemId,
                itemCode: itemCode,
                itemName: itemName,
                stockUom: stockUom,
                barcode: barcode,
                image: image,
                currency: currency,
                uom: uom,
                conversionFactor: conversionFactor,
                batchNo: batchNo,
                serialNo: serialNo,
                expiryDate: expiryDate,
                qty: qty,
                rate: rate,
                amount: amount,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String cartId,
                required String itemId,
                Value<String?> itemCode = const Value.absent(),
                required String itemName,
                required String stockUom,
                Value<String?> barcode = const Value.absent(),
                Value<String?> image = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                required String uom,
                Value<double> conversionFactor = const Value.absent(),
                Value<String?> batchNo = const Value.absent(),
                Value<String?> serialNo = const Value.absent(),
                Value<String?> expiryDate = const Value.absent(),
                required double qty,
                required double rate,
                required double amount,
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PopCartLinesCompanion.insert(
                id: id,
                cartId: cartId,
                itemId: itemId,
                itemCode: itemCode,
                itemName: itemName,
                stockUom: stockUom,
                barcode: barcode,
                image: image,
                currency: currency,
                uom: uom,
                conversionFactor: conversionFactor,
                batchNo: batchNo,
                serialNo: serialNo,
                expiryDate: expiryDate,
                qty: qty,
                rate: rate,
                amount: amount,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PopCartLinesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $PopCartLinesTable,
      PopCartLine,
      $$PopCartLinesTableFilterComposer,
      $$PopCartLinesTableOrderingComposer,
      $$PopCartLinesTableAnnotationComposer,
      $$PopCartLinesTableCreateCompanionBuilder,
      $$PopCartLinesTableUpdateCompanionBuilder,
      (
        PopCartLine,
        BaseReferences<_$LocalDatabase, $PopCartLinesTable, PopCartLine>,
      ),
      PopCartLine,
      PrefetchHooks Function()
    >;
typedef $$PosCatalogCacheEntriesTableCreateCompanionBuilder =
    PosCatalogCacheEntriesCompanion Function({
      required String id,
      required String cacheKey,
      required int sortOrder,
      required String itemId,
      Value<String?> itemCode,
      required String itemName,
      required String itemGroup,
      required String stockUom,
      Value<String?> barcode,
      Value<String?> image,
      Value<String?> description,
      Value<double?> stockQty,
      Value<double?> openingStock,
      Value<bool> disabled,
      Value<bool> hasVariants,
      Value<bool> maintainStock,
      Value<bool> hasBatchNo,
      Value<bool> createNewBatch,
      Value<bool> hasSerialNo,
      Value<bool> hasExpiryDate,
      Value<double?> valuationRate,
      Value<double?> standardRate,
      Value<String?> currency,
      Value<DateTime?> modified,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$PosCatalogCacheEntriesTableUpdateCompanionBuilder =
    PosCatalogCacheEntriesCompanion Function({
      Value<String> id,
      Value<String> cacheKey,
      Value<int> sortOrder,
      Value<String> itemId,
      Value<String?> itemCode,
      Value<String> itemName,
      Value<String> itemGroup,
      Value<String> stockUom,
      Value<String?> barcode,
      Value<String?> image,
      Value<String?> description,
      Value<double?> stockQty,
      Value<double?> openingStock,
      Value<bool> disabled,
      Value<bool> hasVariants,
      Value<bool> maintainStock,
      Value<bool> hasBatchNo,
      Value<bool> createNewBatch,
      Value<bool> hasSerialNo,
      Value<bool> hasExpiryDate,
      Value<double?> valuationRate,
      Value<double?> standardRate,
      Value<String?> currency,
      Value<DateTime?> modified,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$PosCatalogCacheEntriesTableFilterComposer
    extends Composer<_$LocalDatabase, $PosCatalogCacheEntriesTable> {
  $$PosCatalogCacheEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemGroup => $composableBuilder(
    column: $table.itemGroup,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stockUom => $composableBuilder(
    column: $table.stockUom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get stockQty => $composableBuilder(
    column: $table.stockQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get openingStock => $composableBuilder(
    column: $table.openingStock,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get disabled => $composableBuilder(
    column: $table.disabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasVariants => $composableBuilder(
    column: $table.hasVariants,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get maintainStock => $composableBuilder(
    column: $table.maintainStock,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasBatchNo => $composableBuilder(
    column: $table.hasBatchNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get createNewBatch => $composableBuilder(
    column: $table.createNewBatch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasSerialNo => $composableBuilder(
    column: $table.hasSerialNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasExpiryDate => $composableBuilder(
    column: $table.hasExpiryDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get valuationRate => $composableBuilder(
    column: $table.valuationRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get standardRate => $composableBuilder(
    column: $table.standardRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get modified => $composableBuilder(
    column: $table.modified,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PosCatalogCacheEntriesTableOrderingComposer
    extends Composer<_$LocalDatabase, $PosCatalogCacheEntriesTable> {
  $$PosCatalogCacheEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemGroup => $composableBuilder(
    column: $table.itemGroup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stockUom => $composableBuilder(
    column: $table.stockUom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get stockQty => $composableBuilder(
    column: $table.stockQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get openingStock => $composableBuilder(
    column: $table.openingStock,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get disabled => $composableBuilder(
    column: $table.disabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasVariants => $composableBuilder(
    column: $table.hasVariants,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get maintainStock => $composableBuilder(
    column: $table.maintainStock,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasBatchNo => $composableBuilder(
    column: $table.hasBatchNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get createNewBatch => $composableBuilder(
    column: $table.createNewBatch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasSerialNo => $composableBuilder(
    column: $table.hasSerialNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasExpiryDate => $composableBuilder(
    column: $table.hasExpiryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get valuationRate => $composableBuilder(
    column: $table.valuationRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get standardRate => $composableBuilder(
    column: $table.standardRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currency => $composableBuilder(
    column: $table.currency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get modified => $composableBuilder(
    column: $table.modified,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PosCatalogCacheEntriesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $PosCatalogCacheEntriesTable> {
  $$PosCatalogCacheEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get cacheKey =>
      $composableBuilder(column: $table.cacheKey, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get itemCode =>
      $composableBuilder(column: $table.itemCode, builder: (column) => column);

  GeneratedColumn<String> get itemName =>
      $composableBuilder(column: $table.itemName, builder: (column) => column);

  GeneratedColumn<String> get itemGroup =>
      $composableBuilder(column: $table.itemGroup, builder: (column) => column);

  GeneratedColumn<String> get stockUom =>
      $composableBuilder(column: $table.stockUom, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<String> get image =>
      $composableBuilder(column: $table.image, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<double> get stockQty =>
      $composableBuilder(column: $table.stockQty, builder: (column) => column);

  GeneratedColumn<double> get openingStock => $composableBuilder(
    column: $table.openingStock,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get disabled =>
      $composableBuilder(column: $table.disabled, builder: (column) => column);

  GeneratedColumn<bool> get hasVariants => $composableBuilder(
    column: $table.hasVariants,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get maintainStock => $composableBuilder(
    column: $table.maintainStock,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasBatchNo => $composableBuilder(
    column: $table.hasBatchNo,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get createNewBatch => $composableBuilder(
    column: $table.createNewBatch,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasSerialNo => $composableBuilder(
    column: $table.hasSerialNo,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasExpiryDate => $composableBuilder(
    column: $table.hasExpiryDate,
    builder: (column) => column,
  );

  GeneratedColumn<double> get valuationRate => $composableBuilder(
    column: $table.valuationRate,
    builder: (column) => column,
  );

  GeneratedColumn<double> get standardRate => $composableBuilder(
    column: $table.standardRate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currency =>
      $composableBuilder(column: $table.currency, builder: (column) => column);

  GeneratedColumn<DateTime> get modified =>
      $composableBuilder(column: $table.modified, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PosCatalogCacheEntriesTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $PosCatalogCacheEntriesTable,
          PosCatalogCacheEntry,
          $$PosCatalogCacheEntriesTableFilterComposer,
          $$PosCatalogCacheEntriesTableOrderingComposer,
          $$PosCatalogCacheEntriesTableAnnotationComposer,
          $$PosCatalogCacheEntriesTableCreateCompanionBuilder,
          $$PosCatalogCacheEntriesTableUpdateCompanionBuilder,
          (
            PosCatalogCacheEntry,
            BaseReferences<
              _$LocalDatabase,
              $PosCatalogCacheEntriesTable,
              PosCatalogCacheEntry
            >,
          ),
          PosCatalogCacheEntry,
          PrefetchHooks Function()
        > {
  $$PosCatalogCacheEntriesTableTableManager(
    _$LocalDatabase db,
    $PosCatalogCacheEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PosCatalogCacheEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$PosCatalogCacheEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PosCatalogCacheEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> cacheKey = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String?> itemCode = const Value.absent(),
                Value<String> itemName = const Value.absent(),
                Value<String> itemGroup = const Value.absent(),
                Value<String> stockUom = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<String?> image = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<double?> stockQty = const Value.absent(),
                Value<double?> openingStock = const Value.absent(),
                Value<bool> disabled = const Value.absent(),
                Value<bool> hasVariants = const Value.absent(),
                Value<bool> maintainStock = const Value.absent(),
                Value<bool> hasBatchNo = const Value.absent(),
                Value<bool> createNewBatch = const Value.absent(),
                Value<bool> hasSerialNo = const Value.absent(),
                Value<bool> hasExpiryDate = const Value.absent(),
                Value<double?> valuationRate = const Value.absent(),
                Value<double?> standardRate = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<DateTime?> modified = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PosCatalogCacheEntriesCompanion(
                id: id,
                cacheKey: cacheKey,
                sortOrder: sortOrder,
                itemId: itemId,
                itemCode: itemCode,
                itemName: itemName,
                itemGroup: itemGroup,
                stockUom: stockUom,
                barcode: barcode,
                image: image,
                description: description,
                stockQty: stockQty,
                openingStock: openingStock,
                disabled: disabled,
                hasVariants: hasVariants,
                maintainStock: maintainStock,
                hasBatchNo: hasBatchNo,
                createNewBatch: createNewBatch,
                hasSerialNo: hasSerialNo,
                hasExpiryDate: hasExpiryDate,
                valuationRate: valuationRate,
                standardRate: standardRate,
                currency: currency,
                modified: modified,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String cacheKey,
                required int sortOrder,
                required String itemId,
                Value<String?> itemCode = const Value.absent(),
                required String itemName,
                required String itemGroup,
                required String stockUom,
                Value<String?> barcode = const Value.absent(),
                Value<String?> image = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<double?> stockQty = const Value.absent(),
                Value<double?> openingStock = const Value.absent(),
                Value<bool> disabled = const Value.absent(),
                Value<bool> hasVariants = const Value.absent(),
                Value<bool> maintainStock = const Value.absent(),
                Value<bool> hasBatchNo = const Value.absent(),
                Value<bool> createNewBatch = const Value.absent(),
                Value<bool> hasSerialNo = const Value.absent(),
                Value<bool> hasExpiryDate = const Value.absent(),
                Value<double?> valuationRate = const Value.absent(),
                Value<double?> standardRate = const Value.absent(),
                Value<String?> currency = const Value.absent(),
                Value<DateTime?> modified = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PosCatalogCacheEntriesCompanion.insert(
                id: id,
                cacheKey: cacheKey,
                sortOrder: sortOrder,
                itemId: itemId,
                itemCode: itemCode,
                itemName: itemName,
                itemGroup: itemGroup,
                stockUom: stockUom,
                barcode: barcode,
                image: image,
                description: description,
                stockQty: stockQty,
                openingStock: openingStock,
                disabled: disabled,
                hasVariants: hasVariants,
                maintainStock: maintainStock,
                hasBatchNo: hasBatchNo,
                createNewBatch: createNewBatch,
                hasSerialNo: hasSerialNo,
                hasExpiryDate: hasExpiryDate,
                valuationRate: valuationRate,
                standardRate: standardRate,
                currency: currency,
                modified: modified,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PosCatalogCacheEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $PosCatalogCacheEntriesTable,
      PosCatalogCacheEntry,
      $$PosCatalogCacheEntriesTableFilterComposer,
      $$PosCatalogCacheEntriesTableOrderingComposer,
      $$PosCatalogCacheEntriesTableAnnotationComposer,
      $$PosCatalogCacheEntriesTableCreateCompanionBuilder,
      $$PosCatalogCacheEntriesTableUpdateCompanionBuilder,
      (
        PosCatalogCacheEntry,
        BaseReferences<
          _$LocalDatabase,
          $PosCatalogCacheEntriesTable,
          PosCatalogCacheEntry
        >,
      ),
      PosCatalogCacheEntry,
      PrefetchHooks Function()
    >;

class $LocalDatabaseManager {
  final _$LocalDatabase _db;
  $LocalDatabaseManager(this._db);
  $$CachedItemsTableTableManager get cachedItems =>
      $$CachedItemsTableTableManager(_db, _db.cachedItems);
  $$PosCartsTableTableManager get posCarts =>
      $$PosCartsTableTableManager(_db, _db.posCarts);
  $$PosCartLinesTableTableManager get posCartLines =>
      $$PosCartLinesTableTableManager(_db, _db.posCartLines);
  $$PopCartsTableTableManager get popCarts =>
      $$PopCartsTableTableManager(_db, _db.popCarts);
  $$PopCartLinesTableTableManager get popCartLines =>
      $$PopCartLinesTableTableManager(_db, _db.popCartLines);
  $$PosCatalogCacheEntriesTableTableManager get posCatalogCacheEntries =>
      $$PosCatalogCacheEntriesTableTableManager(
        _db,
        _db.posCatalogCacheEntries,
      );
}
