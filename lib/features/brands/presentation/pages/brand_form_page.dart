import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/brand_entity.dart';
import '../controllers/brands_controller.dart';

class BrandFormPage extends ConsumerStatefulWidget {
  const BrandFormPage({super.key, this.brandId});

  final String? brandId;

  bool get isEdit => brandId != null;

  @override
  ConsumerState<BrandFormPage> createState() => _BrandFormPageState();
}

class _BrandFormPageState extends ConsumerState<BrandFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _brandNameController;
  late final TextEditingController _descriptionController;

  bool _loading = false;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _brandNameController = TextEditingController();
    _descriptionController = TextEditingController();
    _loading = widget.isEdit;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _brandNameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    if (!widget.isEdit) {
      return;
    }

    String? errorMessage;
    BrandEntity? brand;

    try {
      brand = await ref
          .read(brandsControllerProvider.notifier)
          .getBrandDetail(widget.brandId!);
    } catch (error) {
      errorMessage = error.toString();
    }

    if (!mounted) {
      return;
    }

    setState(() {
      if (brand != null) {
        _brandNameController.text = brand.brandName;
        _descriptionController.text = brand.description;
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
              .read(brandsControllerProvider.notifier)
              .updateBrand(
                id: widget.brandId!,
                brandName: _brandNameController.text,
                description: _descriptionController.text,
              )
        : await ref
              .read(brandsControllerProvider.notifier)
              .createBrand(
                brandName: _brandNameController.text,
                description: _descriptionController.text,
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
        ? l10n.updatedSuccessfullyMessage(l10n.brandLabel)
        : l10n.createdSuccessfullyMessage(l10n.brandLabel));
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.brands,
      isEdit: widget.isEdit,
    );
    final bool isBusy = _loading || _submitting;

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? l10n.editTitle(l10n.brandLabel)
              : l10n.createTitle(l10n.brandLabel),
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
                          AppFieldLabel(label: '${l10n.brandNameLabel} *'),
                          AppHoverClearTextFormField(
                            controller: _brandNameController,
                            decoration: InputDecoration(
                              hintText: l10n.brandNameLabel,
                            ),
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.fieldRequiredMessage(
                                  l10n.brandNameLabel,
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: l10n.descriptionLabel),
                          AppHoverClearTextFormField(
                            controller: _descriptionController,
                            minLines: 3,
                            maxLines: 5,
                            decoration: InputDecoration(
                              hintText: l10n.descriptionLabel,
                            ),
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
}
