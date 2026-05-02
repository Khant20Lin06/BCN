import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/item_groups_controller.dart';

class ItemGroupFormPage extends ConsumerStatefulWidget {
  const ItemGroupFormPage({super.key, this.itemGroupId});

  final String? itemGroupId;

  bool get isEdit => itemGroupId != null;

  @override
  ConsumerState<ItemGroupFormPage> createState() => _ItemGroupFormPageState();
}

class _ItemGroupFormPageState extends ConsumerState<ItemGroupFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _itemGroupNameController;
  late final TextEditingController _parentItemGroupController;

  List<String> _parentOptions = const <String>[];
  bool _isGroup = false;
  bool _loading = false;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _itemGroupNameController = TextEditingController();
    _parentItemGroupController = TextEditingController();
    _loading = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _itemGroupNameController.dispose();
    _parentItemGroupController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final ItemGroupsController controller = ref.read(
      itemGroupsControllerProvider.notifier,
    );

    List<String> parentGroups = const <String>[];
    String? errorMessage;

    try {
      parentGroups = await controller.fetchParentItemGroups();
    } catch (_) {
      parentGroups = const <String>[];
    }

    String itemGroupId = '';
    String itemGroupName = '';
    String parentItemGroup = '';
    bool isGroup = false;

    if (widget.isEdit) {
      try {
        final itemGroup = await controller.getItemGroupDetail(
          widget.itemGroupId!,
        );
        itemGroupId = itemGroup.id;
        itemGroupName = itemGroup.itemGroupName;
        parentItemGroup = itemGroup.parentItemGroup.trim();
        isGroup = itemGroup.isGroup;
      } catch (error) {
        errorMessage = error.toString();
      }
    }

    if (!mounted) {
      return;
    }

    final List<String> filteredParents = _mergeParentOptions(
      parentGroups,
      currentParent: parentItemGroup,
      currentId: itemGroupId,
    );

    setState(() {
      _parentOptions = filteredParents;

      if (widget.isEdit && errorMessage == null) {
        _itemGroupNameController.text = itemGroupName;
        _parentItemGroupController.text = parentItemGroup;
        _isGroup = isGroup;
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
              .read(itemGroupsControllerProvider.notifier)
              .updateItemGroup(
                id: widget.itemGroupId!,
                itemGroupName: _itemGroupNameController.text,
                parentItemGroup: _parentItemGroupController.text,
                isGroup: _isGroup,
              )
        : await ref
              .read(itemGroupsControllerProvider.notifier)
              .createItemGroup(
                itemGroupName: _itemGroupNameController.text,
                parentItemGroup: _parentItemGroupController.text,
                isGroup: _isGroup,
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
        ? l10n.updatedSuccessfullyMessage(l10n.itemGroupLabel)
        : l10n.createdSuccessfullyMessage(l10n.itemGroupLabel));
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.itemGroups,
      isEdit: widget.isEdit,
    );
    final bool isBusy = _loading || _submitting;

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? l10n.editTitle(l10n.itemGroupLabel)
              : l10n.createTitle(l10n.itemGroupLabel),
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
                          AppFieldLabel(label: '${l10n.itemGroupNameLabel} *'),
                          AppHoverClearTextFormField(
                            controller: _itemGroupNameController,
                            decoration: InputDecoration(
                              hintText: l10n.itemGroupNameLabel,
                            ),
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.fieldRequiredMessage(
                                  l10n.itemGroupNameLabel,
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          AppFieldLabel(label: l10n.parentItemGroupLabel),
                          if (_parentOptions.isNotEmpty)
                            AppSearchableMenuField(
                              controller: _parentItemGroupController,
                              hintText: l10n.parentItemGroupLabel,
                              options: _parentOptions,
                              onSelected: isBusy
                                  ? null
                                  : (String? value) {
                                      setState(() {
                                        _parentItemGroupController.text =
                                            (value ?? '').trim();
                                      });
                                    },
                            )
                          else
                            AppHoverClearTextFormField(
                              controller: _parentItemGroupController,
                              decoration: InputDecoration(
                                hintText: l10n.parentItemGroupLabel,
                              ),
                            ),
                          const SizedBox(height: 14),
                          AppFormSwitchTile(
                            title: l10n.isGroupLabel,
                            subtitle: l10n.itemGroupIsGroupHint,
                            value: _isGroup,
                            onChanged: isBusy
                                ? null
                                : (bool value) {
                                    setState(() {
                                      _isGroup = value;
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

  List<String> _mergeParentOptions(
    List<String> source, {
    required String currentParent,
    required String currentId,
  }) {
    final Set<String> values = source
        .where((String value) => value.trim().isNotEmpty)
        .toSet();
    if (currentParent.trim().isNotEmpty) {
      values.add(currentParent.trim());
    }
    values.remove(currentId.trim());
    final List<String> sorted = values.toList(growable: false);
    sorted.sort(
      (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );
      return sorted;
  }
}
