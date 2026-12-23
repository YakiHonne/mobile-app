import 'package:flutter/material.dart';

import '../../../logic/community_room_cubit/community_room_cubit.dart';
import '../../../utils/utils.dart';
import '../../widgets/data_providers.dart';
import '../../widgets/profile_picture.dart';
import 'community_common.dart';

class CommunityPersonRow extends StatelessWidget {
  const CommunityPersonRow({
    super.key,
    required this.pubkey,
    required this.state,
    this.trailing,
  });

  final String pubkey;
  final CommunityRoomState state;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final isAdmin = state.isAdmin(pubkey);
    final isModerator = !isAdmin && state.isModerator(pubkey);

    return MetadataProvider(
      pubkey: pubkey,
      child: (metadata, _) => InkWell(
        onTap: () => openProfileFastAccess(context: context, pubkey: pubkey),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: kDefaultPadding / 2),
          child: Row(
            spacing: kDefaultPadding / 2,
            children: [
              ProfilePicture3(
                size: 36,
                image: metadata.picture,
                pubkey: pubkey,
                padding: 0,
                strokeWidth: 0,
                strokeColor: kTransparent,
                onClicked: () =>
                    openProfileFastAccess(context: context, pubkey: pubkey),
              ),
              Expanded(
                child: Text(
                  metadata.getName(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              if (isAdmin)
                CommunityBadge(label: context.t.cmAdmin, isAccent: true)
              else if (isModerator)
                CommunityBadge(label: context.t.cmModerator),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}
