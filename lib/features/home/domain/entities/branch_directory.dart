import 'branch_ref.dart';

/// Branch-id → branch lookup used to name trip routes. The trip
/// resource carries ids only; names come from the public reference
/// data. A missing branch (null/0 from the server) reads «لم يحدد
/// الفرع بعد» and an id the reference data does not know reads
/// «اسم الفرع غير متاح» — never a raw id, never a made-up name.
class BranchDirectory {
  const BranchDirectory(this.byId);

  final Map<int, BranchRef> byId;

  static const BranchDirectory empty = BranchDirectory({});

  factory BranchDirectory.fromList(List<BranchRef> branches) =>
      BranchDirectory({for (final branch in branches) branch.id: branch});

  String nameOf(int branchId) {
    if (branchId <= 0) return 'لم يحدد الفرع بعد';
    return byId[branchId]?.displayName ?? 'اسم الفرع غير متاح';
  }
}
