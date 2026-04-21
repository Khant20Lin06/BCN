import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/sales_invoice_entity.dart';
import '../controllers/print_action_coordinator.dart';

Future<void> showSalesInvoicePrintActions(
  BuildContext context,
  WidgetRef ref, {
  required SalesInvoiceEntity invoice,
}) {
  return ref
      .read(printActionCoordinatorProvider)
      .printWithSavedSetup(context, invoice: invoice);
}

Future<void> showSalesInvoicePrintActionsForId(
  BuildContext context,
  WidgetRef ref, {
  required String salesInvoiceId,
}) {
  return ref
      .read(printActionCoordinatorProvider)
      .printWithSavedSetupForId(context, salesInvoiceId: salesInvoiceId);
}
