import 'package:flutter_hooks/flutter_hooks.dart';

import '../../models/paid_note.dart';
import '../../utils/utils.dart';

bool usePaidNote(PaidClaim? claim) {
  final cubit = paidNotesCubit;
  final changes = useMemoized(
    () => cubit.stream.map((_) => cubit.isPaid(claim)).distinct(),
    [cubit, claim],
  );
  useStream(changes);
  useEffect(() {
    if (claim != null) {
      cubit.watch(claim);
    }
    return null;
  }, [cubit, claim]);
  return cubit.isPaid(claim);
}
