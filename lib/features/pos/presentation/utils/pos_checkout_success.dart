import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../sales_invoices/presentation/controllers/print_action_coordinator.dart';
import '../../../sales_invoices/presentation/utils/sales_invoice_print_actions.dart';

Future<void> showSalesInvoiceSuccessAndReturnToPos(
  BuildContext context,
  WidgetRef ref, {
  required String invoiceId,
  bool closeCurrentSheet = false,
}) async {
  final GoRouter router = GoRouter.of(context);
  final Future<void> preparePrintSetup = ref
      .read(printActionCoordinatorProvider)
      .prepareSavedSetupForId(context, salesInvoiceId: invoiceId);
  await Future.any(<Future<void>>[
    preparePrintSetup,
    Future<void>.delayed(const Duration(milliseconds: 450)),
  ]);
  if (!context.mounted) {
    return;
  }
  final bool shouldPrint =
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Successful'),
            content: const Text('Do you want to print it now?'),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('No'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Yes'),
              ),
            ],
          );
        },
      ) ??
      false;
  if (!context.mounted) {
    return;
  }

  if (shouldPrint) {
    await showSalesInvoicePrintActionsForId(
      context,
      ref,
      salesInvoiceId: invoiceId,
    );
    if (!context.mounted) {
      return;
    }
  }

  if (closeCurrentSheet) {
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    }
  }
  router.go('/pos');
}
