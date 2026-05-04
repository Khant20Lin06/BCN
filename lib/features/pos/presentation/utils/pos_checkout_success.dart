import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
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
  final AppLocalizations l10n = AppLocalizations.of(context)!;
  final bool shouldPrint =
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text(l10n.posCheckoutSuccessTitle),
            content: Text(l10n.posCheckoutPrintNowPromptMessage),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.noLabel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.yesLabel),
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
