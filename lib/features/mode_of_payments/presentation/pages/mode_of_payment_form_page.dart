import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/mode_of_payments_controller.dart';

class ModeOfPaymentFormPage extends ConsumerStatefulWidget {
  const ModeOfPaymentFormPage({super.key, this.modeOfPaymentId});

  final String? modeOfPaymentId;

  bool get isEdit => modeOfPaymentId != null;

  @override
  ConsumerState<ModeOfPaymentFormPage> createState() =>
      _ModeOfPaymentFormPageState();
}

class _ModeOfPaymentFormPageState extends ConsumerState<ModeOfPaymentFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _idController;
  late final TextEditingController _typeController;

  List<String> _typeOptions = const <String>[];

  bool _enabled = true;
  bool _loading = false;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _idController = TextEditingController();
    _typeController = TextEditingController();
    _loading = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _idController.dispose();
    _typeController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final ModeOfPaymentsController controller = ref.read(
      modeOfPaymentsControllerProvider.notifier,
    );
    String? errorMessage;

    String id = '';
    String type = '';
    bool enabled = true;

    if (widget.isEdit) {
      try {
        final modeOfPayment = await controller.getModeOfPaymentDetail(
          widget.modeOfPaymentId!,
        );
        id = modeOfPayment.id;
        type = modeOfPayment.type;
        enabled = modeOfPayment.enabled;
      } catch (error) {
        errorMessage = error.toString();
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _typeOptions = _mergeWithCurrent(kModeOfPaymentTypes, type);

      if (widget.isEdit && errorMessage == null) {
        _idController.text = id;
        _typeController.text = type;
        _enabled = enabled;
      }

      _loading = false;
      _errorMessage = errorMessage;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    final failure = widget.isEdit
        ? await ref
              .read(modeOfPaymentsControllerProvider.notifier)
              .updateModeOfPayment(
                id: widget.modeOfPaymentId!,
                type: _typeController.text,
                enabled: _enabled,
              )
        : await ref
              .read(modeOfPaymentsControllerProvider.notifier)
              .createModeOfPayment(
                id: _idController.text,
                type: _typeController.text,
                enabled: _enabled,
              );

    if (!mounted) {
      return;
    }

    setState(() {
      _submitting = false;
    });

    if (failure != null) {
      context.showAppFailure(failure);
      return;
    }

    final AppLocalizations l10n = AppLocalizations.of(context)!;
    context.showAppSuccess(widget.isEdit
        ? l10n.updatedSuccessfullyMessage(l10n.modeOfPaymentLabel)
        : l10n.createdSuccessfullyMessage(l10n.modeOfPaymentLabel));
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.modeOfPayments,
      isEdit: widget.isEdit,
    );
    final bool isBusy = _loading || _submitting;

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? l10n.editTitle(l10n.modeOfPaymentLabel)
              : l10n.createTitle(l10n.modeOfPaymentLabel),
          busy: isBusy,
          canSubmit: canSubmit,
          onBack: () => context.pop(),
          onSave: _save,
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  child: IgnorePointer(
                    ignoring: !canSubmit || isBusy,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (_errorMessage != null)
                            AppLoadErrorReporter(
                              message: _errorMessage!,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            ),
                          if (!widget.isEdit) ...<Widget>[
                            AppFieldLabel(
                              label: '${l10n.modeOfPaymentLabel} *',
                            ),
                            AppHoverClearTextFormField(
                              controller: _idController,
                              decoration: InputDecoration(
                                hintText: l10n.modeOfPaymentLabel,
                              ),
                              validator: _required(
                                l10n.modeOfPaymentRequiredMessage,
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          AppFieldLabel(label: '${l10n.typeLabel} *'),
                          AppSearchableMenuField(
                            controller: _typeController,
                            hintText: l10n.paymentTypeHint,
                            options: _typeOptions,
                            validator: _required(
                              l10n.fieldRequiredMessage(l10n.typeLabel),
                            ),
                            onSelected: isBusy
                                ? null
                                : (String? value) {
                                    setState(() {
                                      _typeController.text = (value ?? '').trim();
                                    });
                                  },
                          ),
                          const SizedBox(height: 14),
                          AppFormSwitchTile(
                            title: l10n.enabledLabel,
                            subtitle: l10n.disableModeOfPaymentHint,
                            value: _enabled,
                            onChanged: isBusy
                                ? null
                                : (bool value) {
                                    setState(() {
                                      _enabled = value;
                                    });
                                  },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  String? Function(String?) _required(String message) {
    return (String? value) {
      if (value == null || value.trim().isEmpty) {
        return message;
      }
      return null;
    };
  }

  List<String> _mergeWithCurrent(List<String> source, String currentValue) {
    final String normalizedCurrent = currentValue.trim();
    if (normalizedCurrent.isEmpty || source.contains(normalizedCurrent)) {
      return source;
    }
    return <String>[normalizedCurrent, ...source];
  }
}
