import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import '../../logic/main_cubit/main_cubit.dart';
import '../../logic/notifications_cubit/notifications_cubit.dart';
import '../../utils/utils.dart';
import '../widgets/fluid_scaffold.dart';
import 'notifications_view.dart';

class NotificationsPage extends HookWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scrollController = useScrollController();

    useEffect(() {
      final wasOpen = notificationsCubit.isNotificationView;
      notificationsCubit.setNotificationView(true);
      unawaited(Future.microtask(notificationsCubit.loadHistory));

      return () => notificationsCubit.setNotificationView(wasOpen);
    }, const []);

    return MultiBlocProvider(
      providers: [
        BlocProvider<NotificationsCubit>.value(value: notificationsCubit),
        BlocProvider<MainCubit>.value(value: nostrRepository.mainCubit),
      ],
      child: FluidScaffold(
        title: context.t.notifications.capitalizeFirst(),
        body: NotificationsView(scrollController: scrollController),
      ),
    );
  }
}
