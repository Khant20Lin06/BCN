class ApiConstants {
  ApiConstants._();

  static const int defaultPageSize = 20;

  static const String loggedUserPath =
      '/api/method/frappe.auth.get_logged_user';
  static const String bcnGetUserRolesPath = '/api/method/bcn_get_user_roles';
  static const String bcnIsUserInRolePath = '/api/method/bcn_is_user_in_role';
  static const String bcnPurchaseInvoicePayPath =
      '/api/method/bcn_purchase_invoice_pay';
  static const String forgotPasswordPath =
      '/api/method/frappe.core.doctype.user.user.reset_password';
  static const String itemPath = '/api/resource/Item';
  static const String batchPath = '/api/resource/Batch';
  static const String itemPricePath = '/api/resource/Item Price';
  static const String stockBalancePath = '/api/resource/Bin';
  static const String stockTakingPath = '/api/resource/BCN Stock Taking';
  static const String stockReconciliationPath =
      '/api/resource/Stock Reconciliation';
  static const String userPath = '/api/resource/User';
  static const String customerPath = '/api/resource/Customer';
  static const String supplierPath = '/api/resource/Supplier';
  static const String brandPath = '/api/resource/Brand';
  static const String posProfilePath = '/api/resource/POS Profile';
  static const String purchaseInvoicePath = '/api/resource/Purchase Invoice';
  static const String paymentEntryPath = '/api/resource/Payment Entry';
  static const String salesInvoicePath = '/api/resource/Sales Invoice';
  static const String salesOrderPath = '/api/resource/Sales Order';
  static const String priceListPath = '/api/resource/Price List';
  static const String campaignPath = '/api/resource/Campaign';
  static const String currencyPath = '/api/resource/Currency';
  static const String companyPath = '/api/resource/Company';
  static const String warehousePath = '/api/resource/Warehouse';
  static const String modeOfPaymentPath = '/api/resource/Mode of Payment';
  static const String accountPath = '/api/resource/Account';
  static const String costCenterPath = '/api/resource/Cost Center';
  static const String customerGroupPath = '/api/resource/Customer Group';
  static const String supplierGroupPath = '/api/resource/Supplier Group';
  static const String territoryPath = '/api/resource/Territory';
  static const String rolePath = '/api/resource/Role';
  static const String reportPath = '/api/resource/Report';
  static const String uploadFilePath = '/api/method/upload_file';
  static const String uploadFileV2Path = '/api/v2/method/upload_file';
  static const String queryReportGetScriptPath =
      '/api/method/frappe.desk.query_report.get_script';
  static const String queryReportRunPath =
      '/api/method/frappe.desk.query_report.run';
  static const String frappeClientGetListPath =
      '/api/method/frappe.client.get_list';
  static const String frappeClientGetSinglePath =
      '/api/method/frappe.client.get_single';
  static const String itemGroupPath = '/api/resource/Item Group';
  static const String uomPath = '/api/resource/UOM';
  static const String hasRolePath = '/api/resource/Has Role';
  static const String docPermPath = '/api/resource/DocPerm';

  static const List<String> docPermFields = <String>[
    'name',
    'parent',
    'role',
    'permlevel',
    'select',
    'read',
    'write',
    'create',
    'delete',
    'submit',
    'cancel',
    'amend',
    'report',
    'print',
    'email',
    'export',
    'import',
    'share',
  ];

  static const List<String> itemListFields = <String>[
    'name',
    'item_code',
    'item_name',
    'item_group',
    'brand',
    'stock_uom',
    'barcode',
    'barcodes',
    'image',
    'description',
    'opening_stock',
    'is_stock_item',
    'disabled',
    'has_variants',
    'valuation_rate',
    'standard_rate',
    'modified',
  ];

  static const List<String> customerFields = <String>[
    'name',
    'customer_name',
    'customer_type',
    'customer_group',
    'territory',
    'default_price_list',
    'email_id',
    'mobile_no',
    'creation',
    'modified',
  ];

  static const List<String> supplierFields = <String>[
    'name',
    'supplier_name',
    'supplier_group',
    'disabled',
    'creation',
    'modified',
  ];

  static const List<String> brandFields = <String>[
    'name',
    'brand',
    'description',
    'creation',
    'modified',
  ];

  static const List<String> itemGroupFields = <String>[
    'name',
    'item_group_name',
    'parent_item_group',
    'is_group',
    'creation',
    'modified',
  ];

  static const List<String> warehouseFields = <String>[
    'name',
    'warehouse_name',
    'company',
    'parent_warehouse',
    'is_group',
    'disabled',
    'creation',
    'modified',
  ];

  static const List<String> posProfileFields = <String>[
    'name',
    'company',
    'warehouse',
    'default_stock_uom',
    'selling_price_list',
    'currency',
    'customer',
    'applicable_for_users',
    'write_off_account',
    'write_off_cost_center',
    'write_off_limit',
    'disabled',
    'creation',
    'modified',
  ];

  static const List<String> batchFields = <String>[
    'name',
    'batch_id',
    'item',
    'manufacturing_date',
    'expiry_date',
    'creation',
    'modified',
  ];

  static const List<String> territoryFields = <String>[
    'name',
    'territory_name',
    'parent_territory',
    'is_group',
    'creation',
    'modified',
  ];

  static const List<String> itemDetailFields = <String>[
    ...itemListFields,
    'has_batch_no',
    'create_new_batch',
    'has_serial_no',
    'has_expiry_date',
    'shelf_life_in_days',
    'uoms',
  ];

  static const List<String> posProfileDetailFields = <String>[
    ...posProfileFields,
    'payments',
    'item_groups',
  ];

  static const List<String> purchaseInvoiceFields = <String>[
    'name',
    'supplier',
    'company',
    'posting_date',
    'due_date',
    'currency',
    'set_warehouse',
    'update_stock',
    'is_paid',
    'mode_of_payment',
    'cash_bank_account',
    'paid_amount',
    'outstanding_amount',
    'grand_total',
    'status',
    'docstatus',
    'is_return',
    'return_against',
    'amended_from',
    'creation',
    'modified',
  ];

  static const List<String> modeOfPaymentFields = <String>[
    'name',
    'mode_of_payment',
    'type',
    'enabled',
    'creation',
    'modified',
  ];

  static const List<String> salesInvoiceFields = <String>[
    'name',
    'docstatus',
    'customer',
    'customer_name',
    'company',
    'posting_date',
    'due_date',
    'currency',
    'selling_price_list',
    'set_warehouse',
    'update_stock',
    'is_pos',
    'mode_of_payment',
    'cash_bank_account',
    'paid_amount',
    'outstanding_amount',
    'grand_total',
    'status',
    'is_return',
    'return_against',
    'amended_from',
    'creation',
    'modified',
  ];

  static const List<String> salesOrderFields = <String>[
    'name',
    'docstatus',
    'customer',
    'customer_name',
    'company',
    'transaction_date',
    'delivery_date',
    'currency',
    'selling_price_list',
    'set_warehouse',
    'grand_total',
    'status',
    'creation',
    'modified',
  ];

  static const List<String> itemPriceFields = <String>[
    'name',
    'item_code',
    'item_name',
    'uom',
    'price_list',
    'currency',
    'valid_from',
    'price_list_rate',
    'creation',
    'modified',
  ];

  static const List<String> stockBalanceFields = <String>[
    'name',
    'item_code',
    'warehouse',
    'actual_qty',
    'stock_uom',
    'valuation_rate',
    'creation',
    'modified',
  ];

  static const List<String> stockTakingFields = <String>[
    'name',
    'warehouse',
    'item',
    'ground_uom',
    'stock_balance',
    'ground_qty',
    'transaction_date',
    'transaction_time',
    'docstatus',
    'creation',
    'modified',
  ];
}
