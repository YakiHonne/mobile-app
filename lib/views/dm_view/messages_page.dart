import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import '../../logic/dms_cubit/dms_cubit.dart';
import '../../logic/main_cubit/main_cubit.dart';
import '../../utils/utils.dart';
import '../widgets/fluid_scaffold.dart';
import 'dm_view.dart';

class MessagesPage extends HookWidget {
  const MessagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scrollController = useScrollController();

    return MultiBlocProvider(
      providers: [
        BlocProvider<DmsCubit>.value(value: dmsCubit),
        BlocProvider<MainCubit>.value(value: nostrRepository.mainCubit),
      ],
      child: FluidScaffold(
        title: context.t.privateMessages.capitalizeFirst(),
        body: DmsView(scrollController: scrollController, isPage: true),
      ),
    );
  }
}
