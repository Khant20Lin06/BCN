import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/suppliers_controller.dart';

class SupplierFormPage extends ConsumerStatefulWidget {
  const SupplierFormPage({super.key, this.supplierId});

  final String? supplierId;

  bool get isEdit => supplierId != null;

  @override
  ConsumerState<SupplierFormPage> createState() => _SupplierFormPageState();
}

class _SupplierFormPageState extends ConsumerState<SupplierFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _supplierIdController;
  late final TextEditingController _supplierNameController;
  late final TextEditingController _supplierGroupController;

  List<String> _supplierGroupOptions = const <String>[];
  String? _selectedSupplierGroup;
  bool _loading = false;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _supplierIdController = TextEditingController();
    _supplierNameController = TextEditingController();
    _supplierGroupController = TextEditingController();
    _loading = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _supplierIdController.dispose();
    _supplierNameController.dispose();
    _supplierGroupController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final SuppliersController controller = ref.read(
      suppliersControllerProvider.notifier,
    );

    List<String> supplierGroups = const <String>[];
    String? errorMessage;

    try {
      supplierGroups = await controller.fetchSupplierGroups();
    } catch (_) {
      supplierGroups = const <String>[];
    }

    String supplierId = '';
    String supplierName = '';
    String supplierGroup = '';

    if (widget.isEdit) {
      try {
        final supplier = await controller.getSupplierDetail(widget.supplierId!);
        supplierId = supplier.id;
        supplierName = supplier.supplierName;
        supplierGroup = supplier.supplierGroup.trim();
      } catch (error) {
        errorMessage = error.toString();
      }
    }

    if (!mounted) {
      return;
    }

    final List<String> mergedGroups = _mergeWithCurrent(
      supplierGroups,
      supplierGroup,
    );

    setState(() {
      _supplierGroupOptions = mergedGroups;

      if (widget.isEdit && errorMessage == null) {
        _supplierIdController.text = supplierId;
        _supplierNameController.text = supplierName;
        _supplierGroupController.text = supplierGroup;
      }

      if (widget.isEdit &&
          _supplierGroupController.text.trim().isEmpty &&
          _supplierGroupOptions.isNotEmpty) {
        _supplierGroupController.text = _supplierGroupOptions.first;
      }

      _selectedSupplierGroup = _supplierGroupController.text.trim().isEmpty
          ? null
          : _supplierGroupController.text.trim();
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
              .read(suppliersControllerProvider.notifier)
              .updateSupplier(
                id: widget.supplierId!,
                supplierName: _supplierNameController.text,
                supplierGroup: _supplierGroupController.text,
              )
        : await ref
              .read(suppliersControllerProvider.notifier)
              .createSupplier(
                supplierId: _supplierIdController.text,
                supplierName: _supplierNameController.text,
                supplierGroup: _supplierGroupController.text,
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

    context.showAppSuccess(
      widget.isEdit ? 'Supplier updated.' : 'Supplier created.',
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.suppliers,
      isEdit: widget.isEdit,
    );
    final bool isBusy = _loading || _submitting;

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            children: <Widget>[
              IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.isEdit ? 'Edit Supplier' : 'Create Supplier',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              FilledButton(
                onPressed: canSubmit && !isBusy ? _save : null,
                child: isBusy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save'),
              ),
            ],
          ),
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
                            const _FieldLabel(
                              label: 'Supplier Code (optional)',
                            ),
                            TextFormField(
                              controller: _supplierIdController,
                              decoration: const InputDecoration(
                                hintText: 'Auto generated if blank',
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          const _FieldLabel(label: 'Supplier Name *'),
                          TextFormField(
                            controller: _supplierNameController,
                            decoration: const InputDecoration(
                              hintText: 'Supplier legal name',
                            ),
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Supplier name is required';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          const _FieldLabel(label: 'Supplier Group *'),
                          if (_supplierGroupOptions.isNotEmpty)
                            DropdownButtonFormField<String>(
                              key: ValueKey<String>(
                                'group-${_selectedSupplierGroup ?? ''}-${_supplierGroupOptions.length}',
                              ),
                              initialValue: _selectedSupplierGroup,
                              decoration: const InputDecoration(),
                              items: _supplierGroupOptions
                                  .map(
                                    (String value) => DropdownMenuItem<String>(
                                      value: value,
                                      child: Text(value),
                                    ),
                                  )
                                  .toList(growable: false),
                              onChanged: isBusy
                                  ? null
                                  : (String? value) {
                                      setState(() {
                                        _selectedSupplierGroup = value;
                                        _supplierGroupController.text =
                                            (value ?? '').trim();
                                      });
                                    },
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Supplier group is required';
                                }
                                return null;
                              },
                            )
                          else
                            TextFormField(
                              controller: _supplierGroupController,
                              decoration: const InputDecoration(
                                hintText: 'Supplier group',
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Supplier group is required';
                                }
                                return null;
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

  List<String> _mergeWithCurrent(List<String> source, String currentValue) {
    final String normalizedCurrent = currentValue.trim();
    if (normalizedCurrent.isEmpty || source.contains(normalizedCurrent)) {
      return source;
    }
    return <String>[normalizedCurrent, ...source];
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          letterSpacing: 1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
