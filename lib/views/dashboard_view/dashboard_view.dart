import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_core_enhanced/nostr/nostr.dart';

import '../../logic/dashboard_cubits/dashboard_bookmarks_cubit/bookmarks_cubit.dart';
import '../../logic/dashboard_cubits/dashboard_home_cubit/dashboard_home_cubit.dart';
import '../../logic/dashboard_cubits/dashboard_scheduled_cubit/dashboard_scheduled_cubit.dart';
import '../../utils/utils.dart';
import 'widgets/home/home_dashboard.dart';

class DashboardView extends StatelessWidget {
  DashboardView({super.key}) {
    umamiAnalytics.trackEvent(screenName: 'Dashboard view');
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => DashboardHomeCubit()),
          BlocProvider(create: (_) => DashboardBookmarksCubit()),
          BlocProvider(
            create: (_) {
              final cubit = DashboardScheduledCubit();
              if (currentSigner is Bip340EventSigner) {
                cubit.getScheduledNotes();
              }
              return cubit;
            },
          ),
        ],
        child: const HomeDashboard(),
      );
}
