import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_my.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('my'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'ERP Item Mobile'**
  String get appTitle;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @languageEnglishShort.
  ///
  /// In en, this message translates to:
  /// **'Eng'**
  String get languageEnglishShort;

  /// No description provided for @languageMyanmarShort.
  ///
  /// In en, this message translates to:
  /// **'MM'**
  String get languageMyanmarShort;

  /// No description provided for @languageEnglishName.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglishName;

  /// No description provided for @languageMyanmarName.
  ///
  /// In en, this message translates to:
  /// **'Myanmar'**
  String get languageMyanmarName;

  /// No description provided for @saveLabel.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveLabel;

  /// No description provided for @retryLabel.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryLabel;

  /// No description provided for @clearLabel.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearLabel;

  /// No description provided for @cancelLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelLabel;

  /// No description provided for @applyLabel.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get applyLabel;

  /// No description provided for @addLabel.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addLabel;

  /// No description provided for @deleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteLabel;

  /// No description provided for @submitLabel.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submitLabel;

  /// No description provided for @yesLabel.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yesLabel;

  /// No description provided for @noLabel.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get noLabel;

  /// No description provided for @companyLabel.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get companyLabel;

  /// No description provided for @filterLabel.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filterLabel;

  /// No description provided for @viewsLabel.
  ///
  /// In en, this message translates to:
  /// **'Views'**
  String get viewsLabel;

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @dateAndTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Date and Time'**
  String get dateAndTimeLabel;

  /// No description provided for @fromDateLabel.
  ///
  /// In en, this message translates to:
  /// **'From Date'**
  String get fromDateLabel;

  /// No description provided for @toDateLabel.
  ///
  /// In en, this message translates to:
  /// **'To Date'**
  String get toDateLabel;

  /// No description provided for @itemLabel.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get itemLabel;

  /// No description provided for @itemNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get itemNameLabel;

  /// No description provided for @itemGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Item Group'**
  String get itemGroupLabel;

  /// No description provided for @brandLabel.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get brandLabel;

  /// No description provided for @batchLabel.
  ///
  /// In en, this message translates to:
  /// **'Batch'**
  String get batchLabel;

  /// No description provided for @serialLabel.
  ///
  /// In en, this message translates to:
  /// **'Serial'**
  String get serialLabel;

  /// No description provided for @uomLabel.
  ///
  /// In en, this message translates to:
  /// **'UOM'**
  String get uomLabel;

  /// No description provided for @unitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unitLabel;

  /// No description provided for @warehouseLabel.
  ///
  /// In en, this message translates to:
  /// **'Warehouse'**
  String get warehouseLabel;

  /// No description provided for @territoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Territory'**
  String get territoryLabel;

  /// No description provided for @profileLabel.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileLabel;

  /// No description provided for @supplierLabel.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get supplierLabel;

  /// No description provided for @buyingLabel.
  ///
  /// In en, this message translates to:
  /// **'Buying'**
  String get buyingLabel;

  /// No description provided for @purchaseLabel.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get purchaseLabel;

  /// No description provided for @modeOfPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Mode of Payment'**
  String get modeOfPaymentLabel;

  /// No description provided for @accountLabel.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountLabel;

  /// No description provided for @paidFromLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid From'**
  String get paidFromLabel;

  /// No description provided for @paidToLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid To'**
  String get paidToLabel;

  /// No description provided for @paymentTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment Type'**
  String get paymentTypeLabel;

  /// No description provided for @cashBankAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Cash/Bank Account'**
  String get cashBankAccountLabel;

  /// No description provided for @isPaidLabel.
  ///
  /// In en, this message translates to:
  /// **'Is Paid'**
  String get isPaidLabel;

  /// No description provided for @isReturnDebitNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Is Return (Debit Note)'**
  String get isReturnDebitNoteLabel;

  /// No description provided for @salesLabel.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get salesLabel;

  /// No description provided for @salesInvoiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Sales Invoice'**
  String get salesInvoiceLabel;

  /// No description provided for @customerLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customerLabel;

  /// No description provided for @sellingLabel.
  ///
  /// In en, this message translates to:
  /// **'Selling'**
  String get sellingLabel;

  /// No description provided for @itemPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Item Price'**
  String get itemPriceLabel;

  /// No description provided for @stockBalanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Stock Balance'**
  String get stockBalanceLabel;

  /// No description provided for @stockBalancesLabel.
  ///
  /// In en, this message translates to:
  /// **'Stock Balances'**
  String get stockBalancesLabel;

  /// No description provided for @stockTakingTitle.
  ///
  /// In en, this message translates to:
  /// **'Ground Stock'**
  String get stockTakingTitle;

  /// No description provided for @expenseTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Expenses Type'**
  String get expenseTypeLabel;

  /// No description provided for @expenseLabel.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expenseLabel;

  /// No description provided for @expenseEntryLabel.
  ///
  /// In en, this message translates to:
  /// **'Expense Entry'**
  String get expenseEntryLabel;

  /// No description provided for @expenseEntriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Expense Entries'**
  String get expenseEntriesLabel;

  /// No description provided for @expenseTypesLabel.
  ///
  /// In en, this message translates to:
  /// **'Expense Types'**
  String get expenseTypesLabel;

  /// No description provided for @purchaseInvoiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Purchase Invoice'**
  String get purchaseInvoiceLabel;

  /// No description provided for @purchaseInvoicesLabel.
  ///
  /// In en, this message translates to:
  /// **'Purchase Invoices'**
  String get purchaseInvoicesLabel;

  /// No description provided for @printerSettingLabel.
  ///
  /// In en, this message translates to:
  /// **'Printer Setting'**
  String get printerSettingLabel;

  /// No description provided for @themeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeLabel;

  /// No description provided for @reportsLabel.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsLabel;

  /// No description provided for @statusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusLabel;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountLabel;

  /// No description provided for @qtyLabel.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get qtyLabel;

  /// No description provided for @groundQtyLabel.
  ///
  /// In en, this message translates to:
  /// **'Ground Qty'**
  String get groundQtyLabel;

  /// No description provided for @groundUomLabel.
  ///
  /// In en, this message translates to:
  /// **'Ground UOM'**
  String get groundUomLabel;

  /// No description provided for @transactionDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Transaction Date'**
  String get transactionDateLabel;

  /// No description provided for @transactionTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Transaction Time'**
  String get transactionTimeLabel;

  /// No description provided for @priceLabel.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get priceLabel;

  /// No description provided for @priceListLabel.
  ///
  /// In en, this message translates to:
  /// **'Price List'**
  String get priceListLabel;

  /// No description provided for @campaignLabel.
  ///
  /// In en, this message translates to:
  /// **'Campaign'**
  String get campaignLabel;

  /// No description provided for @actualQtyLabel.
  ///
  /// In en, this message translates to:
  /// **'Actual Qty'**
  String get actualQtyLabel;

  /// No description provided for @valuationRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Valuation Rate'**
  String get valuationRateLabel;

  /// No description provided for @totalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get totalLabel;

  /// No description provided for @subtotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotalLabel;

  /// No description provided for @unitPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit Price'**
  String get unitPriceLabel;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @phoneNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phoneNumberLabel;

  /// No description provided for @cartLabel.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cartLabel;

  /// No description provided for @infoLabel.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get infoLabel;

  /// No description provided for @sortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortLabel;

  /// No description provided for @dismissLabel.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismissLabel;

  /// No description provided for @listViewLabel.
  ///
  /// In en, this message translates to:
  /// **'List View'**
  String get listViewLabel;

  /// No description provided for @cardViewLabel.
  ///
  /// In en, this message translates to:
  /// **'Card View'**
  String get cardViewLabel;

  /// No description provided for @loadingCustomersLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading customers...'**
  String get loadingCustomersLabel;

  /// No description provided for @loadingWarehousesLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading warehouses...'**
  String get loadingWarehousesLabel;

  /// No description provided for @loadingPriceListsLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading price lists...'**
  String get loadingPriceListsLabel;

  /// No description provided for @loadingCampaignsLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading campaigns...'**
  String get loadingCampaignsLabel;

  /// No description provided for @updatingCustomerDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Updating customer details...'**
  String get updatingCustomerDetailsLabel;

  /// No description provided for @updatingEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Updating email...'**
  String get updatingEmailLabel;

  /// No description provided for @updatingPhoneNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Updating phone number...'**
  String get updatingPhoneNumberLabel;

  /// No description provided for @searchCustomerNameHint.
  ///
  /// In en, this message translates to:
  /// **'Search customer name'**
  String get searchCustomerNameHint;

  /// No description provided for @searchWarehouseHint.
  ///
  /// In en, this message translates to:
  /// **'Search warehouse'**
  String get searchWarehouseHint;

  /// No description provided for @searchPriceListHint.
  ///
  /// In en, this message translates to:
  /// **'Search price list'**
  String get searchPriceListHint;

  /// No description provided for @searchCampaignHint.
  ///
  /// In en, this message translates to:
  /// **'Search campaign (optional)'**
  String get searchCampaignHint;

  /// No description provided for @enterPriceListHint.
  ///
  /// In en, this message translates to:
  /// **'Enter price list'**
  String get enterPriceListHint;

  /// No description provided for @enterCampaignHint.
  ///
  /// In en, this message translates to:
  /// **'Enter campaign (optional)'**
  String get enterCampaignHint;

  /// No description provided for @enterEmailAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Enter email address'**
  String get enterEmailAddressHint;

  /// No description provided for @enterPhoneNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Enter phone number'**
  String get enterPhoneNumberHint;

  /// No description provided for @customerRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Customer is required.'**
  String get customerRequiredMessage;

  /// No description provided for @customerInfoNotSetYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Customer info is not set yet.'**
  String get customerInfoNotSetYetMessage;

  /// No description provided for @warehouseRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Warehouse is required.'**
  String get warehouseRequiredMessage;

  /// No description provided for @priceListRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Price List is required.'**
  String get priceListRequiredMessage;

  /// No description provided for @dateRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Date is required.'**
  String get dateRequiredMessage;

  /// No description provided for @enterPriceMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter price.'**
  String get enterPriceMessage;

  /// No description provided for @serialRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Serial is required.'**
  String get serialRequiredMessage;

  /// No description provided for @batchRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Batch is required.'**
  String get batchRequiredMessage;

  /// No description provided for @enterQtyMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter qty.'**
  String get enterQtyMessage;

  /// No description provided for @validEmailAddressMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get validEmailAddressMessage;

  /// No description provided for @validExpiryDateMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid expiry date.'**
  String get validExpiryDateMessage;

  /// No description provided for @loadingUomLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading UOM...'**
  String get loadingUomLabel;

  /// No description provided for @selectUomLabel.
  ///
  /// In en, this message translates to:
  /// **'Select UOM'**
  String get selectUomLabel;

  /// No description provided for @batchNoLabel.
  ///
  /// In en, this message translates to:
  /// **'Batch No'**
  String get batchNoLabel;

  /// No description provided for @serialNoLabel.
  ///
  /// In en, this message translates to:
  /// **'Serial No'**
  String get serialNoLabel;

  /// No description provided for @noUomAvailableLabel.
  ///
  /// In en, this message translates to:
  /// **'No UOM available'**
  String get noUomAvailableLabel;

  /// No description provided for @loadingValidBatchesLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading valid batches...'**
  String get loadingValidBatchesLabel;

  /// No description provided for @chooseBatchNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Choose batch number'**
  String get chooseBatchNumberHint;

  /// No description provided for @enterBatchNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Enter batch number'**
  String get enterBatchNumberHint;

  /// No description provided for @autoFilledFromAvailableBatchHint.
  ///
  /// In en, this message translates to:
  /// **'Auto-filled from available batch'**
  String get autoFilledFromAvailableBatchHint;

  /// No description provided for @requiredForThisItemLabel.
  ///
  /// In en, this message translates to:
  /// **'Required for this item'**
  String get requiredForThisItemLabel;

  /// No description provided for @expiryDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Expiry Date'**
  String get expiryDateLabel;

  /// No description provided for @autoFilledFromBatchHint.
  ///
  /// In en, this message translates to:
  /// **'Auto-filled from batch'**
  String get autoFilledFromBatchHint;

  /// No description provided for @reportsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by Code, Name, Brand...'**
  String get reportsSearchHint;

  /// No description provided for @itemWiseSalesSummaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Item-wise Sales Summary'**
  String get itemWiseSalesSummaryLabel;

  /// No description provided for @stockBalanceWithPricesLabel.
  ///
  /// In en, this message translates to:
  /// **'Stock Balance with Prices'**
  String get stockBalanceWithPricesLabel;

  /// No description provided for @salesTotalByCustomerWithInvoiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Sales Total by Customer with Invoice'**
  String get salesTotalByCustomerWithInvoiceLabel;

  /// No description provided for @paymentLedgerLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment Ledger'**
  String get paymentLedgerLabel;

  /// No description provided for @salesSummaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Sales Summary'**
  String get salesSummaryLabel;

  /// No description provided for @itemWiseSalesAnalysisLabel.
  ///
  /// In en, this message translates to:
  /// **'Item-wise Sales Analysis'**
  String get itemWiseSalesAnalysisLabel;

  /// No description provided for @batchWiseStockBalanceReportLabel.
  ///
  /// In en, this message translates to:
  /// **'Batch-wise Stock Balance Report'**
  String get batchWiseStockBalanceReportLabel;

  /// No description provided for @reportDescriptionAvailableBatch.
  ///
  /// In en, this message translates to:
  /// **'Inspect available batches by warehouse and item code with current stock context.'**
  String get reportDescriptionAvailableBatch;

  /// No description provided for @reportDescriptionPaymentLedger.
  ///
  /// In en, this message translates to:
  /// **'Review payment ledger movements with summary balances for the selected period.'**
  String get reportDescriptionPaymentLedger;

  /// No description provided for @reportDescriptionSalesAnalysisByQty.
  ///
  /// In en, this message translates to:
  /// **'Review item-wise sales quantities for a date range and company.'**
  String get reportDescriptionSalesAnalysisByQty;

  /// No description provided for @reportDescriptionSalesSummaryByItem.
  ///
  /// In en, this message translates to:
  /// **'Review item-wise sales totals for a date range and company.'**
  String get reportDescriptionSalesSummaryByItem;

  /// No description provided for @reportDescriptionSalesSummaryV2.
  ///
  /// In en, this message translates to:
  /// **'Review sales summary totals in a list table for a date range and company.'**
  String get reportDescriptionSalesSummaryV2;

  /// No description provided for @reportDescriptionStockBalanceWithPrices.
  ///
  /// In en, this message translates to:
  /// **'View current stock balances alongside valuation and price context.'**
  String get reportDescriptionStockBalanceWithPrices;

  /// No description provided for @reportDescriptionSalesTotalByCustomerWithInvoice.
  ///
  /// In en, this message translates to:
  /// **'Summarize sales by customer with linked invoice totals for the chosen period.'**
  String get reportDescriptionSalesTotalByCustomerWithInvoice;

  /// No description provided for @themeStudioDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Adjust application colors and preview the BCN theme palette.'**
  String get themeStudioDescriptionLabel;

  /// No description provided for @themeStudioTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme Studio'**
  String get themeStudioTitleLabel;

  /// No description provided for @resetLabel.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetLabel;

  /// No description provided for @themeChoosePresetOrCustomDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Choose one of the preset colors or pick your own color.'**
  String get themeChoosePresetOrCustomDescriptionLabel;

  /// No description provided for @themeResetToDefaultColorsMessage.
  ///
  /// In en, this message translates to:
  /// **'Theme reset to default colors.'**
  String get themeResetToDefaultColorsMessage;

  /// No description provided for @themeColorUpdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'{sectionLabel} color updated.'**
  String themeColorUpdatedMessage(String sectionLabel);

  /// No description provided for @themeSectionUpdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'{sectionLabel} updated.'**
  String themeSectionUpdatedMessage(String sectionLabel);

  /// No description provided for @themeColorRemovedMessage.
  ///
  /// In en, this message translates to:
  /// **'{sectionLabel} color removed.'**
  String themeColorRemovedMessage(String sectionLabel);

  /// No description provided for @themePickerTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Pick {sectionLabel}'**
  String themePickerTitleLabel(String sectionLabel);

  /// No description provided for @themePickerDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Touch the color area to choose the exact shade you want.'**
  String get themePickerDescriptionLabel;

  /// No description provided for @themeAddColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Add Color'**
  String get themeAddColorLabel;

  /// No description provided for @themeDeleteSelectedColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete Selected Color'**
  String get themeDeleteSelectedColorLabel;

  /// No description provided for @themePickCustomColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Pick a custom color'**
  String get themePickCustomColorLabel;

  /// No description provided for @themePickCustomColorDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Tap to choose a color from the picker.'**
  String get themePickCustomColorDescriptionLabel;

  /// No description provided for @themePickColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Pick Color'**
  String get themePickColorLabel;

  /// No description provided for @themeLivePreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Live Preview'**
  String get themeLivePreviewLabel;

  /// No description provided for @themePreviewHeaderNavbarLabel.
  ///
  /// In en, this message translates to:
  /// **'Header Navbar'**
  String get themePreviewHeaderNavbarLabel;

  /// No description provided for @themePreviewBackgroundContentAreaLabel.
  ///
  /// In en, this message translates to:
  /// **'Background & content area'**
  String get themePreviewBackgroundContentAreaLabel;

  /// No description provided for @themePreviewInputFillLabel.
  ///
  /// In en, this message translates to:
  /// **'Input fill preview'**
  String get themePreviewInputFillLabel;

  /// No description provided for @themeSelectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get themeSelectedLabel;

  /// No description provided for @themeMutedTextPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Muted text preview'**
  String get themeMutedTextPreviewLabel;

  /// No description provided for @themeTableHeaderPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Table Header Preview'**
  String get themeTableHeaderPreviewLabel;

  /// No description provided for @themeIconAccentPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Icon accent preview'**
  String get themeIconAccentPreviewLabel;

  /// No description provided for @themeOverlayScrimPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Overlay / Scrim Preview'**
  String get themeOverlayScrimPreviewLabel;

  /// No description provided for @themeSectionPrimaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get themeSectionPrimaryLabel;

  /// No description provided for @themeSectionBackgroundLabel.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get themeSectionBackgroundLabel;

  /// No description provided for @themeSectionSurfaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Surface / Card'**
  String get themeSectionSurfaceLabel;

  /// No description provided for @themeSectionBorderLabel.
  ///
  /// In en, this message translates to:
  /// **'Border / Outline'**
  String get themeSectionBorderLabel;

  /// No description provided for @themeSectionMutedTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Muted Text'**
  String get themeSectionMutedTextLabel;

  /// No description provided for @themeSectionActiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Selected / Active'**
  String get themeSectionActiveLabel;

  /// No description provided for @themeSectionInputFillLabel.
  ///
  /// In en, this message translates to:
  /// **'Input Fill'**
  String get themeSectionInputFillLabel;

  /// No description provided for @themeSectionSuccessLabel.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get themeSectionSuccessLabel;

  /// No description provided for @themeSectionWarningLabel.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get themeSectionWarningLabel;

  /// No description provided for @themeSectionErrorLabel.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get themeSectionErrorLabel;

  /// No description provided for @themeSectionTableHeaderLabel.
  ///
  /// In en, this message translates to:
  /// **'Table Header'**
  String get themeSectionTableHeaderLabel;

  /// No description provided for @themeSectionInactiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Disabled / Inactive'**
  String get themeSectionInactiveLabel;

  /// No description provided for @themeSectionIconAccentLabel.
  ///
  /// In en, this message translates to:
  /// **'Icon / Accent'**
  String get themeSectionIconAccentLabel;

  /// No description provided for @themeSectionOverlayLabel.
  ///
  /// In en, this message translates to:
  /// **'Overlay / Scrim'**
  String get themeSectionOverlayLabel;

  /// No description provided for @themeSectionNavigationLabel.
  ///
  /// In en, this message translates to:
  /// **'Footer & Header Navbar'**
  String get themeSectionNavigationLabel;

  /// No description provided for @themeSectionButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Button'**
  String get themeSectionButtonLabel;

  /// No description provided for @goToWebsiteLabel.
  ///
  /// In en, this message translates to:
  /// **'Go to Website'**
  String get goToWebsiteLabel;

  /// No description provided for @logoutLabel.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logoutLabel;

  /// No description provided for @excelLabel.
  ///
  /// In en, this message translates to:
  /// **'Excel'**
  String get excelLabel;

  /// No description provided for @pdfLabel.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get pdfLabel;

  /// No description provided for @refreshLabel.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refreshLabel;

  /// No description provided for @exportOptionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Export options'**
  String get exportOptionsLabel;

  /// No description provided for @reportExcelExportedSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'Excel exported successfully.'**
  String get reportExcelExportedSuccessfullyMessage;

  /// No description provided for @reportExcelExportedToMessage.
  ///
  /// In en, this message translates to:
  /// **'Excel exported to {filePath}.'**
  String reportExcelExportedToMessage(Object filePath);

  /// No description provided for @unableToExportReportToExcelMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to export this report to Excel.'**
  String get unableToExportReportToExcelMessage;

  /// No description provided for @reportPdfExportedSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'PDF exported successfully.'**
  String get reportPdfExportedSuccessfullyMessage;

  /// No description provided for @reportPdfExportedToMessage.
  ///
  /// In en, this message translates to:
  /// **'PDF exported to {filePath}.'**
  String reportPdfExportedToMessage(Object filePath);

  /// No description provided for @unableToExportReportToPdfMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to export this report to PDF.'**
  String get unableToExportReportToPdfMessage;

  /// No description provided for @searchDefaultHintLabel.
  ///
  /// In en, this message translates to:
  /// **'Search by Code, Name, Brand...'**
  String get searchDefaultHintLabel;

  /// No description provided for @noOptionsAvailableLabel.
  ///
  /// In en, this message translates to:
  /// **'No options available.'**
  String get noOptionsAvailableLabel;

  /// No description provided for @optionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get optionsLabel;

  /// No description provided for @nValuesSelectedLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String nValuesSelectedLabel(int count);

  /// No description provided for @selectAllLabel.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get selectAllLabel;

  /// No description provided for @selectValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Select Value'**
  String get selectValueLabel;

  /// No description provided for @sellingPriceListLabel.
  ///
  /// In en, this message translates to:
  /// **'Selling Price List'**
  String get sellingPriceListLabel;

  /// No description provided for @buyingPriceListLabel.
  ///
  /// In en, this message translates to:
  /// **'Buying Price List'**
  String get buyingPriceListLabel;

  /// No description provided for @showItemsWithStockBalanceOnlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Show Items with Stock Balance Only'**
  String get showItemsWithStockBalanceOnlyLabel;

  /// No description provided for @includeExpiredBatchesLabel.
  ///
  /// In en, this message translates to:
  /// **'Include Expired Batches'**
  String get includeExpiredBatchesLabel;

  /// No description provided for @showItemNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Show Item Name'**
  String get showItemNameLabel;

  /// No description provided for @requiredFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'required filter'**
  String get requiredFilterLabel;

  /// No description provided for @noReportDataAvailableYetLabel.
  ///
  /// In en, this message translates to:
  /// **'No report data available yet.'**
  String get noReportDataAvailableYetLabel;

  /// No description provided for @noDataFoundLabel.
  ///
  /// In en, this message translates to:
  /// **'No data found.'**
  String get noDataFoundLabel;

  /// No description provided for @noRowsMatchSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'No rows match your search.'**
  String get noRowsMatchSearchLabel;

  /// No description provided for @unableToLoadThisScreenLabel.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this screen'**
  String get unableToLoadThisScreenLabel;

  /// No description provided for @unableToLoadReportLabel.
  ///
  /// In en, this message translates to:
  /// **'Unable to load report'**
  String get unableToLoadReportLabel;

  /// No description provided for @unableToLoadReportMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to load the report from the server. Please try again.'**
  String get unableToLoadReportMessage;

  /// No description provided for @serverUrlNotConfiguredMessage.
  ///
  /// In en, this message translates to:
  /// **'Server URL is not configured.'**
  String get serverUrlNotConfiguredMessage;

  /// No description provided for @unableToOpenInBrowserMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to open in browser.'**
  String get unableToOpenInBrowserMessage;

  /// No description provided for @posUserInformationTitle.
  ///
  /// In en, this message translates to:
  /// **'User Information'**
  String get posUserInformationTitle;

  /// No description provided for @posSaveInformationLabel.
  ///
  /// In en, this message translates to:
  /// **'Save Information'**
  String get posSaveInformationLabel;

  /// No description provided for @posCheckoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Check Out'**
  String get posCheckoutTitle;

  /// No description provided for @posCheckoutSuccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Successful'**
  String get posCheckoutSuccessTitle;

  /// No description provided for @posCheckoutPrintNowPromptMessage.
  ///
  /// In en, this message translates to:
  /// **'Do you want to print it now?'**
  String get posCheckoutPrintNowPromptMessage;

  /// No description provided for @posReturnInformationTitle.
  ///
  /// In en, this message translates to:
  /// **'Return Information'**
  String get posReturnInformationTitle;

  /// No description provided for @posProcessToPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Proceed to Payment'**
  String get posProcessToPaymentLabel;

  /// No description provided for @posProcessReturnLabel.
  ///
  /// In en, this message translates to:
  /// **'Process Return'**
  String get posProcessReturnLabel;

  /// No description provided for @posAddToCartTitle.
  ///
  /// In en, this message translates to:
  /// **'Add To Cart'**
  String get posAddToCartTitle;

  /// No description provided for @posAddToCartConfirmLabel.
  ///
  /// In en, this message translates to:
  /// **'Add To Cart'**
  String get posAddToCartConfirmLabel;

  /// No description provided for @posBatchAutofillNeedsWarehouseHint.
  ///
  /// In en, this message translates to:
  /// **'Batch auto-fill needs a warehouse. Choose one in User Information or configure a default POS Profile warehouse.'**
  String get posBatchAutofillNeedsWarehouseHint;

  /// No description provided for @posPriceAutofillNeedsPriceListHint.
  ///
  /// In en, this message translates to:
  /// **'Price auto-fill needs a POS Profile selling price list.'**
  String get posPriceAutofillNeedsPriceListHint;

  /// No description provided for @posDecreaseQuantityTooltip.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get posDecreaseQuantityTooltip;

  /// No description provided for @posIncreaseQuantityTooltip.
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get posIncreaseQuantityTooltip;

  /// No description provided for @posSearchItemsHint.
  ///
  /// In en, this message translates to:
  /// **'Search POS items by code, name, barcode...'**
  String get posSearchItemsHint;

  /// No description provided for @posFailedToLoadItemsMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load POS items.'**
  String get posFailedToLoadItemsMessage;

  /// No description provided for @posUnableToLoadItemsLabel.
  ///
  /// In en, this message translates to:
  /// **'Unable to load POS items'**
  String get posUnableToLoadItemsLabel;

  /// No description provided for @posRefreshingItemsLabel.
  ///
  /// In en, this message translates to:
  /// **'Refreshing POS items...'**
  String get posRefreshingItemsLabel;

  /// No description provided for @posNoItemsFoundLabel.
  ///
  /// In en, this message translates to:
  /// **'No POS items found.'**
  String get posNoItemsFoundLabel;

  /// No description provided for @posUpdatingItemsLabel.
  ///
  /// In en, this message translates to:
  /// **'Updating POS items...'**
  String get posUpdatingItemsLabel;

  /// No description provided for @posItemsUpdatedTapToRefreshLabel.
  ///
  /// In en, this message translates to:
  /// **'POS items updated. Tap to refresh.'**
  String get posItemsUpdatedTapToRefreshLabel;

  /// No description provided for @posReturnModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Return Mode'**
  String get posReturnModeLabel;

  /// No description provided for @posReturnCartTitle.
  ///
  /// In en, this message translates to:
  /// **'Return Cart'**
  String get posReturnCartTitle;

  /// No description provided for @posReturnCartEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Return cart is empty. Go back to Sales Invoice and start the return again.'**
  String get posReturnCartEmptyMessage;

  /// No description provided for @posCartEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Cart is empty. Add items from POS.'**
  String get posCartEmptyMessage;

  /// No description provided for @posOpenReturnCartLabel.
  ///
  /// In en, this message translates to:
  /// **'Open Return Cart'**
  String get posOpenReturnCartLabel;

  /// No description provided for @posReturnModeOnlyAllowsItemsMessage.
  ///
  /// In en, this message translates to:
  /// **'Return mode only allows items from the selected Sales Invoice. Review the return cart to adjust quantities.'**
  String get posReturnModeOnlyAllowsItemsMessage;

  /// No description provided for @posUnableToLoadSalesInvoiceForReturnMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to load sales invoice for return.'**
  String get posUnableToLoadSalesInvoiceForReturnMessage;

  /// No description provided for @posReturnNotAllowedCreditNoteIssuedMessage.
  ///
  /// In en, this message translates to:
  /// **'Return is not allowed for this Sales Invoice because a credit note has already been issued.'**
  String get posReturnNotAllowedCreditNoteIssuedMessage;

  /// No description provided for @posNoReturnableItemsMessage.
  ///
  /// In en, this message translates to:
  /// **'This Sales Invoice has no returnable items.'**
  String get posNoReturnableItemsMessage;

  /// No description provided for @posLoadingReturnCartLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading return cart...'**
  String get posLoadingReturnCartLabel;

  /// No description provided for @posDraftInvoiceWaitingSubmitMessage.
  ///
  /// In en, this message translates to:
  /// **'Draft invoice is waiting to submit.'**
  String get posDraftInvoiceWaitingSubmitMessage;

  /// No description provided for @posRetrySubmitLabel.
  ///
  /// In en, this message translates to:
  /// **'Retry Submit'**
  String get posRetrySubmitLabel;

  /// No description provided for @posCancelReturnLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel Return'**
  String get posCancelReturnLabel;

  /// No description provided for @posNoDraftInvoiceFoundToRetryMessage.
  ///
  /// In en, this message translates to:
  /// **'No draft invoice found to retry.'**
  String get posNoDraftInvoiceFoundToRetryMessage;

  /// No description provided for @posSubmitFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Submit failed.'**
  String get posSubmitFailedMessage;

  /// No description provided for @posInvoiceSubmitDidNotFinishMessage.
  ///
  /// In en, this message translates to:
  /// **'Invoice submit did not finish.'**
  String get posInvoiceSubmitDidNotFinishMessage;

  /// No description provided for @posRefundTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Refund Total'**
  String get posRefundTotalLabel;

  /// No description provided for @posPayMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Pay Method *'**
  String get posPayMethodLabel;

  /// No description provided for @posRefundMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Refund Method *'**
  String get posRefundMethodLabel;

  /// No description provided for @loadingPaymentMethodsLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading payment methods...'**
  String get loadingPaymentMethodsLabel;

  /// No description provided for @posConfirmPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm Payment'**
  String get posConfirmPaymentLabel;

  /// No description provided for @posConfirmReturnLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm Return'**
  String get posConfirmReturnLabel;

  /// No description provided for @posCartEmptyAddItemsBeforeConfirmingPaymentMessage.
  ///
  /// In en, this message translates to:
  /// **'Cart is empty. Add items before confirming payment.'**
  String get posCartEmptyAddItemsBeforeConfirmingPaymentMessage;

  /// No description provided for @posSelectPayMethodBeforeConfirmingPaymentMessage.
  ///
  /// In en, this message translates to:
  /// **'Select a pay method before confirming payment.'**
  String get posSelectPayMethodBeforeConfirmingPaymentMessage;

  /// No description provided for @posUnableToContinueCheckoutMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to continue checkout.'**
  String get posUnableToContinueCheckoutMessage;

  /// No description provided for @posCheckoutFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Checkout failed.'**
  String get posCheckoutFailedMessage;

  /// No description provided for @posSalesInvoiceCreatedDraftSubmitFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales invoice was created as draft, but submit failed.'**
  String get posSalesInvoiceCreatedDraftSubmitFailedMessage;

  /// No description provided for @saleOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales Order'**
  String get saleOrderTitle;

  /// No description provided for @saleOrderSearchItemsHint.
  ///
  /// In en, this message translates to:
  /// **'Search sales order items by code, name, brand...'**
  String get saleOrderSearchItemsHint;

  /// No description provided for @saleOrderFailedToLoadItemsMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load sales order items.'**
  String get saleOrderFailedToLoadItemsMessage;

  /// No description provided for @saleOrderUnableToLoadItemsLabel.
  ///
  /// In en, this message translates to:
  /// **'Unable to load sales order items'**
  String get saleOrderUnableToLoadItemsLabel;

  /// No description provided for @saleOrderRefreshingItemsLabel.
  ///
  /// In en, this message translates to:
  /// **'Refreshing sales order items...'**
  String get saleOrderRefreshingItemsLabel;

  /// No description provided for @saleOrderNoItemsFoundLabel.
  ///
  /// In en, this message translates to:
  /// **'No sales order items found.'**
  String get saleOrderNoItemsFoundLabel;

  /// No description provided for @saleOrderInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales Order Info'**
  String get saleOrderInfoTitle;

  /// No description provided for @saleOrderSaveInfoLabel.
  ///
  /// In en, this message translates to:
  /// **'Save Info'**
  String get saleOrderSaveInfoLabel;

  /// No description provided for @saleOrderCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Sales Order'**
  String get saleOrderCreateTitle;

  /// No description provided for @saleOrderChooseFinishMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose how you want to finish this order.'**
  String get saleOrderChooseFinishMessage;

  /// No description provided for @saleOrderCreateDraftLabel.
  ///
  /// In en, this message translates to:
  /// **'Create Draft'**
  String get saleOrderCreateDraftLabel;

  /// No description provided for @saleOrderCreateAndSubmitLabel.
  ///
  /// In en, this message translates to:
  /// **'Create & Submit'**
  String get saleOrderCreateAndSubmitLabel;

  /// No description provided for @saleOrderCartEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Cart is empty. Add items from Sales Order.'**
  String get saleOrderCartEmptyMessage;

  /// No description provided for @saleOrderAddAtLeastOneItemBeforeCreateMessage.
  ///
  /// In en, this message translates to:
  /// **'Add at least one item before creating Sales Order.'**
  String get saleOrderAddAtLeastOneItemBeforeCreateMessage;

  /// No description provided for @saleOrderDefaultPosProfileRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Default POS Profile company and currency are required.'**
  String get saleOrderDefaultPosProfileRequiredMessage;

  /// No description provided for @saleOrderCreateLabel.
  ///
  /// In en, this message translates to:
  /// **'Create Sales Order'**
  String get saleOrderCreateLabel;

  /// No description provided for @saleOrderCartTitle.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get saleOrderCartTitle;

  /// No description provided for @saleOrderClearCartLabel.
  ///
  /// In en, this message translates to:
  /// **'Clear Cart'**
  String get saleOrderClearCartLabel;

  /// No description provided for @saleOrdersFailedToLoadMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load sale orders.'**
  String get saleOrdersFailedToLoadMessage;

  /// No description provided for @saleOrdersEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No sale orders found. Tap Add to create your first order.'**
  String get saleOrdersEmptyMessage;

  /// No description provided for @saleOrderSubmitTitle.
  ///
  /// In en, this message translates to:
  /// **'Submit Sales Order'**
  String get saleOrderSubmitTitle;

  /// No description provided for @saleOrderCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel Sales Order'**
  String get saleOrderCancelTitle;

  /// No description provided for @saleOrderDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Sales Order'**
  String get saleOrderDeleteTitle;

  /// No description provided for @viewLabel.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get viewLabel;

  /// No description provided for @editLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editLabel;

  /// No description provided for @returnLabel.
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get returnLabel;

  /// No description provided for @paymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentLabel;

  /// No description provided for @printLabel.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get printLabel;

  /// No description provided for @amendLabel.
  ///
  /// In en, this message translates to:
  /// **'Amend'**
  String get amendLabel;

  /// No description provided for @draftLabel.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draftLabel;

  /// No description provided for @itemsLabel.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get itemsLabel;

  /// No description provided for @commercialDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Commercial Details'**
  String get commercialDetailsLabel;

  /// No description provided for @auditTrailLabel.
  ///
  /// In en, this message translates to:
  /// **'Audit Trail'**
  String get auditTrailLabel;

  /// No description provided for @invoiceInformationLabel.
  ///
  /// In en, this message translates to:
  /// **'Invoice Information'**
  String get invoiceInformationLabel;

  /// No description provided for @paymentSummaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment & Summary'**
  String get paymentSummaryLabel;

  /// No description provided for @returnDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Return Details'**
  String get returnDetailsLabel;

  /// No description provided for @seriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get seriesLabel;

  /// No description provided for @nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nameLabel;

  /// No description provided for @currencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currencyLabel;

  /// No description provided for @dueDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Due Date'**
  String get dueDateLabel;

  /// No description provided for @sourceWarehouseLabel.
  ///
  /// In en, this message translates to:
  /// **'Source Warehouse'**
  String get sourceWarehouseLabel;

  /// No description provided for @targetWarehouseLabel.
  ///
  /// In en, this message translates to:
  /// **'Target Warehouse'**
  String get targetWarehouseLabel;

  /// No description provided for @includePosPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Include POS Payment'**
  String get includePosPaymentLabel;

  /// No description provided for @returnCreditNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Return (Credit Note)'**
  String get returnCreditNoteLabel;

  /// No description provided for @returnAgainstLabel.
  ///
  /// In en, this message translates to:
  /// **'Return Against'**
  String get returnAgainstLabel;

  /// No description provided for @paymentAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment Amount'**
  String get paymentAmountLabel;

  /// No description provided for @outstandingAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Outstanding Amount'**
  String get outstandingAmountLabel;

  /// No description provided for @amendedFromLabel.
  ///
  /// In en, this message translates to:
  /// **'Amended From'**
  String get amendedFromLabel;

  /// No description provided for @creationLabel.
  ///
  /// In en, this message translates to:
  /// **'Creation'**
  String get creationLabel;

  /// No description provided for @modifiedLabel.
  ///
  /// In en, this message translates to:
  /// **'Modified'**
  String get modifiedLabel;

  /// No description provided for @grandTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Grand Total'**
  String get grandTotalLabel;

  /// No description provided for @entryDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Entry Date'**
  String get entryDateLabel;

  /// No description provided for @remarkLabel.
  ///
  /// In en, this message translates to:
  /// **'Remark'**
  String get remarkLabel;

  /// No description provided for @collectPaymentNowLabel.
  ///
  /// In en, this message translates to:
  /// **'Collect Payment Now'**
  String get collectPaymentNowLabel;

  /// No description provided for @postingDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Posting Date'**
  String get postingDateLabel;

  /// No description provided for @searchCurrencyHint.
  ///
  /// In en, this message translates to:
  /// **'Search currency'**
  String get searchCurrencyHint;

  /// No description provided for @searchItemHint.
  ///
  /// In en, this message translates to:
  /// **'Search item'**
  String get searchItemHint;

  /// No description provided for @searchSourceWarehouseHint.
  ///
  /// In en, this message translates to:
  /// **'Search source warehouse'**
  String get searchSourceWarehouseHint;

  /// No description provided for @searchTargetWarehouseHint.
  ///
  /// In en, this message translates to:
  /// **'Search target warehouse'**
  String get searchTargetWarehouseHint;

  /// No description provided for @searchCashBankAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Search cash/bank account'**
  String get searchCashBankAccountHint;

  /// No description provided for @removeLineTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove line'**
  String get removeLineTooltip;

  /// No description provided for @scanBarcodeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get scanBarcodeTooltip;

  /// No description provided for @addLineLabel.
  ///
  /// In en, this message translates to:
  /// **'Add Line'**
  String get addLineLabel;

  /// No description provided for @selectItemFirstHint.
  ///
  /// In en, this message translates to:
  /// **'Select item first'**
  String get selectItemFirstHint;

  /// No description provided for @autoFilledFromOriginalSalesInvoiceHint.
  ///
  /// In en, this message translates to:
  /// **'Auto-filled from original sales invoice'**
  String get autoFilledFromOriginalSalesInvoiceHint;

  /// No description provided for @cashBankAccountRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Cash/Bank Account is required.'**
  String get cashBankAccountRequiredMessage;

  /// No description provided for @loadingCashBankAccountsLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading cash/bank accounts...'**
  String get loadingCashBankAccountsLabel;

  /// No description provided for @noPaymentMethodsAvailableLabel.
  ///
  /// In en, this message translates to:
  /// **'No payment methods available.'**
  String get noPaymentMethodsAvailableLabel;

  /// No description provided for @confirmPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm Payment'**
  String get confirmPaymentLabel;

  /// No description provided for @paymentDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment Date'**
  String get paymentDateLabel;

  /// No description provided for @paidAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid Amount'**
  String get paidAmountLabel;

  /// No description provided for @outstandingLabel.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get outstandingLabel;

  /// No description provided for @salesInvoiceDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales Invoice Detail'**
  String get salesInvoiceDetailTitle;

  /// No description provided for @salesInvoiceEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Sales Invoice'**
  String get salesInvoiceEditTitle;

  /// No description provided for @salesInvoiceAmendTitle.
  ///
  /// In en, this message translates to:
  /// **'Amend Sales Invoice'**
  String get salesInvoiceAmendTitle;

  /// No description provided for @salesInvoiceReturnTitle.
  ///
  /// In en, this message translates to:
  /// **'Return Sales Invoice'**
  String get salesInvoiceReturnTitle;

  /// No description provided for @salesInvoiceCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Sales Invoice'**
  String get salesInvoiceCreateTitle;

  /// No description provided for @salesInvoiceItemsSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Invoice lines shown with quantity and item price.'**
  String get salesInvoiceItemsSectionSubtitle;

  /// No description provided for @salesInvoiceCommercialDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Core invoice information used for sales and settlement.'**
  String get salesInvoiceCommercialDetailsSubtitle;

  /// No description provided for @salesInvoiceAuditTrailSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Creation and last modified timestamps from ERPNext.'**
  String get salesInvoiceAuditTrailSubtitle;

  /// No description provided for @salesInvoicePrintActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Print Sales Invoice'**
  String get salesInvoicePrintActionLabel;

  /// No description provided for @salesInvoiceSubmitActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Submit Sales Invoice'**
  String get salesInvoiceSubmitActionLabel;

  /// No description provided for @salesInvoiceCancelActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel Sales Invoice'**
  String get salesInvoiceCancelActionLabel;

  /// No description provided for @salesInvoiceDeleteActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete Sales Invoice'**
  String get salesInvoiceDeleteActionLabel;

  /// No description provided for @salesInvoiceCreateReturnActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Create Return Invoice'**
  String get salesInvoiceCreateReturnActionLabel;

  /// No description provided for @salesInvoiceAmendActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Amend Sales Invoice'**
  String get salesInvoiceAmendActionLabel;

  /// No description provided for @salesInvoicesFailedToLoadMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load sales invoices.'**
  String get salesInvoicesFailedToLoadMessage;

  /// No description provided for @salesInvoicesEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No sales invoices found. Tap Add to create your first invoice.'**
  String get salesInvoicesEmptyMessage;

  /// No description provided for @salesInvoiceDeleteRequiresCancelMessage.
  ///
  /// In en, this message translates to:
  /// **'Submitted sales invoices must be cancelled before deletion.'**
  String get salesInvoiceDeleteRequiresCancelMessage;

  /// No description provided for @salesInvoiceDeletedSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales invoice deleted.'**
  String get salesInvoiceDeletedSuccessfullyMessage;

  /// No description provided for @salesInvoiceSubmittedSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales invoice submitted.'**
  String get salesInvoiceSubmittedSuccessfullyMessage;

  /// No description provided for @salesInvoiceCancelledSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales invoice cancelled. You can amend or delete it now.'**
  String get salesInvoiceCancelledSuccessfullyMessage;

  /// No description provided for @salesInvoiceSavedDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales invoice saved as draft.'**
  String get salesInvoiceSavedDraftMessage;

  /// No description provided for @salesInvoiceAmendedSavedDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'Amended sales invoice created and saved as draft.'**
  String get salesInvoiceAmendedSavedDraftMessage;

  /// No description provided for @salesInvoiceReturnSavedDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'Return sales invoice created and saved as draft.'**
  String get salesInvoiceReturnSavedDraftMessage;

  /// No description provided for @salesInvoiceCreatedSavedDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales invoice created and saved as draft.'**
  String get salesInvoiceCreatedSavedDraftMessage;

  /// No description provided for @salesInvoiceOnlyDraftEditableMessage.
  ///
  /// In en, this message translates to:
  /// **'Only draft sales invoices can be edited. Cancelled invoices must be amended to continue.'**
  String get salesInvoiceOnlyDraftEditableMessage;

  /// No description provided for @salesInvoiceReadOnlyPermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'You have read-only permission for Sales Invoice.'**
  String get salesInvoiceReadOnlyPermissionMessage;

  /// No description provided for @salesInvoiceNoAmendPermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to amend sales invoices.'**
  String get salesInvoiceNoAmendPermissionMessage;

  /// No description provided for @salesInvoiceReturnNotAllowedCreditNoteIssuedMessage.
  ///
  /// In en, this message translates to:
  /// **'Return is not allowed for this Sales Invoice because a credit note has already been issued.'**
  String get salesInvoiceReturnNotAllowedCreditNoteIssuedMessage;

  /// No description provided for @salesInvoiceNoReturnPermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to create return sales invoices.'**
  String get salesInvoiceNoReturnPermissionMessage;

  /// No description provided for @salesInvoiceNoCreatePermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to create sales invoices.'**
  String get salesInvoiceNoCreatePermissionMessage;

  /// No description provided for @salesInvoiceUnavailableForPaymentMessage.
  ///
  /// In en, this message translates to:
  /// **'This sales invoice is not available for payment.'**
  String get salesInvoiceUnavailableForPaymentMessage;

  /// No description provided for @salesInvoiceUnableToRecordPaymentMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to record payment.'**
  String get salesInvoiceUnableToRecordPaymentMessage;

  /// No description provided for @salesInvoiceRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales Invoice is required.'**
  String get salesInvoiceRequiredMessage;

  /// No description provided for @paymentDateRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Payment date is required.'**
  String get paymentDateRequiredMessage;

  /// No description provided for @paidAmountMustBeGreaterThanZeroMessage.
  ///
  /// In en, this message translates to:
  /// **'Paid amount must be greater than zero.'**
  String get paidAmountMustBeGreaterThanZeroMessage;

  /// No description provided for @paymentEntryMissingDocumentNameMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext created Payment Entry without returning a document name.'**
  String get paymentEntryMissingDocumentNameMessage;

  /// No description provided for @paymentEntryDidNotReachSubmittedMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext created the Payment Entry but it did not reach Submitted status.'**
  String get paymentEntryDidNotReachSubmittedMessage;

  /// No description provided for @salesInvoicePaymentFallbackFailureMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext could not record payment for this Sales Invoice. Please review the payment method, cash/bank account, and receivable setup.'**
  String get salesInvoicePaymentFallbackFailureMessage;

  /// No description provided for @salesInvoicePaymentRejectedMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext rejected Sales Invoice. Please check currency, item price/rate, POS payment details, receivable account, and tax/company setup.'**
  String get salesInvoicePaymentRejectedMessage;

  /// No description provided for @salesInvoiceDeleteConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete {invoiceId}?'**
  String salesInvoiceDeleteConfirmationMessage(String invoiceId);

  /// No description provided for @salesInvoiceSubmitConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'Submit {invoiceId}?'**
  String salesInvoiceSubmitConfirmationMessage(String invoiceId);

  /// No description provided for @salesInvoiceCancelConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'Cancel {invoiceId}?'**
  String salesInvoiceCancelConfirmationMessage(String invoiceId);

  /// No description provided for @salesInvoiceNoItemFoundForBarcodeMessage.
  ///
  /// In en, this message translates to:
  /// **'No item found for barcode {code}.'**
  String salesInvoiceNoItemFoundForBarcodeMessage(String code);

  /// No description provided for @salesInvoiceItemRequiredInLineMessage.
  ///
  /// In en, this message translates to:
  /// **'Item is required in line {lineNumber}.'**
  String salesInvoiceItemRequiredInLineMessage(int lineNumber);

  /// No description provided for @salesInvoiceQtyNotZeroInLineMessage.
  ///
  /// In en, this message translates to:
  /// **'Qty must not be 0 in line {lineNumber}.'**
  String salesInvoiceQtyNotZeroInLineMessage(int lineNumber);

  /// No description provided for @salesInvoiceQtyGreaterThanZeroInLineMessage.
  ///
  /// In en, this message translates to:
  /// **'Qty must be greater than 0 in line {lineNumber}.'**
  String salesInvoiceQtyGreaterThanZeroInLineMessage(int lineNumber);

  /// No description provided for @salesInvoiceReturnQtyNegativeInLineMessage.
  ///
  /// In en, this message translates to:
  /// **'Return qty must be negative in line {lineNumber}.'**
  String salesInvoiceReturnQtyNegativeInLineMessage(int lineNumber);

  /// No description provided for @salesInvoiceItemPriceValidInLineMessage.
  ///
  /// In en, this message translates to:
  /// **'Item Price must be valid in line {lineNumber}.'**
  String salesInvoiceItemPriceValidInLineMessage(int lineNumber);

  /// No description provided for @salesInvoiceUomRequiredInLineMessage.
  ///
  /// In en, this message translates to:
  /// **'UOM is required in line {lineNumber}.'**
  String salesInvoiceUomRequiredInLineMessage(int lineNumber);

  /// No description provided for @salesInvoiceBatchRequiredInLineMessage.
  ///
  /// In en, this message translates to:
  /// **'Batch No is required in line {lineNumber}.'**
  String salesInvoiceBatchRequiredInLineMessage(int lineNumber);

  /// No description provided for @salesInvoiceExpiryValidInLineMessage.
  ///
  /// In en, this message translates to:
  /// **'Expiry Date must be valid in line {lineNumber}.'**
  String salesInvoiceExpiryValidInLineMessage(int lineNumber);

  /// No description provided for @salesInvoiceAtLeastOneLineRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'At least one item line is required.'**
  String get salesInvoiceAtLeastOneLineRequiredMessage;

  /// No description provided for @salesInvoiceSourceWarehouseRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Source Warehouse is required.'**
  String get salesInvoiceSourceWarehouseRequiredMessage;

  /// No description provided for @salesInvoiceTargetWarehouseRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Target Warehouse is required.'**
  String get salesInvoiceTargetWarehouseRequiredMessage;

  /// No description provided for @salesInvoiceReturnAgainstRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Return Against invoice is required.'**
  String get salesInvoiceReturnAgainstRequiredMessage;

  /// No description provided for @salesInvoiceModeOfPaymentRequiredForPosMessage.
  ///
  /// In en, this message translates to:
  /// **'Mode of Payment is required for POS invoices.'**
  String get salesInvoiceModeOfPaymentRequiredForPosMessage;

  /// No description provided for @salesInvoicePosPaymentAmountGreaterThanZeroMessage.
  ///
  /// In en, this message translates to:
  /// **'Payment Amount must be greater than 0 for POS invoices.'**
  String get salesInvoicePosPaymentAmountGreaterThanZeroMessage;

  /// No description provided for @salesInvoicePosReturnPaymentAmountNotZeroMessage.
  ///
  /// In en, this message translates to:
  /// **'Payment Amount must not be 0 for POS return invoices.'**
  String get salesInvoicePosReturnPaymentAmountNotZeroMessage;

  /// No description provided for @salesInvoiceLineLabel.
  ///
  /// In en, this message translates to:
  /// **'Line {lineNumber}'**
  String salesInvoiceLineLabel(int lineNumber);

  /// No description provided for @salesInvoicePaymentRecordedSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded successfully.'**
  String get salesInvoicePaymentRecordedSuccessfullyMessage;

  /// No description provided for @salesInvoicePaymentEntryRecordedSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'Payment {paymentEntryId} recorded successfully.'**
  String salesInvoicePaymentEntryRecordedSuccessfullyMessage(
    String paymentEntryId,
  );

  /// No description provided for @keepSubmittedLabel.
  ///
  /// In en, this message translates to:
  /// **'Keep Submitted'**
  String get keepSubmittedLabel;

  /// No description provided for @keepDraftLabel.
  ///
  /// In en, this message translates to:
  /// **'Keep Draft'**
  String get keepDraftLabel;

  /// No description provided for @cancelEntryLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel Entry'**
  String get cancelEntryLabel;

  /// No description provided for @cancelInvoiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel Invoice'**
  String get cancelInvoiceLabel;

  /// No description provided for @sortItemNameAscLabel.
  ///
  /// In en, this message translates to:
  /// **'Item Name A-Z'**
  String get sortItemNameAscLabel;

  /// No description provided for @sortItemNameDescLabel.
  ///
  /// In en, this message translates to:
  /// **'Item Name Z-A'**
  String get sortItemNameDescLabel;

  /// No description provided for @sortPriceLowHighLabel.
  ///
  /// In en, this message translates to:
  /// **'Price Low-High'**
  String get sortPriceLowHighLabel;

  /// No description provided for @sortPriceHighLowLabel.
  ///
  /// In en, this message translates to:
  /// **'Price High-Low'**
  String get sortPriceHighLowLabel;

  /// No description provided for @sortQtyHighLowLabel.
  ///
  /// In en, this message translates to:
  /// **'Qty High-Low'**
  String get sortQtyHighLowLabel;

  /// No description provided for @pleaseSelect.
  ///
  /// In en, this message translates to:
  /// **'Please select {label}.'**
  String pleaseSelect(String label);

  /// No description provided for @searchIn.
  ///
  /// In en, this message translates to:
  /// **'Search in {target}'**
  String searchIn(String target);

  /// No description provided for @searchingPosItemsFor.
  ///
  /// In en, this message translates to:
  /// **'Searching POS items for \"{query}\"...'**
  String searchingPosItemsFor(String query);

  /// No description provided for @noPosItemsMatched.
  ///
  /// In en, this message translates to:
  /// **'No POS items matched \"{query}\".'**
  String noPosItemsMatched(String query);

  /// No description provided for @posUnavailableSelectedWarehouseMessage.
  ///
  /// In en, this message translates to:
  /// **'{item} exists, but it is not available in the selected warehouse.'**
  String posUnavailableSelectedWarehouseMessage(String item);

  /// No description provided for @posUnavailableWarehouseNamedMessage.
  ///
  /// In en, this message translates to:
  /// **'{item} exists, but it is not available in {warehouse}.'**
  String posUnavailableWarehouseNamedMessage(String item, String warehouse);

  /// No description provided for @posNoItemFoundForCodeMessage.
  ///
  /// In en, this message translates to:
  /// **'No POS item found for barcode or item code \"{code}\".'**
  String posNoItemFoundForCodeMessage(String code);

  /// No description provided for @posUnableToLoadScannedItemMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to load the scanned item.'**
  String get posUnableToLoadScannedItemMessage;

  /// No description provided for @posReturnLoadedFromInvoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Return loaded from {invoiceId}. Review the cart and confirm the return.'**
  String posReturnLoadedFromInvoiceMessage(String invoiceId);

  /// No description provided for @posRemovedFromCartMessage.
  ///
  /// In en, this message translates to:
  /// **'{itemName} removed from cart.'**
  String posRemovedFromCartMessage(String itemName);

  /// No description provided for @posInCartLabel.
  ///
  /// In en, this message translates to:
  /// **'In cart: {qty}'**
  String posInCartLabel(String qty);

  /// No description provided for @searchingSaleOrderItemsFor.
  ///
  /// In en, this message translates to:
  /// **'Searching sale order items for \"{query}\"...'**
  String searchingSaleOrderItemsFor(String query);

  /// No description provided for @noSaleOrderItemsMatched.
  ///
  /// In en, this message translates to:
  /// **'No sales order items matched \"{query}\".'**
  String noSaleOrderItemsMatched(String query);

  /// No description provided for @saleOrderUnavailableCurrentItemCatalogMessage.
  ///
  /// In en, this message translates to:
  /// **'{item} exists, but it is not available in the current item catalog.'**
  String saleOrderUnavailableCurrentItemCatalogMessage(String item);

  /// No description provided for @saleOrderNoItemFoundForCodeMessage.
  ///
  /// In en, this message translates to:
  /// **'No sales order item found for barcode or item code \"{code}\".'**
  String saleOrderNoItemFoundForCodeMessage(String code);

  /// No description provided for @saleOrderUnableToLoadScannedItemMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to load the scanned item.'**
  String get saleOrderUnableToLoadScannedItemMessage;

  /// No description provided for @saleOrderAddedMessage.
  ///
  /// In en, this message translates to:
  /// **'{itemName} added to sales order.'**
  String saleOrderAddedMessage(String itemName);

  /// No description provided for @saleOrderSubmittedSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales Order {orderId} submitted successfully.'**
  String saleOrderSubmittedSuccessfullyMessage(String orderId);

  /// No description provided for @saleOrderCreatedDraftSubmitFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales Order {orderId} was created as draft, but submit failed. {reason}'**
  String saleOrderCreatedDraftSubmitFailedMessage(
    String orderId,
    String reason,
  );

  /// No description provided for @saleOrderCreatedAsDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales Order {orderId} created as draft.'**
  String saleOrderCreatedAsDraftMessage(String orderId);

  /// No description provided for @saleOrderRemovedFromCartMessage.
  ///
  /// In en, this message translates to:
  /// **'{itemName} removed from cart.'**
  String saleOrderRemovedFromCartMessage(String itemName);

  /// No description provided for @saleOrderSubmitConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'Submit sales order {orderId}? This will lock the order for further changes.'**
  String saleOrderSubmitConfirmationMessage(String orderId);

  /// No description provided for @saleOrderCancelConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'Cancel sales order {orderId}? This action should be used only when the order must be voided.'**
  String saleOrderCancelConfirmationMessage(String orderId);

  /// No description provided for @saleOrderDeleteConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete sales order {orderId}? This cannot be undone.'**
  String saleOrderDeleteConfirmationMessage(String orderId);

  /// No description provided for @saleOrderCancelledSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales Order {orderId} cancelled successfully.'**
  String saleOrderCancelledSuccessfullyMessage(String orderId);

  /// No description provided for @saleOrderDeletedSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales Order {orderId} deleted successfully.'**
  String saleOrderDeletedSuccessfullyMessage(String orderId);

  /// No description provided for @idLabel.
  ///
  /// In en, this message translates to:
  /// **'ID'**
  String get idLabel;

  /// No description provided for @codeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get codeLabel;

  /// No description provided for @groupLabel.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get groupLabel;

  /// No description provided for @leafLabel.
  ///
  /// In en, this message translates to:
  /// **'Leaf'**
  String get leafLabel;

  /// No description provided for @typeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get typeLabel;

  /// No description provided for @parentLabel.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get parentLabel;

  /// No description provided for @descriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get descriptionLabel;

  /// No description provided for @actionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actionsLabel;

  /// No description provided for @individualLabel.
  ///
  /// In en, this message translates to:
  /// **'Individual'**
  String get individualLabel;

  /// No description provided for @customersLabel.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customersLabel;

  /// No description provided for @warehousesLabel.
  ///
  /// In en, this message translates to:
  /// **'Warehouses'**
  String get warehousesLabel;

  /// No description provided for @suppliersLabel.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get suppliersLabel;

  /// No description provided for @brandsLabel.
  ///
  /// In en, this message translates to:
  /// **'Brands'**
  String get brandsLabel;

  /// No description provided for @itemGroupsLabel.
  ///
  /// In en, this message translates to:
  /// **'Item Groups'**
  String get itemGroupsLabel;

  /// No description provided for @itemPricesLabel.
  ///
  /// In en, this message translates to:
  /// **'Item Prices'**
  String get itemPricesLabel;

  /// No description provided for @customerNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer Name'**
  String get customerNameLabel;

  /// No description provided for @customerTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer Type'**
  String get customerTypeLabel;

  /// No description provided for @customerGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer Group'**
  String get customerGroupLabel;

  /// No description provided for @defaultPriceListLabel.
  ///
  /// In en, this message translates to:
  /// **'Default Price List'**
  String get defaultPriceListLabel;

  /// No description provided for @warehouseNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Warehouse Name'**
  String get warehouseNameLabel;

  /// No description provided for @parentWarehouseLabel.
  ///
  /// In en, this message translates to:
  /// **'Parent Warehouse'**
  String get parentWarehouseLabel;

  /// No description provided for @supplierNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Supplier Name'**
  String get supplierNameLabel;

  /// No description provided for @supplierGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Supplier Group'**
  String get supplierGroupLabel;

  /// No description provided for @brandNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Brand Name'**
  String get brandNameLabel;

  /// No description provided for @itemGroupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Item Group Name'**
  String get itemGroupNameLabel;

  /// No description provided for @parentItemGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Parent Item Group'**
  String get parentItemGroupLabel;

  /// No description provided for @itemCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Item Code'**
  String get itemCodeLabel;

  /// No description provided for @warehouseTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Warehouse Type'**
  String get warehouseTypeLabel;

  /// No description provided for @totalQtyLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Qty'**
  String get totalQtyLabel;

  /// No description provided for @voucherTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Voucher Type'**
  String get voucherTypeLabel;

  /// No description provided for @voucherNoLabel.
  ///
  /// In en, this message translates to:
  /// **'Voucher No'**
  String get voucherNoLabel;

  /// No description provided for @debitLabel.
  ///
  /// In en, this message translates to:
  /// **'Debit'**
  String get debitLabel;

  /// No description provided for @creditLabel.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get creditLabel;

  /// No description provided for @balanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balanceLabel;

  /// No description provided for @againstAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Against Account'**
  String get againstAccountLabel;

  /// No description provided for @columnNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Column {number}'**
  String columnNumberLabel(int number);

  /// No description provided for @validFromLabel.
  ///
  /// In en, this message translates to:
  /// **'Valid From'**
  String get validFromLabel;

  /// No description provided for @rateLabel.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get rateLabel;

  /// No description provided for @isGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Is Group'**
  String get isGroupLabel;

  /// No description provided for @enabledLabel.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get enabledLabel;

  /// No description provided for @disabledLabel.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabledLabel;

  /// No description provided for @noParentLabel.
  ///
  /// In en, this message translates to:
  /// **'No parent'**
  String get noParentLabel;

  /// No description provided for @containerLabel.
  ///
  /// In en, this message translates to:
  /// **'Container'**
  String get containerLabel;

  /// No description provided for @stockEntryLabel.
  ///
  /// In en, this message translates to:
  /// **'Stock entry'**
  String get stockEntryLabel;

  /// No description provided for @nestedGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Nested group'**
  String get nestedGroupLabel;

  /// No description provided for @assignableLabel.
  ///
  /// In en, this message translates to:
  /// **'Assignable'**
  String get assignableLabel;

  /// No description provided for @searchCustomersHint.
  ///
  /// In en, this message translates to:
  /// **'Enter customer name, code, group...'**
  String get searchCustomersHint;

  /// No description provided for @searchWarehousesHint.
  ///
  /// In en, this message translates to:
  /// **'Search by warehouse name, company, or parent...'**
  String get searchWarehousesHint;

  /// No description provided for @searchSuppliersHint.
  ///
  /// In en, this message translates to:
  /// **'Search by supplier code, name, or group...'**
  String get searchSuppliersHint;

  /// No description provided for @searchBrandsHint.
  ///
  /// In en, this message translates to:
  /// **'Search by brand name or description...'**
  String get searchBrandsHint;

  /// No description provided for @searchItemGroupsHint.
  ///
  /// In en, this message translates to:
  /// **'Search by item group name or parent...'**
  String get searchItemGroupsHint;

  /// No description provided for @searchItemPricesHint.
  ///
  /// In en, this message translates to:
  /// **'Search by item code, name, or price list...'**
  String get searchItemPricesHint;

  /// No description provided for @selectItemLabel.
  ///
  /// In en, this message translates to:
  /// **'Select item'**
  String get selectItemLabel;

  /// No description provided for @readFromItemHintLabel.
  ///
  /// In en, this message translates to:
  /// **'Read from item'**
  String get readFromItemHintLabel;

  /// No description provided for @createTitle.
  ///
  /// In en, this message translates to:
  /// **'Create {entity}'**
  String createTitle(String entity);

  /// No description provided for @editTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit {entity}'**
  String editTitle(String entity);

  /// No description provided for @detailTitle.
  ///
  /// In en, this message translates to:
  /// **'{entity} Detail'**
  String detailTitle(String entity);

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {entity}'**
  String deleteTitle(String entity);

  /// No description provided for @deleteConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete {target}?'**
  String deleteConfirmationMessage(String target);

  /// No description provided for @createdSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'{entity} created.'**
  String createdSuccessfullyMessage(String entity);

  /// No description provided for @updatedSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'{entity} updated.'**
  String updatedSuccessfullyMessage(String entity);

  /// No description provided for @deletedSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'{entity} deleted.'**
  String deletedSuccessfullyMessage(String entity);

  /// No description provided for @searchPurchaseInvoicesHint.
  ///
  /// In en, this message translates to:
  /// **'Search by supplier, company, or status...'**
  String get searchPurchaseInvoicesHint;

  /// No description provided for @searchStockBalancesHint.
  ///
  /// In en, this message translates to:
  /// **'Search by Item Code, Item Name, Barcode, Warehouse'**
  String get searchStockBalancesHint;

  /// No description provided for @stockTakingSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Scan or type an item code'**
  String get stockTakingSearchHint;

  /// No description provided for @stockTakingLookupHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a warehouse, then scan or type an item code to load the current stock balance.'**
  String get stockTakingLookupHint;

  /// No description provided for @searchExpenseEntriesHint.
  ///
  /// In en, this message translates to:
  /// **'Search by ID or entry date...'**
  String get searchExpenseEntriesHint;

  /// No description provided for @searchExpenseTypesHint.
  ///
  /// In en, this message translates to:
  /// **'Search by expense type or ID...'**
  String get searchExpenseTypesHint;

  /// No description provided for @searchSupplierHint.
  ///
  /// In en, this message translates to:
  /// **'Search supplier'**
  String get searchSupplierHint;

  /// No description provided for @selectCompanyHint.
  ///
  /// In en, this message translates to:
  /// **'Select company'**
  String get selectCompanyHint;

  /// No description provided for @selectCurrencyHint.
  ///
  /// In en, this message translates to:
  /// **'Select currency'**
  String get selectCurrencyHint;

  /// No description provided for @selectWarehouseHint.
  ///
  /// In en, this message translates to:
  /// **'Select warehouse'**
  String get selectWarehouseHint;

  /// No description provided for @submittedPurchaseInvoicesMustBeCancelledBeforeDeletionMessage.
  ///
  /// In en, this message translates to:
  /// **'Submitted purchase invoices must be cancelled before deletion.'**
  String get submittedPurchaseInvoicesMustBeCancelledBeforeDeletionMessage;

  /// No description provided for @purchaseInvoiceSubmittedMessage.
  ///
  /// In en, this message translates to:
  /// **'Purchase invoice submitted.'**
  String get purchaseInvoiceSubmittedMessage;

  /// No description provided for @purchaseInvoiceCancelledMessage.
  ///
  /// In en, this message translates to:
  /// **'Purchase invoice cancelled. You can amend or delete it now.'**
  String get purchaseInvoiceCancelledMessage;

  /// No description provided for @purchaseInvoiceDeletedMessage.
  ///
  /// In en, this message translates to:
  /// **'Purchase invoice deleted.'**
  String get purchaseInvoiceDeletedMessage;

  /// No description provided for @purchaseInvoiceDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Purchase Invoice Detail'**
  String get purchaseInvoiceDetailTitle;

  /// No description provided for @purchaseInvoiceSavedDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'Purchase invoice saved as draft.'**
  String get purchaseInvoiceSavedDraftMessage;

  /// No description provided for @purchaseInvoiceCreatedDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'Purchase invoice created and saved as draft.'**
  String get purchaseInvoiceCreatedDraftMessage;

  /// No description provided for @purchaseInvoiceAmendedDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'Amended Purchase Invoice created and saved as draft.'**
  String get purchaseInvoiceAmendedDraftMessage;

  /// No description provided for @purchaseInvoiceReturnDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'Return Purchase Invoice created and saved as draft.'**
  String get purchaseInvoiceReturnDraftMessage;

  /// No description provided for @purchaseInvoiceReturnNotAllowedMessage.
  ///
  /// In en, this message translates to:
  /// **'Return is not allowed for this Purchase Invoice because a debit note has already been issued or this invoice is already a return.'**
  String get purchaseInvoiceReturnNotAllowedMessage;

  /// No description provided for @purchaseInvoiceFailedToLoadItemsMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load items. Check your connection and try again.'**
  String get purchaseInvoiceFailedToLoadItemsMessage;

  /// No description provided for @purchaseInvoiceReadOnlyPermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'You have read-only permission for Purchase Invoice.'**
  String get purchaseInvoiceReadOnlyPermissionMessage;

  /// No description provided for @purchaseInvoiceNoAmendPermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to amend purchase invoices.'**
  String get purchaseInvoiceNoAmendPermissionMessage;

  /// No description provided for @purchaseInvoiceNoReturnPermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to create return purchase invoices.'**
  String get purchaseInvoiceNoReturnPermissionMessage;

  /// No description provided for @purchaseInvoiceNoCreatePermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to create purchase invoices.'**
  String get purchaseInvoiceNoCreatePermissionMessage;

  /// No description provided for @purchaseInvoiceOnlyDraftEditCancelledMessage.
  ///
  /// In en, this message translates to:
  /// **'Only draft purchase invoices can be edited. Cancelled invoices must be amended to continue.'**
  String get purchaseInvoiceOnlyDraftEditCancelledMessage;

  /// No description provided for @purchaseInvoiceOnlyDraftEditSubmittedMessage.
  ///
  /// In en, this message translates to:
  /// **'Only draft purchase invoices can be edited. Submitted invoices must be cancelled first.'**
  String get purchaseInvoiceOnlyDraftEditSubmittedMessage;

  /// No description provided for @failedToLoadPurchaseInvoicesMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load purchase invoices.'**
  String get failedToLoadPurchaseInvoicesMessage;

  /// No description provided for @noPurchaseInvoicesFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No purchase invoices found. Tap Add to create your first purchase invoice.'**
  String get noPurchaseInvoicesFoundMessage;

  /// No description provided for @noPurchaseInvoicesMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No purchase invoices match the current search.'**
  String get noPurchaseInvoicesMatchSearchMessage;

  /// No description provided for @noPurchaseInvoiceItemsFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No items found.'**
  String get noPurchaseInvoiceItemsFoundMessage;

  /// No description provided for @purchaseInvoiceBarcodeNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No item found for barcode {code}.'**
  String purchaseInvoiceBarcodeNotFoundMessage(String code);

  /// No description provided for @purchaseInvoiceLineItemQtyRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Each item line needs a valid item and quantity.'**
  String get purchaseInvoiceLineItemQtyRequiredMessage;

  /// No description provided for @purchaseInvoiceLineQtyPositiveMessage.
  ///
  /// In en, this message translates to:
  /// **'Each item line needs a positive quantity.'**
  String get purchaseInvoiceLineQtyPositiveMessage;

  /// No description provided for @purchaseInvoiceLineQtyNegativeForReturnMessage.
  ///
  /// In en, this message translates to:
  /// **'Return purchase invoices require negative quantities on every line.'**
  String get purchaseInvoiceLineQtyNegativeForReturnMessage;

  /// No description provided for @purchaseInvoiceLineValidRateMessage.
  ///
  /// In en, this message translates to:
  /// **'Each item rate must be valid.'**
  String get purchaseInvoiceLineValidRateMessage;

  /// No description provided for @purchaseInvoiceLineValidUomMessage.
  ///
  /// In en, this message translates to:
  /// **'Each item line needs a valid UOM.'**
  String get purchaseInvoiceLineValidUomMessage;

  /// No description provided for @purchaseInvoiceBatchRequiredInLineMessage.
  ///
  /// In en, this message translates to:
  /// **'Batch No is required in line {lineNumber}.'**
  String purchaseInvoiceBatchRequiredInLineMessage(int lineNumber);

  /// No description provided for @originalPurchaseInvoiceAutofillHint.
  ///
  /// In en, this message translates to:
  /// **'Auto-filled from original purchase invoice'**
  String get originalPurchaseInvoiceAutofillHint;

  /// No description provided for @lineTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Line Total'**
  String get lineTotalLabel;

  /// No description provided for @lineLabel.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get lineLabel;

  /// No description provided for @enterRateHint.
  ///
  /// In en, this message translates to:
  /// **'Enter rate'**
  String get enterRateHint;

  /// No description provided for @enterSerialNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Enter serial number'**
  String get enterSerialNumberHint;

  /// No description provided for @enterValidQtyMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter valid qty'**
  String get enterValidQtyMessage;

  /// No description provided for @enterNegativeQtyMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter negative qty'**
  String get enterNegativeQtyMessage;

  /// No description provided for @enterValidRateMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter valid rate'**
  String get enterValidRateMessage;

  /// No description provided for @purchaseInvoiceAtLeastOneLineMessage.
  ///
  /// In en, this message translates to:
  /// **'Add at least one item line.'**
  String get purchaseInvoiceAtLeastOneLineMessage;

  /// No description provided for @returnNotAllowedForPurchaseInvoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Return is not allowed for this Purchase Invoice.'**
  String get returnNotAllowedForPurchaseInvoiceMessage;

  /// No description provided for @purchaseInvoiceNotAvailableForPaymentMessage.
  ///
  /// In en, this message translates to:
  /// **'This purchase invoice is not available for payment.'**
  String get purchaseInvoiceNotAvailableForPaymentMessage;

  /// No description provided for @purchaseInvoiceRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Purchase Invoice is required.'**
  String get purchaseInvoiceRequiredMessage;

  /// No description provided for @purchaseInvoiceUnableToRecordPaymentMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to record purchase invoice payment.'**
  String get purchaseInvoiceUnableToRecordPaymentMessage;

  /// No description provided for @purchaseInvoicePaymentFallbackFailureMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext could not record payment for this Purchase Invoice. Please review the payment method, cash/bank account, and payable setup.'**
  String get purchaseInvoicePaymentFallbackFailureMessage;

  /// No description provided for @purchaseInvoicePaymentRecordedSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'Purchase invoice payment recorded successfully.'**
  String get purchaseInvoicePaymentRecordedSuccessfullyMessage;

  /// No description provided for @purchaseInvoicePaymentEntryRecordedSuccessfullyMessage.
  ///
  /// In en, this message translates to:
  /// **'Payment {paymentEntryId} recorded successfully.'**
  String purchaseInvoicePaymentEntryRecordedSuccessfullyMessage(
    String paymentEntryId,
  );

  /// No description provided for @purchaseInvoiceReturnAgainstRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Return Against is required.'**
  String get purchaseInvoiceReturnAgainstRequiredMessage;

  /// No description provided for @purchaseInvoiceModeOfPaymentRequiredWhenPaidMessage.
  ///
  /// In en, this message translates to:
  /// **'Mode of Payment is required when Is Paid is on.'**
  String get purchaseInvoiceModeOfPaymentRequiredWhenPaidMessage;

  /// No description provided for @purchaseInvoiceCashBankAccountRequiredWhenPaidMessage.
  ///
  /// In en, this message translates to:
  /// **'Cash/Bank Account is required when Is Paid is on.'**
  String get purchaseInvoiceCashBankAccountRequiredWhenPaidMessage;

  /// No description provided for @purchaseInvoicePaymentAmountCannotBeZeroWhenPaidMessage.
  ///
  /// In en, this message translates to:
  /// **'Payment Amount cannot be zero when Is Paid is on.'**
  String get purchaseInvoicePaymentAmountCannotBeZeroWhenPaidMessage;

  /// No description provided for @purchaseInvoicePaymentAmountMustBePositiveWhenPaidMessage.
  ///
  /// In en, this message translates to:
  /// **'Payment Amount must be greater than zero when Is Paid is on.'**
  String get purchaseInvoicePaymentAmountMustBePositiveWhenPaidMessage;

  /// No description provided for @stockBalanceCreatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Stock balance created.'**
  String get stockBalanceCreatedMessage;

  /// No description provided for @stockBalanceUpdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Stock balance updated.'**
  String get stockBalanceUpdatedMessage;

  /// No description provided for @failedToLoadStockBalancesMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load stock balances'**
  String get failedToLoadStockBalancesMessage;

  /// No description provided for @noStockBalancesFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No stock balances found.'**
  String get noStockBalancesFoundMessage;

  /// No description provided for @noStockBalancesMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No stock balances match the current filters.'**
  String get noStockBalancesMatchSearchMessage;

  /// No description provided for @noPermissionStockBalancesViewMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to view stock balances.'**
  String get noPermissionStockBalancesViewMessage;

  /// No description provided for @scanBarcodeOrQrTooltip.
  ///
  /// In en, this message translates to:
  /// **'Scan Barcode / QR'**
  String get scanBarcodeOrQrTooltip;

  /// No description provided for @loadItemLabel.
  ///
  /// In en, this message translates to:
  /// **'Load Item'**
  String get loadItemLabel;

  /// No description provided for @stockTakingSelectWarehouseFirstMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose a warehouse first.'**
  String get stockTakingSelectWarehouseFirstMessage;

  /// No description provided for @stockTakingNoStockFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No stock record found for {query} in {warehouse}.'**
  String stockTakingNoStockFoundMessage(String query, String warehouse);

  /// No description provided for @stockTakingLoadItemFirstMessage.
  ///
  /// In en, this message translates to:
  /// **'Load an item first.'**
  String get stockTakingLoadItemFirstMessage;

  /// No description provided for @stockTakingSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Ground stock saved as {documentId}.'**
  String stockTakingSavedMessage(String documentId);

  /// No description provided for @searchStockTakingsHint.
  ///
  /// In en, this message translates to:
  /// **'Search by item, warehouse, or document ID...'**
  String get searchStockTakingsHint;

  /// No description provided for @failedToLoadStockTakingsMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load ground stock records.'**
  String get failedToLoadStockTakingsMessage;

  /// No description provided for @noStockTakingsFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No ground stock records found. Tap Add to create your first ground stock entry.'**
  String get noStockTakingsFoundMessage;

  /// No description provided for @noStockTakingsMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No ground stock records match the current search.'**
  String get noStockTakingsMatchSearchMessage;

  /// No description provided for @createStockTakingTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Ground Stock'**
  String get createStockTakingTitle;

  /// No description provided for @editStockTakingTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Ground Stock'**
  String get editStockTakingTitle;

  /// No description provided for @stockTakingCreatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Ground stock created.'**
  String get stockTakingCreatedMessage;

  /// No description provided for @stockTakingUpdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Ground stock updated.'**
  String get stockTakingUpdatedMessage;

  /// No description provided for @stockTakingDeletedMessage.
  ///
  /// In en, this message translates to:
  /// **'Ground stock deleted.'**
  String get stockTakingDeletedMessage;

  /// No description provided for @deleteStockTakingTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Ground Stock'**
  String get deleteStockTakingTitle;

  /// No description provided for @deleteStockTakingConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete {documentId}?'**
  String deleteStockTakingConfirmationMessage(String documentId);

  /// No description provided for @stockTakingSubmitActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Submit Ground Stock'**
  String get stockTakingSubmitActionLabel;

  /// No description provided for @stockTakingCancelActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel Ground Stock'**
  String get stockTakingCancelActionLabel;

  /// No description provided for @stockTakingSubmitConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'Submit {documentId}?'**
  String stockTakingSubmitConfirmationMessage(String documentId);

  /// No description provided for @stockTakingCancelConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'Cancel {documentId}?'**
  String stockTakingCancelConfirmationMessage(String documentId);

  /// No description provided for @stockTakingSubmittedMessage.
  ///
  /// In en, this message translates to:
  /// **'Ground stock submitted.'**
  String get stockTakingSubmittedMessage;

  /// No description provided for @stockTakingCancelledMessage.
  ///
  /// In en, this message translates to:
  /// **'Ground stock cancelled.'**
  String get stockTakingCancelledMessage;

  /// No description provided for @submittedLabel.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get submittedLabel;

  /// No description provided for @cancelledLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelledLabel;

  /// No description provided for @noStockItemFoundForBarcodeMessage.
  ///
  /// In en, this message translates to:
  /// **'No stock item found for barcode {barcode}.'**
  String noStockItemFoundForBarcodeMessage(String barcode);

  /// No description provided for @actualQtyRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Actual Qty is required'**
  String get actualQtyRequiredMessage;

  /// No description provided for @actualQtyValidNumberMessage.
  ///
  /// In en, this message translates to:
  /// **'Actual Qty must be a valid number'**
  String get actualQtyValidNumberMessage;

  /// No description provided for @valuationRateRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Valuation Rate is required'**
  String get valuationRateRequiredMessage;

  /// No description provided for @valuationRateGreaterThanZeroMessage.
  ///
  /// In en, this message translates to:
  /// **'Valuation Rate must be greater than 0'**
  String get valuationRateGreaterThanZeroMessage;

  /// No description provided for @autoGeneratedLabel.
  ///
  /// In en, this message translates to:
  /// **'Auto-generated'**
  String get autoGeneratedLabel;

  /// No description provided for @failedToLoadExpenseEntriesMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load expense entries.'**
  String get failedToLoadExpenseEntriesMessage;

  /// No description provided for @failedToLoadExpenseEntryFormMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load expense entry form.'**
  String get failedToLoadExpenseEntryFormMessage;

  /// No description provided for @failedToLoadExpenseTypesMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load expense types.'**
  String get failedToLoadExpenseTypesMessage;

  /// No description provided for @noExpenseEntriesFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No expense entries found.'**
  String get noExpenseEntriesFoundMessage;

  /// No description provided for @noExpenseEntriesMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No expense entries match the current search.'**
  String get noExpenseEntriesMatchSearchMessage;

  /// No description provided for @noExpenseTypesFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No expense types found.'**
  String get noExpenseTypesFoundMessage;

  /// No description provided for @noExpenseTypesMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No expense types match the current search.'**
  String get noExpenseTypesMatchSearchMessage;

  /// No description provided for @noPermissionExpenseEntriesViewMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to view expense entries.'**
  String get noPermissionExpenseEntriesViewMessage;

  /// No description provided for @noPermissionExpenseEntriesAccessMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to access expense entries.'**
  String get noPermissionExpenseEntriesAccessMessage;

  /// No description provided for @noPermissionExpenseTypesViewMessage.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to view expense types.'**
  String get noPermissionExpenseTypesViewMessage;

  /// No description provided for @expenseEntrySubmittedMessage.
  ///
  /// In en, this message translates to:
  /// **'Expense entry submitted.'**
  String get expenseEntrySubmittedMessage;

  /// No description provided for @expenseEntryCancelledMessage.
  ///
  /// In en, this message translates to:
  /// **'Expense entry cancelled. You can delete it now.'**
  String get expenseEntryCancelledMessage;

  /// No description provided for @expenseEntryDeletedMessage.
  ///
  /// In en, this message translates to:
  /// **'Expense entry deleted.'**
  String get expenseEntryDeletedMessage;

  /// No description provided for @expenseEntrySavedDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'Expense entry saved as draft.'**
  String get expenseEntrySavedDraftMessage;

  /// No description provided for @submittedExpenseEntriesMustBeCancelledBeforeDeletionMessage.
  ///
  /// In en, this message translates to:
  /// **'Submitted expense entries must be cancelled before deletion.'**
  String get submittedExpenseEntriesMustBeCancelledBeforeDeletionMessage;

  /// No description provided for @noExpenseTypesAvailableMessage.
  ///
  /// In en, this message translates to:
  /// **'No expense types available.'**
  String get noExpenseTypesAvailableMessage;

  /// No description provided for @noPaymentModesAvailableMessage.
  ///
  /// In en, this message translates to:
  /// **'No payment modes available.'**
  String get noPaymentModesAvailableMessage;

  /// No description provided for @writeRemarkHint.
  ///
  /// In en, this message translates to:
  /// **'Write a remark'**
  String get writeRemarkHint;

  /// No description provided for @cameraNotConnectedExpenseEntriesMessage.
  ///
  /// In en, this message translates to:
  /// **'Image capture is not connected for expense entries.'**
  String get cameraNotConnectedExpenseEntriesMessage;

  /// No description provided for @voiceInputNotConnectedExpenseEntriesMessage.
  ///
  /// In en, this message translates to:
  /// **'Voice input is not connected for expense entries.'**
  String get voiceInputNotConnectedExpenseEntriesMessage;

  /// No description provided for @processToPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Process To Payment'**
  String get processToPaymentTitle;

  /// No description provided for @selectItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Select item'**
  String get selectItemTitle;

  /// No description provided for @searchHintLabel.
  ///
  /// In en, this message translates to:
  /// **'Search...'**
  String get searchHintLabel;

  /// No description provided for @searchingLabel.
  ///
  /// In en, this message translates to:
  /// **'Searching...'**
  String get searchingLabel;

  /// No description provided for @noItemsFoundLabel.
  ///
  /// In en, this message translates to:
  /// **'No items found.'**
  String get noItemsFoundLabel;

  /// No description provided for @noResultsFoundLabel.
  ///
  /// In en, this message translates to:
  /// **'No results found.'**
  String get noResultsFoundLabel;

  /// No description provided for @failedToLoadResultsMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load results.'**
  String get failedToLoadResultsMessage;

  /// No description provided for @selectCurrencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Currency'**
  String get selectCurrencyTitle;

  /// No description provided for @selectExpenseTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Expense Type'**
  String get selectExpenseTypeTitle;

  /// No description provided for @selectModeOfPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Mode of Payment'**
  String get selectModeOfPaymentTitle;

  /// No description provided for @yesterdayLabel.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterdayLabel;

  /// No description provided for @todayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayLabel;

  /// No description provided for @failedToSubmitExpenseEntryMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to submit expense entry.'**
  String get failedToSubmitExpenseEntryMessage;

  /// No description provided for @failedToSaveExpenseEntryMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to save expense entry.'**
  String get failedToSaveExpenseEntryMessage;

  /// No description provided for @fieldRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'{field} is required.'**
  String fieldRequiredMessage(String field);

  /// No description provided for @fieldValidNumberMessage.
  ///
  /// In en, this message translates to:
  /// **'{field} must be a valid number.'**
  String fieldValidNumberMessage(String field);

  /// No description provided for @fieldValidDateMessage.
  ///
  /// In en, this message translates to:
  /// **'{field} must be a valid date.'**
  String fieldValidDateMessage(String field);

  /// No description provided for @fieldValidTimeMessage.
  ///
  /// In en, this message translates to:
  /// **'{field} must be a valid time.'**
  String fieldValidTimeMessage(String field);

  /// No description provided for @failedToLoadCustomersMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load customers.'**
  String get failedToLoadCustomersMessage;

  /// No description provided for @failedToLoadWarehousesMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load warehouses.'**
  String get failedToLoadWarehousesMessage;

  /// No description provided for @failedToLoadSuppliersMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load suppliers.'**
  String get failedToLoadSuppliersMessage;

  /// No description provided for @failedToLoadBrandsMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load brands.'**
  String get failedToLoadBrandsMessage;

  /// No description provided for @failedToLoadItemGroupsMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load item groups.'**
  String get failedToLoadItemGroupsMessage;

  /// No description provided for @failedToLoadItemPricesMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load item prices.'**
  String get failedToLoadItemPricesMessage;

  /// No description provided for @noCustomersFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No customers found. Tap Add to create your first customer.'**
  String get noCustomersFoundMessage;

  /// No description provided for @noWarehousesFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No warehouses found. Tap Add to create your first warehouse.'**
  String get noWarehousesFoundMessage;

  /// No description provided for @noSuppliersFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No suppliers found. Tap Add to create your first supplier.'**
  String get noSuppliersFoundMessage;

  /// No description provided for @noBrandsFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No brands found. Tap Add to create your first brand.'**
  String get noBrandsFoundMessage;

  /// No description provided for @noItemGroupsFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No item groups found. Tap Add to create your first item group.'**
  String get noItemGroupsFoundMessage;

  /// No description provided for @noItemPricesFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No item prices found. Tap Add to create one.'**
  String get noItemPricesFoundMessage;

  /// No description provided for @noWarehousesMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No warehouses match the current search.'**
  String get noWarehousesMatchSearchMessage;

  /// No description provided for @noSuppliersMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No suppliers match the current filters.'**
  String get noSuppliersMatchSearchMessage;

  /// No description provided for @noBrandsMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No brands match the current search.'**
  String get noBrandsMatchSearchMessage;

  /// No description provided for @noItemGroupsMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No item groups match the current search.'**
  String get noItemGroupsMatchSearchMessage;

  /// No description provided for @itemGroupIsGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Enable this if the entry should contain child groups.'**
  String get itemGroupIsGroupHint;

  /// No description provided for @warehouseIsGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Enable this if the warehouse should contain child warehouses.'**
  String get warehouseIsGroupHint;

  /// No description provided for @warehouseEnabledHint.
  ///
  /// In en, this message translates to:
  /// **'Turn this off if the warehouse should no longer be used.'**
  String get warehouseEnabledHint;

  /// No description provided for @usersLabel.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get usersLabel;

  /// No description provided for @userLabel.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get userLabel;

  /// No description provided for @userIdLabel.
  ///
  /// In en, this message translates to:
  /// **'User ID'**
  String get userIdLabel;

  /// No description provided for @userTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'User Type'**
  String get userTypeLabel;

  /// No description provided for @firstNameLabel.
  ///
  /// In en, this message translates to:
  /// **'First Name'**
  String get firstNameLabel;

  /// No description provided for @lastNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Last Name'**
  String get lastNameLabel;

  /// No description provided for @usernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @profileImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Profile Image'**
  String get profileImageLabel;

  /// No description provided for @searchUsersHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name, email, or username...'**
  String get searchUsersHint;

  /// No description provided for @failedToLoadUsersMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load users.'**
  String get failedToLoadUsersMessage;

  /// No description provided for @noUsersFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No users found. Tap Add to create your first user.'**
  String get noUsersFoundMessage;

  /// No description provided for @noUsersMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No users match the current search.'**
  String get noUsersMatchSearchMessage;

  /// No description provided for @profileUpdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Profile updated.'**
  String get profileUpdatedMessage;

  /// No description provided for @accountOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Account Overview'**
  String get accountOverviewTitle;

  /// No description provided for @accountOverviewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your user account details and login information.'**
  String get accountOverviewSubtitle;

  /// No description provided for @posWorkspaceTitle.
  ///
  /// In en, this message translates to:
  /// **'POS Workspace'**
  String get posWorkspaceTitle;

  /// No description provided for @posWorkspaceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Default POS profile, warehouse, price list, and checkout setup for this account.'**
  String get posWorkspaceSubtitle;

  /// No description provided for @posProfileUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'POS profile unavailable'**
  String get posProfileUnavailableTitle;

  /// No description provided for @posProfileUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'No linked POS profile was found for this account.'**
  String get posProfileUnavailableMessage;

  /// No description provided for @unableToLoadPosProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to load POS profile'**
  String get unableToLoadPosProfileTitle;

  /// No description provided for @noPosProfileAssignedTitle.
  ///
  /// In en, this message translates to:
  /// **'No POS profile assigned'**
  String get noPosProfileAssignedTitle;

  /// No description provided for @noPosProfileAssignedMessage.
  ///
  /// In en, this message translates to:
  /// **'Assign a default POS profile to this user to auto-fill warehouse, price list, currency, batch, and payment settings.'**
  String get noPosProfileAssignedMessage;

  /// No description provided for @posProfileLabel.
  ///
  /// In en, this message translates to:
  /// **'POS Profile'**
  String get posProfileLabel;

  /// No description provided for @defaultUserLabel.
  ///
  /// In en, this message translates to:
  /// **'Default User'**
  String get defaultUserLabel;

  /// No description provided for @writeOffAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Write Off Account'**
  String get writeOffAccountLabel;

  /// No description provided for @costCenterLabel.
  ///
  /// In en, this message translates to:
  /// **'Cost Center'**
  String get costCenterLabel;

  /// No description provided for @writeOffLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Write Off Limit'**
  String get writeOffLimitLabel;

  /// No description provided for @updatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get updatedLabel;

  /// No description provided for @turnOffIfUserInactiveHint.
  ///
  /// In en, this message translates to:
  /// **'Turn this off if the user account should not be active.'**
  String get turnOffIfUserInactiveHint;

  /// No description provided for @optionalUsernameHint.
  ///
  /// In en, this message translates to:
  /// **'Optional username'**
  String get optionalUsernameHint;

  /// No description provided for @newPasswordOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'New Password (optional)'**
  String get newPasswordOptionalLabel;

  /// No description provided for @passwordOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Password (optional)'**
  String get passwordOptionalLabel;

  /// No description provided for @leaveBlankToKeepCurrentPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to keep current password'**
  String get leaveBlankToKeepCurrentPasswordHint;

  /// No description provided for @setInitialPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Set initial password'**
  String get setInitialPasswordHint;

  /// No description provided for @territoriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Territories'**
  String get territoriesLabel;

  /// No description provided for @territoryNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Territory Name'**
  String get territoryNameLabel;

  /// No description provided for @parentTerritoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Parent Territory'**
  String get parentTerritoryLabel;

  /// No description provided for @territoryIsGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Enable this if the territory should contain child territories.'**
  String get territoryIsGroupHint;

  /// No description provided for @searchTerritoriesHint.
  ///
  /// In en, this message translates to:
  /// **'Search by territory name or parent territory...'**
  String get searchTerritoriesHint;

  /// No description provided for @failedToLoadTerritoriesMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load territories.'**
  String get failedToLoadTerritoriesMessage;

  /// No description provided for @noTerritoriesFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No territories found. Tap Add to create your first territory.'**
  String get noTerritoriesFoundMessage;

  /// No description provided for @noTerritoriesMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No territories match the current search.'**
  String get noTerritoriesMatchSearchMessage;

  /// No description provided for @containsChildTerritoriesHint.
  ///
  /// In en, this message translates to:
  /// **'Enable this if the territory should contain child territories.'**
  String get containsChildTerritoriesHint;

  /// No description provided for @modeOfPaymentsLabel.
  ///
  /// In en, this message translates to:
  /// **'Mode of Payments'**
  String get modeOfPaymentsLabel;

  /// No description provided for @searchModeOfPaymentsHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or type...'**
  String get searchModeOfPaymentsHint;

  /// No description provided for @failedToLoadModeOfPaymentsMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load mode of payments.'**
  String get failedToLoadModeOfPaymentsMessage;

  /// No description provided for @noModeOfPaymentsFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No mode of payment records found. Tap Add to create one.'**
  String get noModeOfPaymentsFoundMessage;

  /// No description provided for @noModeOfPaymentsMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No mode of payment records match the current filters.'**
  String get noModeOfPaymentsMatchSearchMessage;

  /// No description provided for @documentIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Document ID'**
  String get documentIdLabel;

  /// No description provided for @disableModeOfPaymentHint.
  ///
  /// In en, this message translates to:
  /// **'Disable this mode if it should not be used in transactions.'**
  String get disableModeOfPaymentHint;

  /// No description provided for @modeOfPaymentRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Mode of payment is required.'**
  String get modeOfPaymentRequiredMessage;

  /// No description provided for @paymentTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Payment type'**
  String get paymentTypeHint;

  /// No description provided for @searchItemsHint.
  ///
  /// In en, this message translates to:
  /// **'Search by Code, Name, Barcode...'**
  String get searchItemsHint;

  /// No description provided for @failedToLoadItemsMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load items.'**
  String get failedToLoadItemsMessage;

  /// No description provided for @loadingItemsLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading items...'**
  String get loadingItemsLabel;

  /// No description provided for @searchingItemsForMessage.
  ///
  /// In en, this message translates to:
  /// **'Searching items for \"{query}\"...'**
  String searchingItemsForMessage(String query);

  /// No description provided for @noItemsFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No items found. Tap Add to create your first item.'**
  String get noItemsFoundMessage;

  /// No description provided for @noItemsMatchSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No items match the current search.'**
  String get noItemsMatchSearchMessage;

  /// No description provided for @selectItemToSeeDetailsMessage.
  ///
  /// In en, this message translates to:
  /// **'Select an item to see details'**
  String get selectItemToSeeDetailsMessage;

  /// No description provided for @sortItemCodeAscLabel.
  ///
  /// In en, this message translates to:
  /// **'Item Code A-Z'**
  String get sortItemCodeAscLabel;

  /// No description provided for @sortItemCodeDescLabel.
  ///
  /// In en, this message translates to:
  /// **'Item Code Z-A'**
  String get sortItemCodeDescLabel;

  /// No description provided for @sortQtyLowHighLabel.
  ///
  /// In en, this message translates to:
  /// **'Qty Low-High'**
  String get sortQtyLowHighLabel;

  /// No description provided for @noItemFoundForBarcodeMessage.
  ///
  /// In en, this message translates to:
  /// **'No item found for barcode {code}.'**
  String noItemFoundForBarcodeMessage(String code);

  /// No description provided for @scanBarcodeQrTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan Barcode / QR'**
  String get scanBarcodeQrTitle;

  /// No description provided for @barcodeScannerUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Barcode scanner unavailable'**
  String get barcodeScannerUnavailableTitle;

  /// No description provided for @cameraPermissionRequiredToScanBarcodesMessage.
  ///
  /// In en, this message translates to:
  /// **'Camera permission is required to scan barcodes. Allow camera access and try again.'**
  String get cameraPermissionRequiredToScanBarcodesMessage;

  /// No description provided for @deviceDoesNotSupportBarcodeScanningMessage.
  ///
  /// In en, this message translates to:
  /// **'This device does not support barcode scanning.'**
  String get deviceDoesNotSupportBarcodeScanningMessage;

  /// No description provided for @unableToStartBarcodeScannerMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to start the barcode scanner right now. Please try again.'**
  String get unableToStartBarcodeScannerMessage;

  /// No description provided for @tryAgainLabel.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get tryAgainLabel;

  /// No description provided for @openSettingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettingsLabel;

  /// No description provided for @startingCameraLabel.
  ///
  /// In en, this message translates to:
  /// **'Starting camera...'**
  String get startingCameraLabel;

  /// No description provided for @pointCameraAtBarcodeOrQrMessage.
  ///
  /// In en, this message translates to:
  /// **'Point camera at barcode or QR code'**
  String get pointCameraAtBarcodeOrQrMessage;

  /// No description provided for @preparingScannerLabel.
  ///
  /// In en, this message translates to:
  /// **'Preparing scanner...'**
  String get preparingScannerLabel;

  /// No description provided for @itemUpdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Item updated.'**
  String get itemUpdatedMessage;

  /// No description provided for @itemCreatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Item created.'**
  String get itemCreatedMessage;

  /// No description provided for @itemDisabledMessage.
  ///
  /// In en, this message translates to:
  /// **'Item disabled.'**
  String get itemDisabledMessage;

  /// No description provided for @barcodeScannedSaveItemMessage.
  ///
  /// In en, this message translates to:
  /// **'Barcode scanned. Save the item to store it.'**
  String get barcodeScannedSaveItemMessage;

  /// No description provided for @barcodeScannedSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Barcode scanned and saved.'**
  String get barcodeScannedSavedMessage;

  /// No description provided for @barcodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcodeLabel;

  /// No description provided for @enterValidOpeningStockMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid opening stock value.'**
  String get enterValidOpeningStockMessage;

  /// No description provided for @enterValidValuationRateMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid valuation rate.'**
  String get enterValidValuationRateMessage;

  /// No description provided for @enterValidStandardSellingPriceMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid standard selling price.'**
  String get enterValidStandardSellingPriceMessage;

  /// No description provided for @shelfLifePositiveWholeNumberMessage.
  ///
  /// In en, this message translates to:
  /// **'Shelf life days must be a positive whole number.'**
  String get shelfLifePositiveWholeNumberMessage;

  /// No description provided for @eachUomRowNeedsUnitMessage.
  ///
  /// In en, this message translates to:
  /// **'Each UOM row needs a unit of measure.'**
  String get eachUomRowNeedsUnitMessage;

  /// No description provided for @duplicateUomRowsNotAllowedMessage.
  ///
  /// In en, this message translates to:
  /// **'Duplicate UOM rows are not allowed.'**
  String get duplicateUomRowsNotAllowedMessage;

  /// No description provided for @conversionFactorPositiveNumberMessage.
  ///
  /// In en, this message translates to:
  /// **'Conversion factor must be a positive number.'**
  String get conversionFactorPositiveNumberMessage;

  /// No description provided for @basicInformationLabel.
  ///
  /// In en, this message translates to:
  /// **'Basic Information'**
  String get basicInformationLabel;

  /// No description provided for @classificationLabel.
  ///
  /// In en, this message translates to:
  /// **'Classification'**
  String get classificationLabel;

  /// No description provided for @trackingLabel.
  ///
  /// In en, this message translates to:
  /// **'Tracking'**
  String get trackingLabel;

  /// No description provided for @multiUomLabel.
  ///
  /// In en, this message translates to:
  /// **'Multi-UOM'**
  String get multiUomLabel;

  /// No description provided for @inventoryAndPricingLabel.
  ///
  /// In en, this message translates to:
  /// **'Inventory & Pricing'**
  String get inventoryAndPricingLabel;

  /// No description provided for @statusSectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusSectionLabel;

  /// No description provided for @typeOrScanBarcodeHint.
  ///
  /// In en, this message translates to:
  /// **'Type or scan barcode'**
  String get typeOrScanBarcodeHint;

  /// No description provided for @searchItemGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Search item group'**
  String get searchItemGroupHint;

  /// No description provided for @searchBrandHint.
  ///
  /// In en, this message translates to:
  /// **'Search brand'**
  String get searchBrandHint;

  /// No description provided for @defaultUnitOfMeasureLabel.
  ///
  /// In en, this message translates to:
  /// **'Default Unit of Measure'**
  String get defaultUnitOfMeasureLabel;

  /// No description provided for @hasBatchNoLabel.
  ///
  /// In en, this message translates to:
  /// **'Has Batch No'**
  String get hasBatchNoLabel;

  /// No description provided for @autoCreateNewBatchLabel.
  ///
  /// In en, this message translates to:
  /// **'Automatically Create New Batch'**
  String get autoCreateNewBatchLabel;

  /// No description provided for @hasSerialNoLabel.
  ///
  /// In en, this message translates to:
  /// **'Has Serial No'**
  String get hasSerialNoLabel;

  /// No description provided for @hasExpiryDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Has Expiry Date'**
  String get hasExpiryDateLabel;

  /// No description provided for @shelfLifeDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Shelf Life (Days)'**
  String get shelfLifeDaysLabel;

  /// No description provided for @addUomRowLabel.
  ///
  /// In en, this message translates to:
  /// **'Add UOM Row'**
  String get addUomRowLabel;

  /// No description provided for @maintainStockLabel.
  ///
  /// In en, this message translates to:
  /// **'Maintain Stock'**
  String get maintainStockLabel;

  /// No description provided for @openingStockLabel.
  ///
  /// In en, this message translates to:
  /// **'Opening Stock'**
  String get openingStockLabel;

  /// No description provided for @standardSellingPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Standard Selling Price'**
  String get standardSellingPriceLabel;

  /// No description provided for @itemReadOnlyPermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'You have read-only permission for Item.'**
  String get itemReadOnlyPermissionMessage;

  /// No description provided for @inactiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactiveLabel;

  /// No description provided for @itemInactiveHint.
  ///
  /// In en, this message translates to:
  /// **'Turn this on to set the item inactive without permanently deleting it.'**
  String get itemInactiveHint;

  /// No description provided for @setItemInactiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Set Item Inactive'**
  String get setItemInactiveTitle;

  /// No description provided for @setItemInactiveConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'This will set the item to inactive. Continue?'**
  String get setItemInactiveConfirmationMessage;

  /// No description provided for @confirmLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmLabel;

  /// No description provided for @hardDeleteItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Hard Delete Item'**
  String get hardDeleteItemTitle;

  /// No description provided for @hardDeleteItemConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'This action permanently deletes the item. Continue?'**
  String get hardDeleteItemConfirmationMessage;

  /// No description provided for @hardDeleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Hard Delete'**
  String get hardDeleteLabel;

  /// No description provided for @trackBatchNumbersLabel.
  ///
  /// In en, this message translates to:
  /// **'Track Batch Numbers'**
  String get trackBatchNumbersLabel;

  /// No description provided for @trackSerialNumbersLabel.
  ///
  /// In en, this message translates to:
  /// **'Track Serial Numbers'**
  String get trackSerialNumbersLabel;

  /// No description provided for @trackExpiryLabel.
  ///
  /// In en, this message translates to:
  /// **'Track Expiry'**
  String get trackExpiryLabel;

  /// No description provided for @qtyStockLabel.
  ///
  /// In en, this message translates to:
  /// **'Qty (Stock)'**
  String get qtyStockLabel;

  /// No description provided for @standardRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Standard Rate'**
  String get standardRateLabel;

  /// No description provided for @noPhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'No Photo'**
  String get noPhotoLabel;

  /// No description provided for @uploadLabel.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get uploadLabel;

  /// No description provided for @uploadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Uploading...'**
  String get uploadingLabel;

  /// No description provided for @cameraLabel.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get cameraLabel;

  /// No description provided for @removeLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeLabel;

  /// No description provided for @unitOfMeasureHint.
  ///
  /// In en, this message translates to:
  /// **'Unit of measure'**
  String get unitOfMeasureHint;

  /// No description provided for @selectUnitOfMeasureHint.
  ///
  /// In en, this message translates to:
  /// **'Select unit of measure'**
  String get selectUnitOfMeasureHint;

  /// No description provided for @conversionFactorLabel.
  ///
  /// In en, this message translates to:
  /// **'Conversion Factor'**
  String get conversionFactorLabel;

  /// No description provided for @conversionFactorHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 12'**
  String get conversionFactorHint;

  /// No description provided for @conversionRowLabel.
  ///
  /// In en, this message translates to:
  /// **'Conversion Row'**
  String get conversionRowLabel;

  /// No description provided for @stockUomLabel.
  ///
  /// In en, this message translates to:
  /// **'Stock UOM'**
  String get stockUomLabel;

  /// No description provided for @fixedOneLabel.
  ///
  /// In en, this message translates to:
  /// **'Fixed 1.0'**
  String get fixedOneLabel;

  /// No description provided for @removeUomRowLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove UOM row'**
  String get removeUomRowLabel;

  /// No description provided for @itemPhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Item Photo'**
  String get itemPhotoLabel;

  /// No description provided for @itemPhotoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a product image so the item is easier to recognize.'**
  String get itemPhotoSubtitle;

  /// No description provided for @savedLabel.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedLabel;

  /// No description provided for @availablePrintersLabel.
  ///
  /// In en, this message translates to:
  /// **'Available printers'**
  String get availablePrintersLabel;

  /// No description provided for @chooseBluetoothPrinterTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Bluetooth Printer'**
  String get chooseBluetoothPrinterTitle;

  /// No description provided for @selectNearbyBluetoothPrinterDescription.
  ///
  /// In en, this message translates to:
  /// **'Select a nearby or paired printer for receipt printing.'**
  String get selectNearbyBluetoothPrinterDescription;

  /// No description provided for @searchingBluetoothPrintersMessage.
  ///
  /// In en, this message translates to:
  /// **'Searching Bluetooth printers...'**
  String get searchingBluetoothPrintersMessage;

  /// No description provided for @unableToSearchBluetoothPrintersMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to search Bluetooth printers right now. Make sure Bluetooth is on and try again.'**
  String get unableToSearchBluetoothPrintersMessage;

  /// No description provided for @unableToRefreshBluetoothPrintersMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to refresh Bluetooth printers right now.'**
  String get unableToRefreshBluetoothPrintersMessage;

  /// No description provided for @showingPairedPrintersOnlyMessage.
  ///
  /// In en, this message translates to:
  /// **'Nearby scan did not finish. Showing paired printers only.'**
  String get showingPairedPrintersOnlyMessage;

  /// No description provided for @noBluetoothPrintersFoundLabel.
  ///
  /// In en, this message translates to:
  /// **'No Bluetooth printers found'**
  String get noBluetoothPrintersFoundLabel;

  /// No description provided for @noBluetoothPrintersFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'Make sure the printer is on and Bluetooth is enabled, then refresh again.'**
  String get noBluetoothPrintersFoundMessage;

  /// No description provided for @noBluetoothPrinterSelectedMessage.
  ///
  /// In en, this message translates to:
  /// **'No Bluetooth printer selected'**
  String get noBluetoothPrinterSelectedMessage;

  /// No description provided for @pairedLabel.
  ///
  /// In en, this message translates to:
  /// **'Paired'**
  String get pairedLabel;

  /// No description provided for @tapToPairLabel.
  ///
  /// In en, this message translates to:
  /// **'Tap to pair'**
  String get tapToPairLabel;

  /// No description provided for @pairingPrinterMessage.
  ///
  /// In en, this message translates to:
  /// **'Pairing {printerName}...'**
  String pairingPrinterMessage(String printerName);

  /// No description provided for @unableToPairPrinterMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to pair {printerName}. Make sure the printer is in pairing mode and try again.'**
  String unableToPairPrinterMessage(String printerName);

  /// No description provided for @chooseUsbPrinterTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose USB Printer'**
  String get chooseUsbPrinterTitle;

  /// No description provided for @selectUsbPrinterDescription.
  ///
  /// In en, this message translates to:
  /// **'Select a connected USB printer for receipt printing.'**
  String get selectUsbPrinterDescription;

  /// No description provided for @noUsbPrintersFoundLabel.
  ///
  /// In en, this message translates to:
  /// **'No USB printers found'**
  String get noUsbPrintersFoundLabel;

  /// No description provided for @connectPrinterAndOpenAgainMessage.
  ///
  /// In en, this message translates to:
  /// **'Connect the printer and open this sheet again.'**
  String get connectPrinterAndOpenAgainMessage;

  /// No description provided for @usbDeviceLabel.
  ///
  /// In en, this message translates to:
  /// **'USB device'**
  String get usbDeviceLabel;

  /// No description provided for @noUsbPrinterSelectedMessage.
  ///
  /// In en, this message translates to:
  /// **'No USB printer selected'**
  String get noUsbPrinterSelectedMessage;

  /// No description provided for @printerSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Printer Setup'**
  String get printerSetupTitle;

  /// No description provided for @receiptFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt Form'**
  String get receiptFormTitle;

  /// No description provided for @showInSidebarLabel.
  ///
  /// In en, this message translates to:
  /// **'Show in sidebar'**
  String get showInSidebarLabel;

  /// No description provided for @printerSetupIntroMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose the printer once here. Sales Invoice print will use this setup directly without asking again.'**
  String get printerSetupIntroMessage;

  /// No description provided for @paperSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Paper Size'**
  String get paperSizeLabel;

  /// No description provided for @printerPaperSize58ProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'58 mm Compact'**
  String get printerPaperSize58ProfileTitle;

  /// No description provided for @printerPaperSize80ProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'80 mm Wide'**
  String get printerPaperSize80ProfileTitle;

  /// No description provided for @printerPaperSize58ProfileBadge.
  ///
  /// In en, this message translates to:
  /// **'Portable printer'**
  String get printerPaperSize58ProfileBadge;

  /// No description provided for @printerPaperSize80ProfileBadge.
  ///
  /// In en, this message translates to:
  /// **'Counter printer'**
  String get printerPaperSize80ProfileBadge;

  /// No description provided for @interfaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Interface'**
  String get interfaceLabel;

  /// No description provided for @printerLabel.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get printerLabel;

  /// No description provided for @defaultPrintFormatLabel.
  ///
  /// In en, this message translates to:
  /// **'Default Print Format'**
  String get defaultPrintFormatLabel;

  /// No description provided for @chooseDefaultPrintFormatTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Default Print Format'**
  String get chooseDefaultPrintFormatTitle;

  /// No description provided for @chooseDefaultPrintFormatDescription.
  ///
  /// In en, this message translates to:
  /// **'This format will be used when you tap Print from Sales Invoice.'**
  String get chooseDefaultPrintFormatDescription;

  /// No description provided for @useMyanmarFontLabel.
  ///
  /// In en, this message translates to:
  /// **'Use Myanmar Font'**
  String get useMyanmarFontLabel;

  /// No description provided for @myanmarFontSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Myanmar Font Size'**
  String get myanmarFontSizeLabel;

  /// No description provided for @latinFontSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'English Font Size'**
  String get latinFontSizeLabel;

  /// No description provided for @chooseBluetoothPrinterFirstMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose a Bluetooth printer first.'**
  String get chooseBluetoothPrinterFirstMessage;

  /// No description provided for @chooseUsbPrinterFirstMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose a USB printer first.'**
  String get chooseUsbPrinterFirstMessage;

  /// No description provided for @printerSetupSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Printer setup saved.'**
  String get printerSetupSavedMessage;

  /// No description provided for @searchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchLabel;

  /// No description provided for @savingLabel.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get savingLabel;

  /// No description provided for @standardFormatLabel.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get standardFormatLabel;

  /// No description provided for @chooseThermalPrinterTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Thermal Printer'**
  String get chooseThermalPrinterTitle;

  /// No description provided for @printA4PdfLabel.
  ///
  /// In en, this message translates to:
  /// **'Print A4 / PDF'**
  String get printA4PdfLabel;

  /// No description provided for @printA4PdfDescription.
  ///
  /// In en, this message translates to:
  /// **'Use a server PDF with the system print dialog.'**
  String get printA4PdfDescription;

  /// No description provided for @sharePdfLabel.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get sharePdfLabel;

  /// No description provided for @sharePdfDescription.
  ///
  /// In en, this message translates to:
  /// **'Share the server PDF with another app.'**
  String get sharePdfDescription;

  /// No description provided for @salesInvoicePrintReceiptSavedPrinterLabel.
  ///
  /// In en, this message translates to:
  /// **'Print Receipt (Saved Printer)'**
  String get salesInvoicePrintReceiptSavedPrinterLabel;

  /// No description provided for @salesInvoicePrintReceiptLabel.
  ///
  /// In en, this message translates to:
  /// **'Print Receipt'**
  String get salesInvoicePrintReceiptLabel;

  /// No description provided for @salesInvoicePrintThermalReceiptDescription.
  ///
  /// In en, this message translates to:
  /// **'Use the saved Bluetooth printer, then choose a server print format for the receipt.'**
  String get salesInvoicePrintThermalReceiptDescription;

  /// No description provided for @chooseThermalPrinterDescription.
  ///
  /// In en, this message translates to:
  /// **'Pick or change the Bluetooth receipt printer and paper size.'**
  String get chooseThermalPrinterDescription;

  /// No description provided for @salesInvoicePrintUsbReceiptSavedPrinterLabel.
  ///
  /// In en, this message translates to:
  /// **'Print USB Receipt (Saved Printer)'**
  String get salesInvoicePrintUsbReceiptSavedPrinterLabel;

  /// No description provided for @salesInvoicePrintUsbReceiptLabel.
  ///
  /// In en, this message translates to:
  /// **'Print USB Receipt'**
  String get salesInvoicePrintUsbReceiptLabel;

  /// No description provided for @salesInvoicePrintUsbReceiptDescription.
  ///
  /// In en, this message translates to:
  /// **'Use the saved USB printer, then choose a server print format for the receipt.'**
  String get salesInvoicePrintUsbReceiptDescription;

  /// No description provided for @chooseUsbPrinterDescription.
  ///
  /// In en, this message translates to:
  /// **'Pick or change the connected USB printer and paper size.'**
  String get chooseUsbPrinterDescription;

  /// No description provided for @chooseWifiPrinterTitle.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi Printer'**
  String get chooseWifiPrinterTitle;

  /// No description provided for @wifiPrinterPickerDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter the printer IP address and port to connect over the local network.'**
  String get wifiPrinterPickerDescription;

  /// No description provided for @salesInvoicePrintWifiReceiptSavedPrinterLabel.
  ///
  /// In en, this message translates to:
  /// **'Print Wi-Fi Receipt (Saved Printer)'**
  String get salesInvoicePrintWifiReceiptSavedPrinterLabel;

  /// No description provided for @salesInvoicePrintWifiReceiptLabel.
  ///
  /// In en, this message translates to:
  /// **'Print Wi-Fi Receipt'**
  String get salesInvoicePrintWifiReceiptLabel;

  /// No description provided for @salesInvoicePrintWifiReceiptDescription.
  ///
  /// In en, this message translates to:
  /// **'Use the saved Wi-Fi printer, then choose a server print format for the receipt.'**
  String get salesInvoicePrintWifiReceiptDescription;

  /// No description provided for @chooseWifiPrinterDescription.
  ///
  /// In en, this message translates to:
  /// **'Pick or change the Wi-Fi printer IP address and paper size.'**
  String get chooseWifiPrinterDescription;

  /// No description provided for @chooseWifiPrinterFirstMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose a Wi-Fi printer first.'**
  String get chooseWifiPrinterFirstMessage;

  /// No description provided for @printerNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Printer name (optional)'**
  String get printerNameLabel;

  /// No description provided for @printerNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Counter Printer'**
  String get printerNameHint;

  /// No description provided for @ipAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'IP Address'**
  String get ipAddressLabel;

  /// No description provided for @ipAddressHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 192.168.1.100'**
  String get ipAddressHint;

  /// No description provided for @ipAddressRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'IP address is required.'**
  String get ipAddressRequiredMessage;

  /// No description provided for @ipAddressInvalidMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid IPv4 address (e.g. 192.168.1.100).'**
  String get ipAddressInvalidMessage;

  /// No description provided for @ipAddressNotPrivateMessage.
  ///
  /// In en, this message translates to:
  /// **'Only local network addresses are allowed (e.g. 192.168.x.x, 10.x.x.x, 172.16–31.x.x).'**
  String get ipAddressNotPrivateMessage;

  /// No description provided for @portLabel.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get portLabel;

  /// No description provided for @wifiPrinterPortHelper.
  ///
  /// In en, this message translates to:
  /// **'Default ESC/POS port is 9100.'**
  String get wifiPrinterPortHelper;

  /// No description provided for @portInvalidMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid port between 1 and 65535.'**
  String get portInvalidMessage;

  /// No description provided for @testConnectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Test Connection'**
  String get testConnectionLabel;

  /// No description provided for @testingConnectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Testing...'**
  String get testingConnectionLabel;

  /// No description provided for @savePrinterLabel.
  ///
  /// In en, this message translates to:
  /// **'Save Printer'**
  String get savePrinterLabel;

  /// No description provided for @serverDefaultPrintFormatLabel.
  ///
  /// In en, this message translates to:
  /// **'Server default print format'**
  String get serverDefaultPrintFormatLabel;

  /// No description provided for @serverPrintFormatLabel.
  ///
  /// In en, this message translates to:
  /// **'Server print format'**
  String get serverPrintFormatLabel;

  /// No description provided for @printingLabel.
  ///
  /// In en, this message translates to:
  /// **'Printing...'**
  String get printingLabel;

  /// No description provided for @openSetupLabel.
  ///
  /// In en, this message translates to:
  /// **'Open Setup'**
  String get openSetupLabel;

  /// No description provided for @currentPrinterLabel.
  ///
  /// In en, this message translates to:
  /// **'Current Printer'**
  String get currentPrinterLabel;

  /// No description provided for @printerSetupLoadingMessage.
  ///
  /// In en, this message translates to:
  /// **'Printer setup is loading...'**
  String get printerSetupLoadingMessage;

  /// No description provided for @refreshPrinterStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Refresh Printer Status'**
  String get refreshPrinterStatusLabel;

  /// No description provided for @headerLabel.
  ///
  /// In en, this message translates to:
  /// **'Header'**
  String get headerLabel;

  /// No description provided for @subtitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtitle'**
  String get subtitleLabel;

  /// No description provided for @metadataLabel.
  ///
  /// In en, this message translates to:
  /// **'Metadata'**
  String get metadataLabel;

  /// No description provided for @footerLabel.
  ///
  /// In en, this message translates to:
  /// **'Footer'**
  String get footerLabel;

  /// No description provided for @totalsLabel.
  ///
  /// In en, this message translates to:
  /// **'Totals'**
  String get totalsLabel;

  /// No description provided for @receiptTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Receipt title'**
  String get receiptTitleLabel;

  /// No description provided for @footerLinesLabel.
  ///
  /// In en, this message translates to:
  /// **'Footer lines'**
  String get footerLinesLabel;

  /// No description provided for @labelLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get labelLabel;

  /// No description provided for @valueLabel.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get valueLabel;

  /// No description provided for @detailLinesLabel.
  ///
  /// In en, this message translates to:
  /// **'Detail lines'**
  String get detailLinesLabel;

  /// No description provided for @emphasizeThisRowLabel.
  ///
  /// In en, this message translates to:
  /// **'Emphasize this row'**
  String get emphasizeThisRowLabel;

  /// No description provided for @addRowLabel.
  ///
  /// In en, this message translates to:
  /// **'Add Row'**
  String get addRowLabel;

  /// No description provided for @addItemLabel.
  ///
  /// In en, this message translates to:
  /// **'Add Item'**
  String get addItemLabel;

  /// No description provided for @addTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Add Total'**
  String get addTotalLabel;

  /// No description provided for @printReceiptLabel.
  ///
  /// In en, this message translates to:
  /// **'Print Receipt'**
  String get printReceiptLabel;

  /// No description provided for @qtyLineLabel.
  ///
  /// In en, this message translates to:
  /// **'Qty label'**
  String get qtyLineLabel;

  /// No description provided for @amountLineLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount label'**
  String get amountLineLabel;

  /// No description provided for @standaloneReceiptPrintTitleRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a receipt title before printing.'**
  String get standaloneReceiptPrintTitleRequiredMessage;

  /// No description provided for @standaloneReceiptUnableToPrintMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to print the receipt right now.'**
  String get standaloneReceiptUnableToPrintMessage;

  /// No description provided for @standaloneReceiptPreparingToPrintMessage.
  ///
  /// In en, this message translates to:
  /// **'Preparing and sending receipt to printer...'**
  String get standaloneReceiptPreparingToPrintMessage;

  /// No description provided for @standaloneReceiptIntroMessage.
  ///
  /// In en, this message translates to:
  /// **'This is a standalone receipt builder. It does not depend on Sales Invoice data and prints directly using the saved printer setup.'**
  String get standaloneReceiptIntroMessage;

  /// No description provided for @standaloneReceiptCurrentPrinterDescription.
  ///
  /// In en, this message translates to:
  /// **'Direct print uses the saved setup. Change the printer once in Printer Setup if needed.'**
  String get standaloneReceiptCurrentPrinterDescription;

  /// No description provided for @standaloneReceiptHeaderDescription.
  ///
  /// In en, this message translates to:
  /// **'Main title and optional subtitle.'**
  String get standaloneReceiptHeaderDescription;

  /// No description provided for @standaloneReceiptMetadataDescription.
  ///
  /// In en, this message translates to:
  /// **'Label/value rows shown under the title.'**
  String get standaloneReceiptMetadataDescription;

  /// No description provided for @standaloneReceiptItemsDescription.
  ///
  /// In en, this message translates to:
  /// **'Each row prints as a receipt item.'**
  String get standaloneReceiptItemsDescription;

  /// No description provided for @standaloneReceiptTotalsDescription.
  ///
  /// In en, this message translates to:
  /// **'Summary rows shown near the bottom.'**
  String get standaloneReceiptTotalsDescription;

  /// No description provided for @standaloneReceiptFooterDescription.
  ///
  /// In en, this message translates to:
  /// **'One line per footer row.'**
  String get standaloneReceiptFooterDescription;

  /// No description provided for @standaloneReceiptDefaultSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a standalone receipt from this form.'**
  String get standaloneReceiptDefaultSubtitle;

  /// No description provided for @standaloneReceiptSampleInvoiceValue.
  ///
  /// In en, this message translates to:
  /// **'ACC-SINV-2026-0001'**
  String get standaloneReceiptSampleInvoiceValue;

  /// No description provided for @standaloneReceiptSampleCustomerValue.
  ///
  /// In en, this message translates to:
  /// **'Walk In'**
  String get standaloneReceiptSampleCustomerValue;

  /// No description provided for @standaloneReceiptSampleItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Sample item'**
  String get standaloneReceiptSampleItemTitle;

  /// No description provided for @standaloneReceiptSampleQuantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Qty 2 Nos'**
  String get standaloneReceiptSampleQuantityLabel;

  /// No description provided for @standaloneReceiptSampleAmountValue.
  ///
  /// In en, this message translates to:
  /// **'MMK 4,000.00'**
  String get standaloneReceiptSampleAmountValue;

  /// No description provided for @standaloneReceiptSampleItemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unit MMK 2,000.00'**
  String get standaloneReceiptSampleItemSubtitle;

  /// No description provided for @standaloneReceiptSampleTotalValue.
  ///
  /// In en, this message translates to:
  /// **'MMK 10,800.00'**
  String get standaloneReceiptSampleTotalValue;

  /// No description provided for @receiptTitleHint.
  ///
  /// In en, this message translates to:
  /// **'POS Receipt'**
  String get receiptTitleHint;

  /// No description provided for @subtitleHint.
  ///
  /// In en, this message translates to:
  /// **'ACC-SINV-2026-0001'**
  String get subtitleHint;

  /// No description provided for @footerLinesHint.
  ///
  /// In en, this message translates to:
  /// **'Thank you\nVisit again'**
  String get footerLinesHint;

  /// No description provided for @searchBatchItemsHintShort.
  ///
  /// In en, this message translates to:
  /// **'Search items...'**
  String get searchBatchItemsHintShort;

  /// No description provided for @standaloneReceiptDetailLinesHint.
  ///
  /// In en, this message translates to:
  /// **'One line per detail\nBatch B-001\nCashier: Shop1'**
  String get standaloneReceiptDetailLinesHint;

  /// No description provided for @standaloneReceiptRowNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Row {number}'**
  String standaloneReceiptRowNumberLabel(int number);

  /// No description provided for @standaloneReceiptItemNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Item {number}'**
  String standaloneReceiptItemNumberLabel(int number);

  /// No description provided for @standaloneReceiptTotalNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Total {number}'**
  String standaloneReceiptTotalNumberLabel(int number);

  /// No description provided for @removeRowLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove row'**
  String get removeRowLabel;

  /// No description provided for @removeItemLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get removeItemLabel;

  /// No description provided for @removeTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove total'**
  String get removeTotalLabel;

  /// No description provided for @bluetoothLabel.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get bluetoothLabel;

  /// No description provided for @usbLabel.
  ///
  /// In en, this message translates to:
  /// **'USB'**
  String get usbLabel;

  /// No description provided for @standaloneReceiptPrinterNotConfiguredMessage.
  ///
  /// In en, this message translates to:
  /// **'{interfaceLabel} printer is not configured yet.'**
  String standaloneReceiptPrinterNotConfiguredMessage(String interfaceLabel);

  /// No description provided for @standaloneReceiptPrinterSummaryMessage.
  ///
  /// In en, this message translates to:
  /// **'{interfaceLabel} printer: {printerName} ({paperSize})'**
  String standaloneReceiptPrinterSummaryMessage(
    String interfaceLabel,
    String printerName,
    String paperSize,
  );

  /// No description provided for @openPrinterSetupChooseUsbBeforePrintingMessage.
  ///
  /// In en, this message translates to:
  /// **'Open Printer Setup and choose a USB printer before printing.'**
  String get openPrinterSetupChooseUsbBeforePrintingMessage;

  /// No description provided for @openPrinterSetupChooseBluetoothBeforePrintingMessage.
  ///
  /// In en, this message translates to:
  /// **'Open Printer Setup and choose a Bluetooth printer before printing.'**
  String get openPrinterSetupChooseBluetoothBeforePrintingMessage;

  /// No description provided for @standaloneReceiptSentToPrinterMessage.
  ///
  /// In en, this message translates to:
  /// **'Receipt sent to {printerName}.'**
  String standaloneReceiptSentToPrinterMessage(String printerName);

  /// No description provided for @bluetoothReceiptPrintingNotSupportedMessage.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth receipt printing is not supported on this device.'**
  String get bluetoothReceiptPrintingNotSupportedMessage;

  /// No description provided for @bluetoothPermissionRequiredToPrintReceiptsMessage.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission is required to print receipts.'**
  String get bluetoothPermissionRequiredToPrintReceiptsMessage;

  /// No description provided for @locationPermissionRequiredToScanBluetoothPrintersMessage.
  ///
  /// In en, this message translates to:
  /// **'Location permission is required to scan nearby Bluetooth printers.'**
  String get locationPermissionRequiredToScanBluetoothPrintersMessage;

  /// No description provided for @bluetoothIsOffEnableAndTryAgainMessage.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is off. Please enable it and try again.'**
  String get bluetoothIsOffEnableAndTryAgainMessage;

  /// No description provided for @bluetoothPermissionDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth Permission Required'**
  String get bluetoothPermissionDeniedTitle;

  /// No description provided for @bluetoothPermissionDeniedMessage.
  ///
  /// In en, this message translates to:
  /// **'Nearby Devices permission was permanently denied. Please open App Settings and allow it to use Bluetooth printing.'**
  String get bluetoothPermissionDeniedMessage;

  /// No description provided for @bluetoothPermissionRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Nearby Devices permission is needed to scan for Bluetooth printers.'**
  String get bluetoothPermissionRequiredMessage;

  /// No description provided for @allowBluetoothAccessLabel.
  ///
  /// In en, this message translates to:
  /// **'Allow Bluetooth Access'**
  String get allowBluetoothAccessLabel;

  /// No description provided for @usbReceiptPrintingNotSupportedMessage.
  ///
  /// In en, this message translates to:
  /// **'USB receipt printing is not supported on this device.'**
  String get usbReceiptPrintingNotSupportedMessage;

  /// No description provided for @unableToConnectToPrinterMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect to {printerName}.'**
  String unableToConnectToPrinterMessage(String printerName);

  /// No description provided for @allowUsbAccessForPrinterThenTapPrintAgainMessage.
  ///
  /// In en, this message translates to:
  /// **'Allow USB access for {printerName}, then tap Print again.'**
  String allowUsbAccessForPrinterThenTapPrintAgainMessage(String printerName);

  /// No description provided for @unableToPrepareReceiptMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to prepare the receipt.'**
  String get unableToPrepareReceiptMessage;

  /// No description provided for @unableToPrepareUsbReceiptMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to prepare the USB receipt.'**
  String get unableToPrepareUsbReceiptMessage;

  /// No description provided for @receiptWasNotSentToPrinterMessage.
  ///
  /// In en, this message translates to:
  /// **'Receipt was not sent to the printer.'**
  String get receiptWasNotSentToPrinterMessage;

  /// No description provided for @unableToPrintReceiptMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to print the receipt.'**
  String get unableToPrintReceiptMessage;

  /// No description provided for @unableToPrintUsbReceiptMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to print the USB receipt.'**
  String get unableToPrintUsbReceiptMessage;

  /// No description provided for @salesInvoiceLoadingInvoiceDetailsForPrintingMessage.
  ///
  /// In en, this message translates to:
  /// **'Loading invoice details for printing...'**
  String get salesInvoiceLoadingInvoiceDetailsForPrintingMessage;

  /// No description provided for @salesInvoiceUnableToLoadInvoiceDetailsForPrintingMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to load invoice details for printing.'**
  String get salesInvoiceUnableToLoadInvoiceDetailsForPrintingMessage;

  /// No description provided for @salesInvoicePreparingPdfForSharingMessage.
  ///
  /// In en, this message translates to:
  /// **'Preparing the PDF file for sharing...'**
  String get salesInvoicePreparingPdfForSharingMessage;

  /// No description provided for @salesInvoicePreparingPdfForPrintingMessage.
  ///
  /// In en, this message translates to:
  /// **'Preparing the PDF and sending it to the printer...'**
  String get salesInvoicePreparingPdfForPrintingMessage;

  /// No description provided for @salesInvoiceChooseThermalReceiptFormatTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Thermal Receipt Format'**
  String get salesInvoiceChooseThermalReceiptFormatTitle;

  /// No description provided for @salesInvoiceThermalReceiptFormatDescription.
  ///
  /// In en, this message translates to:
  /// **'Only server-allowed receipt formats are shown for this Bluetooth printer.'**
  String get salesInvoiceThermalReceiptFormatDescription;

  /// No description provided for @salesInvoicePreparingFastBluetoothReceiptMessage.
  ///
  /// In en, this message translates to:
  /// **'Preparing the fast receipt and sending it to the Bluetooth printer...'**
  String get salesInvoicePreparingFastBluetoothReceiptMessage;

  /// No description provided for @salesInvoicePreparingBluetoothReceiptMessage.
  ///
  /// In en, this message translates to:
  /// **'Preparing the receipt and sending it to the Bluetooth printer...'**
  String get salesInvoicePreparingBluetoothReceiptMessage;

  /// No description provided for @salesInvoiceUnableToPrepareFastThermalReceiptMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to prepare the fast thermal receipt.'**
  String get salesInvoiceUnableToPrepareFastThermalReceiptMessage;

  /// No description provided for @salesInvoiceSavedPrinterShownBelowMessage.
  ///
  /// In en, this message translates to:
  /// **'Saved printer shown below. Refresh to search nearby printers.'**
  String get salesInvoiceSavedPrinterShownBelowMessage;

  /// No description provided for @salesInvoiceChooseUsbReceiptFormatTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose USB Receipt Format'**
  String get salesInvoiceChooseUsbReceiptFormatTitle;

  /// No description provided for @salesInvoiceUsbReceiptFormatDescription.
  ///
  /// In en, this message translates to:
  /// **'Only server-allowed receipt formats are shown for this USB printer.'**
  String get salesInvoiceUsbReceiptFormatDescription;

  /// No description provided for @salesInvoicePreparingFastUsbReceiptMessage.
  ///
  /// In en, this message translates to:
  /// **'Preparing the fast receipt and sending it to the USB printer...'**
  String get salesInvoicePreparingFastUsbReceiptMessage;

  /// No description provided for @salesInvoicePreparingUsbReceiptMessage.
  ///
  /// In en, this message translates to:
  /// **'Preparing the receipt and sending it to the USB printer...'**
  String get salesInvoicePreparingUsbReceiptMessage;

  /// No description provided for @salesInvoiceUnableToPrepareFastUsbReceiptMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to prepare the fast USB receipt.'**
  String get salesInvoiceUnableToPrepareFastUsbReceiptMessage;

  /// No description provided for @openPrinterSetupChoosePrinterBeforePrintingMessage.
  ///
  /// In en, this message translates to:
  /// **'Open Printer Setup and choose a printer before printing.'**
  String get openPrinterSetupChoosePrinterBeforePrintingMessage;

  /// No description provided for @choosePrintFormatTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Print Format'**
  String get choosePrintFormatTitle;

  /// No description provided for @useServerPrintFormatForSalesInvoiceDescription.
  ///
  /// In en, this message translates to:
  /// **'Use a server print format for this sales invoice.'**
  String get useServerPrintFormatForSalesInvoiceDescription;

  /// No description provided for @salesInvoiceSubmitFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext could not submit this Sales Invoice. Please review stock, payments, receivable account, and tax/company setup.'**
  String get salesInvoiceSubmitFailedMessage;

  /// No description provided for @salesInvoiceCancelFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext could not cancel this Sales Invoice. It may be linked to stock, payments, or accounting entries.'**
  String get salesInvoiceCancelFailedMessage;

  /// No description provided for @salesInvoiceDeleteFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext could not delete this Sales Invoice. Only draft or cancelled invoices can be deleted, and linked records must be removed first.'**
  String get salesInvoiceDeleteFailedMessage;

  /// No description provided for @salesInvoiceMissingReceivableAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'Sales Invoice is missing a receivable account. Please review the receivable account setup.'**
  String get salesInvoiceMissingReceivableAccountMessage;

  /// No description provided for @salesInvoiceRejectedByErpnextMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext rejected Sales Invoice. Please check currency, item price/rate, POS payment details, receivable account, and tax/company setup.'**
  String get salesInvoiceRejectedByErpnextMessage;

  /// No description provided for @purchaseInvoiceSubmitFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext could not submit this Purchase Invoice. Please review supplier, warehouse, stock receipt dependencies, and payable account setup.'**
  String get purchaseInvoiceSubmitFailedMessage;

  /// No description provided for @purchaseInvoiceCancelFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext could not cancel this Purchase Invoice. It may be linked to stock, payments, or accounting entries.'**
  String get purchaseInvoiceCancelFailedMessage;

  /// No description provided for @purchaseInvoiceDeleteFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext could not delete this Purchase Invoice. Only draft or cancelled invoices can be deleted, and linked records must be removed first.'**
  String get purchaseInvoiceDeleteFailedMessage;

  /// No description provided for @purchaseInvoiceMissingPayableAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'Purchase Invoice is missing a payable account. Please review the payable account setup.'**
  String get purchaseInvoiceMissingPayableAccountMessage;

  /// No description provided for @purchaseInvoiceRejectedByErpnextMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext rejected Purchase Invoice. Please check supplier, company defaults, payable account, warehouse, currency, and item lines.'**
  String get purchaseInvoiceRejectedByErpnextMessage;

  /// No description provided for @purchaseInvoiceBuyingSettingsRequirePurchaseOrderMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext Buying Settings require a Purchase Order before Purchase Invoice creation.'**
  String get purchaseInvoiceBuyingSettingsRequirePurchaseOrderMessage;

  /// No description provided for @purchaseInvoiceBuyingSettingsRequirePurchaseReceiptMessage.
  ///
  /// In en, this message translates to:
  /// **'ERPNext Buying Settings require a Purchase Receipt before Purchase Invoice creation.'**
  String get purchaseInvoiceBuyingSettingsRequirePurchaseReceiptMessage;

  /// No description provided for @batchesTitle.
  ///
  /// In en, this message translates to:
  /// **'Batches'**
  String get batchesTitle;

  /// No description provided for @batchDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Batch Detail'**
  String get batchDetailTitle;

  /// No description provided for @createBatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Batch'**
  String get createBatchTitle;

  /// No description provided for @editBatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Batch'**
  String get editBatchTitle;

  /// No description provided for @batchIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Batch ID'**
  String get batchIdLabel;

  /// No description provided for @manufacturingDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Manufacturing Date'**
  String get manufacturingDateLabel;

  /// No description provided for @searchBatchIdOrItemHint.
  ///
  /// In en, this message translates to:
  /// **'Search by batch ID or item...'**
  String get searchBatchIdOrItemHint;

  /// No description provided for @failedToLoadBatchesMessage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load batches'**
  String get failedToLoadBatchesMessage;

  /// No description provided for @noBatchesMatchCurrentSearchMessage.
  ///
  /// In en, this message translates to:
  /// **'No batches match the current search.'**
  String get noBatchesMatchCurrentSearchMessage;

  /// No description provided for @noBatchesFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No batches found. Tap Add to create your first batch.'**
  String get noBatchesFoundMessage;

  /// No description provided for @deleteBatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Batch'**
  String get deleteBatchTitle;

  /// No description provided for @deleteBatchConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete {batchId}?'**
  String deleteBatchConfirmationMessage(String batchId);

  /// No description provided for @batchDeletedMessage.
  ///
  /// In en, this message translates to:
  /// **'Batch deleted.'**
  String get batchDeletedMessage;

  /// No description provided for @batchCreatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Batch created.'**
  String get batchCreatedMessage;

  /// No description provided for @batchUpdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Batch updated.'**
  String get batchUpdatedMessage;

  /// No description provided for @batchIdRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Batch ID is required.'**
  String get batchIdRequiredMessage;

  /// No description provided for @itemRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Item is required.'**
  String get itemRequiredMessage;

  /// No description provided for @manufacturingDateMustBeValidMessage.
  ///
  /// In en, this message translates to:
  /// **'Manufacturing Date must be a valid date.'**
  String get manufacturingDateMustBeValidMessage;

  /// No description provided for @expiryDateMustBeValidMessage.
  ///
  /// In en, this message translates to:
  /// **'Expiry Date must be a valid date.'**
  String get expiryDateMustBeValidMessage;

  /// No description provided for @searchBatchItemsHint.
  ///
  /// In en, this message translates to:
  /// **'Search items...'**
  String get searchBatchItemsHint;

  /// No description provided for @mfgLabel.
  ///
  /// In en, this message translates to:
  /// **'MFG'**
  String get mfgLabel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'my'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'my':
      return AppLocalizationsMy();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
