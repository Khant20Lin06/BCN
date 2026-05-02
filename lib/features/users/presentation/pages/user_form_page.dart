import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/widgets/app_form_components.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/users_controller.dart';

class UserFormPage extends ConsumerStatefulWidget {
  const UserFormPage({super.key, this.userId, this.isProfileMode = false});

  final String? userId;
  final bool isProfileMode;

  bool get isEdit => userId != null;

  @override
  ConsumerState<UserFormPage> createState() => _UserFormPageState();
}

class _UserFormPageState extends ConsumerState<UserFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _emailController;
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late final ImagePicker _imagePicker;

  bool _enabled = true;
  bool _obscurePassword = true;
  bool _loading = false;
  bool _submitting = false;
  bool _uploadingImage = false;
  String? _errorMessage;
  String? _existingImage;
  String? _pickedImagePath;
  bool _removeImage = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _firstNameController = TextEditingController();
    _lastNameController = TextEditingController();
    _usernameController = TextEditingController();
    _passwordController = TextEditingController();
    _imagePicker = ImagePicker();

    if (widget.isEdit) {
      _loading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadDetail());
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    try {
      final user = await ref
          .read(usersControllerProvider.notifier)
          .getUserDetail(widget.userId!);

      if (!mounted) {
        return;
      }
      setState(() {
        _emailController.text = user.email;
        _firstNameController.text = user.firstName;
        _lastNameController.text = user.lastName;
        _usernameController.text = user.username;
        _existingImage = user.userImage;
        _enabled = user.enabled;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _errorMessage = error.toString();
      });
    }
  }

  Future<void> _pickImage() async {
    final XFile? picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (!mounted || picked == null) {
      return;
    }

    setState(() {
      _pickedImagePath = picked.path;
      _removeImage = false;
    });
  }

  void _onRemoveImage() {
    setState(() {
      _pickedImagePath = null;
      _existingImage = null;
      _removeImage = true;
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

    final controller = ref.read(usersControllerProvider.notifier);
    String? userImage;

    if (_pickedImagePath != null) {
      setState(() {
        _uploadingImage = true;
      });

      final upload = await controller.uploadUserImage(
        filePath: _pickedImagePath!,
        userId: widget.userId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _uploadingImage = false;
      });

      final uploadFailure = upload.leftOrNull;
      if (uploadFailure != null) {
        setState(() {
          _submitting = false;
        });
        context.showAppFailure(uploadFailure);
        return;
      }
      userImage = upload.rightOrNull;
    } else if (_removeImage) {
      userImage = '';
    }

    final failure = widget.isEdit
        ? await controller.updateUser(
            id: widget.userId!,
            email: _emailController.text,
            firstName: _firstNameController.text,
            lastName: _lastNameController.text,
            username: _usernameController.text,
            enabled: _enabled,
            password: _passwordController.text,
            userImage: userImage,
          )
        : await controller.createUser(
            email: _emailController.text,
            firstName: _firstNameController.text,
            lastName: _lastNameController.text,
            username: _usernameController.text,
            enabled: _enabled,
            password: _passwordController.text,
            userImage: userImage,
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
    context.showAppSuccess(
      widget.isEdit
          ? (widget.isProfileMode
                ? l10n.profileUpdatedMessage
                : l10n.updatedSuccessfullyMessage(l10n.userLabel))
          : l10n.createdSuccessfullyMessage(l10n.userLabel),
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool isBusy = _loading || _submitting || _uploadingImage;
    final bool canSubmit =
        !widget.isProfileMode ||
        AppPermissionResolver.canSubmitForm(
          session,
          AppModule.profile,
          isEdit: widget.isEdit,
        );

    return Column(
      children: <Widget>[
        AppFormHeader(
          title: widget.isEdit
              ? (widget.isProfileMode
                    ? l10n.editTitle(l10n.profileLabel)
                    : l10n.editTitle(l10n.userLabel))
              : l10n.createTitle(l10n.userLabel),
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
                          _ImageSection(
                            pickedImagePath: _pickedImagePath,
                            existingImageUrl: _removeImage
                                ? null
                                : ref
                                      .read(usersControllerProvider.notifier)
                                      .resolveImageUrl(_existingImage),
                            onPick: isBusy ? null : _pickImage,
                            onRemove: isBusy ? null : _onRemoveImage,
                          ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: '${l10n.emailLabel} *'),
                          AppHoverClearTextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              hintText: l10n.emailLabel,
                            ),
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.fieldRequiredMessage(l10n.emailLabel);
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: '${l10n.firstNameLabel} *'),
                          AppHoverClearTextFormField(
                            controller: _firstNameController,
                            decoration: InputDecoration(
                              hintText: l10n.firstNameLabel,
                            ),
                            validator: (String? value) {
                              if (value == null || value.trim().isEmpty) {
                                return l10n.fieldRequiredMessage(
                                  l10n.firstNameLabel,
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: l10n.lastNameLabel),
                          AppHoverClearTextFormField(
                            controller: _lastNameController,
                            decoration: InputDecoration(
                              hintText: l10n.lastNameLabel,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _FieldLabel(label: l10n.usernameLabel),
                          AppHoverClearTextFormField(
                            controller: _usernameController,
                            decoration: InputDecoration(
                              hintText: l10n.optionalUsernameHint,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _FieldLabel(
                            label: widget.isEdit
                                ? l10n.newPasswordOptionalLabel
                                : l10n.passwordOptionalLabel,
                          ),
                          AppHoverClearTextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              hintText: widget.isEdit
                                  ? l10n.leaveBlankToKeepCurrentPasswordHint
                                  : l10n.setInitialPasswordHint,
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          AppFormSwitchTile(
                            title: l10n.enabledLabel,
                            subtitle: l10n.turnOffIfUserInactiveHint,
                            value: _enabled,
                            onChanged: (bool value) {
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
}

class _ImageSection extends StatelessWidget {
  const _ImageSection({
    required this.pickedImagePath,
    required this.existingImageUrl,
    required this.onPick,
    required this.onRemove,
  });

  final String? pickedImagePath;
  final String? existingImageUrl;
  final VoidCallback? onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);

    Widget preview = Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.35,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: const Icon(Icons.person_outline_rounded),
    );

    if (pickedImagePath != null) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.file(
          File(pickedImagePath!),
          width: 92,
          height: 92,
          fit: BoxFit.cover,
        ),
      );
    } else if (existingImageUrl != null && existingImageUrl!.isNotEmpty) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.network(
          existingImageUrl!,
          width: 92,
          height: 92,
          fit: BoxFit.cover,
          errorBuilder: (_, error, stackTrace) => Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.35,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.broken_image_outlined),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AppFieldLabel(label: l10n.profileImageLabel),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            preview,
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilledButton.tonalIcon(
                    onPressed: onPick,
                    icon: const Icon(Icons.upload_file_rounded),
                    label: Text(l10n.uploadLabel),
                  ),
                  OutlinedButton.icon(
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(l10n.removeLabel),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return AppFieldLabel(label: label);
  }
}
