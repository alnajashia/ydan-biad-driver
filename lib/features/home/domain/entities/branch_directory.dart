import 'branch_ref.dart';

/// Branch-id → branch lookup used to name trip routes. The trip
/// resource carries ids only; names come from the public reference
/// data. Unknown ids fall back to «فرع #id» — never a made-up name.
class BranchDirectory {
  const BranchDirectory(this.byId);

  final Map<int, BranchRef> byId;

  static const BranchDirectory empty = BranchDirectory({});

  factory BranchDirectory.fromList(List<BranchRef> branches) =>
      BranchDirectory({for (final branch in branches) branch.id: branch});

  String nameOf(int branchId) =>
      byId[branchId]?.displayName ?? 'فرع #$branchId';
}
