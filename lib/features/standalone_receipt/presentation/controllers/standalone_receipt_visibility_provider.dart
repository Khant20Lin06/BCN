import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/secure_storage_service.dart';

final standaloneReceiptVisibilityProvider = FutureProvider<bool>((Ref ref) async {
  final bool? savedValue = await ref
      .watch(secureStorageServiceProvider)
      .getShowStandaloneReceiptForm();
  return savedValue ?? false;
});
