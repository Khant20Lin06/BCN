import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../sales_invoice_pdf_service.dart';

Future<ServerPrintFormatOption?> showServerPrintFormatPickerSheet(
  BuildContext context, {
  required List<ServerPrintFormatOption> printFormats,
  String? title,
  String? description,
  String? selectedServerValue,
}) {
  return showModalBottomSheet<ServerPrintFormatOption>(
    context: context,
    showDragHandle: true,
    builder: (BuildContext context) {
      final ThemeData theme = Theme.of(context);
      final AppLocalizations l10n = AppLocalizations.of(context)!;
      final String resolvedTitle = title ?? l10n.choosePrintFormatTitle;
      final String resolvedDescription =
          description ?? l10n.useServerPrintFormatForSalesInvoiceDescription;

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      resolvedTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      resolvedDescription,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: printFormats.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (BuildContext context, int index) {
                    final ServerPrintFormatOption format = printFormats[index];
                    return ListTile(
                      leading: Icon(
                        format.serverValue == null
                            ? Icons.description_outlined
                            : Icons.print_outlined,
                      ),
                      title: Text(
                        format.serverValue == null
                            ? l10n.standardFormatLabel
                            : format.label,
                      ),
                      subtitle: Text(
                        format.serverValue == null
                            ? l10n.serverDefaultPrintFormatLabel
                            : l10n.serverPrintFormatLabel,
                      ),
                      trailing:
                          ((format.serverValue ?? '') ==
                                  (selectedServerValue ?? ''))
                              ? const Icon(Icons.check_circle_outline_rounded)
                              : null,
                      onTap: () => Navigator.of(context).pop(format),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
