import 'package:flutter/material.dart';

import '../sales_invoice_pdf_service.dart';

Future<ServerPrintFormatOption?> showServerPrintFormatPickerSheet(
  BuildContext context, {
  required List<ServerPrintFormatOption> printFormats,
  String title = 'Choose Print Format',
  String description = 'Use a server print format for this sales invoice.',
  String? selectedServerValue,
}) {
  return showModalBottomSheet<ServerPrintFormatOption>(
    context: context,
    showDragHandle: true,
    builder: (BuildContext context) {
      final ThemeData theme = Theme.of(context);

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
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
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
                      title: Text(format.label),
                      subtitle: Text(
                        format.serverValue == null
                            ? 'Server default print format'
                            : 'Server print format',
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
