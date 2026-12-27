import '../../models/article_model.dart';

List<int> zapSplitAmounts(num sats, List<ZapSplit> splits) {
  final amounts = List<int>.filled(splits.length, 0);
  final total = sats.isFinite ? sats.toInt() : 0;
  final shares = [
    for (final split in splits)
      BigInt.from(split.percentage > 0 ? split.percentage : 0),
  ];
  final sum = shares.fold(BigInt.zero, (a, b) => a + b);

  if (total <= 0 || sum == BigInt.zero) {
    return amounts;
  }

  var left = total;
  final remainders = <int, BigInt>{};
  for (var i = 0; i < shares.length; i++) {
    final exact = shares[i] * BigInt.from(total);
    amounts[i] = (exact ~/ sum).toInt();
    remainders[i] = exact % sum;
    left -= amounts[i];
  }

  final byRemainder = remainders.keys.toList()
    ..sort((a, b) {
      final order = remainders[b]!.compareTo(remainders[a]!);
      return order == 0 ? a.compareTo(b) : order;
    });
  for (final i in byRemainder.take(left)) {
    amounts[i]++;
  }

  return amounts;
}
