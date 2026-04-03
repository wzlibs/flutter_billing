import 'purchased_item.dart';

sealed class PurchaseUpdate {
  const PurchaseUpdate();

  factory PurchaseUpdate.fromMap(Map<Object?, Object?> map) {
    final type = map['type'] as String? ?? '';
    return switch (type) {
      'succeeded' => PurchaseSucceeded(
        items: ((map['items'] as List<Object?>?) ?? [])
            .map((e) => PurchasedItem.fromMap(e as Map<Object?, Object?>))
            .toList(),
      ),
      'alreadyOwned' => const PurchaseAlreadyOwned(),
      'userCanceled' => const PurchaseUserCanceled(),
      'pending' => const PurchasePending(),
      _ => const PurchaseError(),
    };
  }
}

class PurchaseSucceeded extends PurchaseUpdate {
  const PurchaseSucceeded({required this.items});
  final List<PurchasedItem> items;
}

class PurchaseAlreadyOwned extends PurchaseUpdate {
  const PurchaseAlreadyOwned();
}

class PurchaseUserCanceled extends PurchaseUpdate {
  const PurchaseUserCanceled();
}

class PurchasePending extends PurchaseUpdate {
  const PurchasePending();
}

class PurchaseError extends PurchaseUpdate {
  const PurchaseError();
}
