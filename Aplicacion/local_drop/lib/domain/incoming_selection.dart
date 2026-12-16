enum SelectionOrigin { picker, androidShare, windowsDrop, windowsSendTo }

class IncomingItem {
  const IncomingItem({
    required this.id,
    required this.reference,
    required this.displayName,
    this.size,
    this.stagedPath,
    this.valid = true,
    this.error,
  });

  final String id;
  final String reference;
  final String displayName;
  final int? size;
  final String? stagedPath;
  final bool valid;
  final String? error;
}

class IncomingSelection {
  IncomingSelection({
    required this.importId,
    required this.origin,
    required List<IncomingItem> items,
    this.overflowCount = 0,
  }) : items = List.unmodifiable(items) {
    if (importId.isEmpty) {
      throw ArgumentError.value(importId, 'importId', 'Required importId');
    }
  }

  final String importId;
  final SelectionOrigin origin;
  final List<IncomingItem> items;
  final int overflowCount;
}
