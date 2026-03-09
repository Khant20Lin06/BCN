import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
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
  String? _selectedParent;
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

      _selectedParent = _parentItemGroupController.text.trim().isEmpty
          ? null
          : _parentItemGroupController.text.trim();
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

    context.showAppSuccess(
      widget.isEdit ? 'Item group updated.' : 'Item group created.',
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider).session;
    final bool canSubmit = AppPermissionResolver.canSubmitForm(
      session,
      AppModule.itemGroups,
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
                  widget.isEdit ? 'Edit Item Group' : 'Create Item Group',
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
                          const _FieldLabel(label: 'Item Group Name *'),
                          TextFormField(
                            controller: _itemGroupNameController,
                            decoration: const InputDecoration(
                              hintText: 'Finished Goods',
                            ),
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Item group name is required';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          const _FieldLabel(label: 'Parent Item Group'),
                          if (_parentOptions.isNotEmpty)
                            DropdownButtonFormField<String>(
                              key: ValueKey<String>(
                                'parent-${_selectedParent ?? ''}-${_parentOptions.length}',
                              ),
                              initialValue: _selectedParent,
                              decoration: const InputDecoration(),
                              items: _parentOptions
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
                                        _selectedParent = value;
                                        _parentItemGroupController.text =
                                            (value ?? '').trim();
                                      });
                                    },
                            )
                          else
                            TextFormField(
                              controller: _parentItemGroupController,
                              decoration: const InputDecoration(
                                hintText: 'Parent item group',
                              ),
                            ),
                          const SizedBox(height: 14),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            value: _isGroup,
                            onChanged: isBusy
                                ? null
                                : (bool value) {
                                    setState(() {
                                      _isGroup = value;
                                    });
                                  },
                            title: const Text('Is Group'),
                            subtitle: const Text(
                              'Enable this if the entry should contain child groups.',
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
