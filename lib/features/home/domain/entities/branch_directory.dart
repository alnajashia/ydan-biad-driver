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

  String nameOf(int branchId, {String? fallback}) {
    final known = branchId > 0 ? byId[branchId]?.displayName : null;
    if (known != null && known.isNotEmpty) return known;
    // A name the trip itself carries wins over «not set» even
    // when its branch id is missing/zero.
    if (fallback != null && fallback.trim().isNotEmpty) return fallback;
    if (branchId <= 0) return 'لم يحدد الفرع بعد';
    return 'اسم الفرع غير متاح';
  }

  /// True when both branches sit in the same city (a same-city
  /// transfer trip) — only when the reference data knows both.
  bool sameCity(int sourceBranchId, int destinationBranchId) {
    final sourceCity = byId[sourceBranchId]?.cityName;
    final destinationCity = byId[destinationBranchId]?.cityName;
    return sourceCity != null &&
        sourceCity.isNotEmpty &&
        sourceCity == destinationCity &&
        sourceBranchId != destinationBranchId;
  }
}
