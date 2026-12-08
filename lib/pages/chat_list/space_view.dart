// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:fluffychat/config/app_config.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/chat_list/active_call_indicator.dart';
import 'package:fluffychat/pages/chat_list/muqam_switcher.dart';
import 'package:fluffychat/pages/chat_list/unread_bubble.dart';
import 'package:fluffychat/pages/muqam_hats/muqam_hats_page.dart';
import 'package:fluffychat/pages/muqam_page/muqam_door_sheet.dart';
import 'package:fluffychat/utils/localized_exception_extension.dart';
import 'package:fluffychat/utils/matrix_live_kit_calls/matrix_live_kit_call.dart';
import 'package:fluffychat/utils/muqam_directory.dart';
import 'package:fluffychat/utils/muqam_hats.dart';
import 'package:fluffychat/utils/stream_extension.dart';
import 'package:fluffychat/utils/string_color.dart';
import 'package:fluffychat/widgets/adaptive_dialogs/show_ok_cancel_alert_dialog.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:fluffychat/widgets/hover_builder.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:matrix/matrix.dart' as sdk;
import 'package:matrix/matrix.dart';

enum SpaceChildAction {
  mute,
  unmute,
  markAsUnread,
  markAsRead,
  removeFromSpace,
  leave,
  hats,
}

enum SpaceActions { addChild, settings, leave }

class SpaceView extends StatefulWidget {
  final String spaceId;
  final void Function() onBack;
  final void Function(Room room) onChatTab;
  final String? activeChat;

  const SpaceView({
    required this.spaceId,
    required this.onBack,
    required this.onChatTab,
    required this.activeChat,
    super.key,
  });

  @override
  State<SpaceView> createState() => _SpaceViewState();
}

class _SpaceViewState extends State<SpaceView> {
  final List<SpaceRoomsChunk$2> _discoveredChildren = [];
  final TextEditingController _filterController = TextEditingController();
  String? _nextBatch;
  bool _noMoreRooms = false;
  bool _isLoading = false;

  StreamSubscription? _childStateSub;

  /// MUQAM: messages found in this MUQAM's groups, null when not searching.
  List<MatrixEvent>? _messageHits;
  bool _searchingMessages = false;
  Timer? _messageSearchTimer;

  /// The groups of this MUQAM you are in.
  List<Room> _joinedGroups(Room space) => [
    for (final child in space.spaceChildren)
      if (child.roomId != null)
        if (space.client.getRoomById(child.roomId!) case final room?
            when room.membership == Membership.join && !room.isSpace)
          room,
  ];

  void _onFilterChanged(String _) {
    setState(() {});
    _messageSearchTimer?.cancel();
    _messageSearchTimer = Timer(
      const Duration(milliseconds: 600),
      _searchMessages,
    );
  }

  /// MUQAM: searches message text in this MUQAM's groups only.
  Future<void> _searchMessages() async {
    final term = _filterController.text.trim();
    final client = Matrix.of(context).client;
    final space = client.getRoomById(widget.spaceId);
    if (term.length < 2 || space == null) {
      setState(() => _messageHits = null);
      return;
    }
    final groups = _joinedGroups(space)
        .where((r) => !r.encrypted)
        .map((r) => r.id)
        .toList();
    if (groups.isEmpty) {
      setState(() => _messageHits = const []);
      return;
    }
    setState(() => _searchingMessages = true);
    List<MatrixEvent> hits;
    try {
      final result = await client.search(
        Categories(
          roomEvents: RoomEventsCriteria(
            searchTerm: term,
            keys: [KeyKind.contentBody],
            orderBy: SearchOrder.recent,
            filter: SearchFilter(rooms: groups, limit: 20),
          ),
        ),
      );
      hits = [
        for (final r in result.searchCategories.roomEvents?.results ?? [])
          if (r.result case final event? when groups.contains(event.roomId))
            event,
      ];
    } catch (e, s) {
      Logs().w('MUQAM: could not search messages', e, s);
      hits = const [];
    }
    if (!mounted || _filterController.text.trim() != term) return;
    setState(() {
      _messageHits = hits;
      _searchingMessages = false;
    });
  }

  @override
  void initState() {
    _loadHierarchy();
    _childStateSub = Matrix.of(context).client.onSync.stream
        .where(
          (syncUpdate) =>
              syncUpdate.rooms?.join?[widget.spaceId]?.timeline?.events?.any(
                (event) => event.type == EventTypes.SpaceChild,
              ) ??
              false,
        )
        .listen(_loadHierarchy);
    super.initState();
  }

  @override
  void dispose() {
    _childStateSub?.cancel();
    _messageSearchTimer?.cancel();
    _filterController.dispose();
    super.dispose();
  }

  Future<void> _loadHierarchy([_]) async {
    final matrix = Matrix.of(context);
    final room = matrix.client.getRoomById(widget.spaceId);
    if (room == null) return;

    final cacheKey = 'spaces_history_cache${room.id}';
    if (_discoveredChildren.isEmpty) {
      final cachedChildren = matrix.store.getStringList(cacheKey);
      if (cachedChildren != null) {
        try {
          _discoveredChildren.addAll(
            cachedChildren.map(
              (jsonString) =>
                  SpaceRoomsChunk$2.fromJson(jsonDecode(jsonString)),
            ),
          );
        } catch (e, s) {
          Logs().e('Unable to json decode spaces hierarchy cache!', e, s);
          matrix.store.remove(cacheKey);
        }
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final hierarchy = await room.client.getSpaceHierarchy(
        widget.spaceId,
        suggestedOnly: false,
        maxDepth: 2,
        from: _nextBatch,
      );
      if (!mounted) return;
      setState(() {
        if (_nextBatch == null) _discoveredChildren.clear();
        _nextBatch = hierarchy.nextBatch;
        if (hierarchy.nextBatch == null) {
          _noMoreRooms = true;
        }
        _discoveredChildren.addAll(
          hierarchy.rooms.where((room) => room.roomId != widget.spaceId),
        );
        _isLoading = false;
      });

      if (_nextBatch == null) {
        matrix.store.setStringList(
          cacheKey,
          _discoveredChildren
              .map((child) => jsonEncode(child.toJson()))
              .toList(),
        );
      }
    } catch (e, s) {
      Logs().w('Unable to load hierarchy', e, s);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toLocalizedString(context))));
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _joinChildRoom(SpaceRoomsChunk$2 item) async {
    final client = Matrix.of(context).client;
    // MUQAM: a MUQAM inside this one opens its door: the hat you will wear,
    // then join, or ask to join with the charter.
    if (item.roomType == 'm.space') {
      final listing = await showFutureLoadingDialog(
        context: context,
        future: () => loadMuqamChildListing(client, item),
      );
      final result = listing.result;
      if (result != null && mounted) await showMuqamDoor(context, result);
      return;
    }
    final space = client.getRoomById(widget.spaceId);
    final via = space?.spaceChildren
        .firstWhereOrNull((child) => child.roomId == item.roomId)
        ?.via;
    final roomResult = await showFutureLoadingDialog(
      context: context,
      future: () async {
        final waitForRoom = client.waitForRoomInSync(item.roomId, join: true);
        await client.joinRoom(item.roomId, via: via);
        await waitForRoom;
        return client.getRoomById(item.roomId)!;
      },
    );
    final room = roomResult.result;
    if (room != null) widget.onChatTab(room);
  }

  /// MUQAM: owners pick the hats that open a group.
  Future<void> _pickGroupHats(Room space, String groupId) async {
    final l10n = L10n.of(context);
    final hats = space.muqamHatList;
    if (hats.isEmpty) {
      await showOkAlertDialog(
        context: context,
        title: l10n.muqamHatGroupMenu,
        message: l10n.muqamHatGroupNoHats,
      );
      return;
    }
    final picked = await showDialog<List<String>>(
      context: context,
      builder: (_) => _GroupHatsDialog(
        hats: hats,
        initial: space.muqamHatsForGroup(groupId).toSet(),
      ),
    );
    if (picked == null || !mounted) return;
    await showFutureLoadingDialog(
      context: context,
      future: () => space.setMuqamGroupHats(groupId, picked),
    );
  }

  Future<void> _onSpaceAction(SpaceActions action) async {
    final space = Matrix.of(context).client.getRoomById(widget.spaceId);

    switch (action) {
      case SpaceActions.settings:
        await space?.postLoad();
        if (!mounted) return;
        context.push('/rooms/${widget.spaceId}/details');
        break;
      case SpaceActions.addChild:
        context.go('/rooms/newgroup?space_id=${widget.spaceId}');
        break;
      case SpaceActions.leave:
        final confirmed = await showOkCancelAlertDialog(
          context: context,
          title: L10n.of(context).areYouSure,
          message: L10n.of(context).archiveRoomDescription,
          okLabel: L10n.of(context).leave,
          cancelLabel: L10n.of(context).cancel,
          isDestructive: true,
        );
        if (!mounted) return;
        if (confirmed != OkCancelResult.ok) return;

        final success = await showFutureLoadingDialog(
          context: context,
          future: () async => await space?.leave(),
        );
        if (!mounted) return;
        if (success.error != null) return;
        widget.onBack();
    }
  }

  Future<void> _showSpaceChildEditMenu(
    BuildContext posContext,
    String roomId,
  ) async {
    final client = Matrix.of(context).client;
    final space = client.getRoomById(widget.spaceId);
    final room = client.getRoomById(roomId);
    if (space == null) return;
    final overlay =
        Overlay.of(posContext).context.findRenderObject() as RenderBox;

    final button = posContext.findRenderObject() as RenderBox;

    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(const Offset(0, -65), ancestor: overlay),
        button.localToGlobal(
          button.size.bottomRight(Offset.zero) + const Offset(-50, 0),
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );

    final action = await showMenu<SpaceChildAction>(
      context: posContext,
      position: position,
      items: [
        if (room != null && room.membership == Membership.join) ...[
          PopupMenuItem(
            value: room.pushRuleState == PushRuleState.notify
                ? SpaceChildAction.mute
                : SpaceChildAction.unmute,
            child: Row(
              mainAxisSize: .min,
              children: [
                Icon(
                  room.pushRuleState == PushRuleState.notify
                      ? Symbols.notifications_off_rounded
                      : Symbols.notifications_active_rounded,
                ),
                const SizedBox(width: 12),
                Text(
                  room.pushRuleState == PushRuleState.notify
                      ? L10n.of(context).muteChat
                      : L10n.of(context).unmuteChat,
                ),
              ],
            ),
          ),
          PopupMenuItem(
            value: room.markedUnread
                ? SpaceChildAction.markAsRead
                : SpaceChildAction.markAsUnread,
            child: Row(
              mainAxisSize: .min,
              children: [
                Icon(
                  room.markedUnread
                      ? Symbols.mark_as_unread_rounded
                      : Symbols.mark_as_unread_rounded,
                ),
                const SizedBox(width: 12),
                Text(
                  room.isUnread
                      ? L10n.of(context).markAsRead
                      : L10n.of(context).markAsUnread,
                ),
              ],
            ),
          ),
          PopupMenuItem(
            value: SpaceChildAction.leave,
            child: Row(
              mainAxisSize: .min,
              children: [
                Icon(
                  Symbols.delete_rounded,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
                const SizedBox(width: 12),
                Text(
                  L10n.of(context).leave,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
        // MUQAM: owners choose the hats that open a group.
        if (room != null &&
            room.membership == Membership.join &&
            !room.isSpace &&
            space.canGiveMuqamHats &&
            space.muqamHatMuqamName == null)
          PopupMenuItem(
            value: SpaceChildAction.hats,
            child: Row(
              mainAxisSize: .min,
              children: [
                const Icon(Symbols.workspace_premium_rounded),
                const SizedBox(width: 12),
                Text(L10n.of(context).muqamHatGroupMenu),
              ],
            ),
          ),
        if (space.canChangeStateEvent(EventTypes.SpaceChild) == true)
          PopupMenuItem(
            value: SpaceChildAction.removeFromSpace,
            child: Row(
              mainAxisSize: .min,
              children: [
                Icon(
                  Symbols.remove_rounded,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
                const SizedBox(width: 12),
                Text(
                  L10n.of(context).removeFromSpace,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    if (action == null) return;
    if (!mounted) return;
    switch (action) {
      case SpaceChildAction.hats:
        await _pickGroupHats(space, roomId);
        return;
      case SpaceChildAction.removeFromSpace:
        final consent = await showOkCancelAlertDialog(
          context: context,
          title: L10n.of(context).removeFromSpace,
          message: L10n.of(context).removeFromSpaceDescription,
        );
        if (consent != OkCancelResult.ok) return;
        if (!mounted) return;
        final result = await showFutureLoadingDialog(
          context: context,
          future: () => space.removeSpaceChild(roomId),
        );
        if (result.isError) return;
        if (!mounted) return;
        _nextBatch = null;
        return;
      case SpaceChildAction.mute:
        await showFutureLoadingDialog(
          context: context,
          future: () => room!.setPushRuleState(PushRuleState.mentionsOnly),
        );
      case SpaceChildAction.unmute:
        await showFutureLoadingDialog(
          context: context,
          future: () => room!.setPushRuleState(PushRuleState.notify),
        );
      case SpaceChildAction.markAsUnread:
        await showFutureLoadingDialog(
          context: context,
          future: () => room!.markUnread(true),
        );
      case SpaceChildAction.markAsRead:
        await showFutureLoadingDialog(
          context: context,
          future: () => room!.markUnread(false),
        );
      case SpaceChildAction.leave:
        await showFutureLoadingDialog(
          context: context,
          future: () => room!.leave(),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final room = Matrix.of(context).client.getRoomById(widget.spaceId);
    final displayname =
        room?.getLocalizedDisplayname() ?? L10n.of(context).nothingFound;
    const avatarSize = Avatar.defaultSize / 1.5;
    final isAdmin = room?.canChangeStateEvent(EventTypes.SpaceChild) == true;
    return Scaffold(
      body: room == null
          ? const Center(child: Icon(Symbols.search_rounded, size: 80))
          : StreamBuilder(
              stream: room.client.onSync.stream
                  .where((s) => s.hasRoomUpdate)
                  .rateLimit(const Duration(seconds: 1)),
              builder: (context, snapshot) {
                final filter = _filterController.text.trim().toLowerCase();
                return CustomScrollView(
                  slivers: [
                    SliverAppBar(
                      toolbarHeight: 72,
                      floating: true,
                      scrolledUnderElevation: 0,
                      backgroundColor: Colors.transparent,
                      automaticallyImplyLeading: false,
                      title: TextField(
                        controller: _filterController,
                        onChanged: _onFilterChanged,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: theme.colorScheme.secondaryContainer,
                          border: OutlineInputBorder(
                            borderSide: BorderSide.none,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          contentPadding: EdgeInsets.zero,
                          // MUQAM: search stays inside the open MUQAM.
                          hintText: L10n.of(context).muqamSearchIn(displayname),
                          hintStyle: TextStyle(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.normal,
                          ),
                          floatingLabelBehavior: FloatingLabelBehavior.never,
                          prefixIcon: IconButton(
                            onPressed: () {},
                            icon: Icon(
                              Symbols.search_rounded,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                          suffixIcon: PopupMenuButton<SpaceActions>(
                            icon: Avatar(
                              size: avatarSize,
                              mxContent: room.avatar,
                              name: displayname,
                              shapeBorder: RoundedSuperellipseBorder(
                                side: BorderSide(
                                  width: 1,
                                  color: theme.dividerColor,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppConfig.spaceBorderRadius,
                                ),
                              ),
                              borderRadius: BorderRadius.circular(
                                AppConfig.spaceBorderRadius,
                              ),
                            ),
                            useRootNavigator: true,
                            onSelected: _onSpaceAction,
                            itemBuilder: (context) => [
                              if (isAdmin)
                                PopupMenuItem(
                                  value: SpaceActions.addChild,
                                  child: ListTile(
                                    leading: Icon(Symbols.edit_square_rounded),
                                    title: Text(
                                      L10n.of(context).addChatOrSubSpace,
                                    ),
                                  ),
                                ),
                              PopupMenuItem(
                                value: SpaceActions.settings,
                                child: ListTile(
                                  leading: Icon(Symbols.settings_rounded),
                                  title: Text(L10n.of(context).settings),
                                ),
                              ),
                              PopupMenuItem(
                                value: SpaceActions.leave,
                                child: ListTile(
                                  leading: Icon(Symbols.delete_rounded),
                                  title: Text(L10n.of(context).leave),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // MUQAM: the MUQAM's name, and the hat you wear in it.
                    SliverToBoxAdapter(
                      child: _MuqamSpaceHeader(room: room, name: displayname),
                    ),
                    SliverList.builder(
                      itemCount: _discoveredChildren.length + 1,
                      itemBuilder: (context, i) {
                        if (i == _discoveredChildren.length) {
                          if (_noMoreRooms) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12.0,
                              vertical: 2.0,
                            ),
                            child: TextButton(
                              onPressed: _isLoading ? null : _loadHierarchy,
                              child: _isLoading
                                  ? const CircularProgressIndicator.adaptive()
                                  : Text(L10n.of(context).loadMore),
                            ),
                          );
                        }
                        final item = _discoveredChildren[i];
                        var joinedRoom = room.client.getRoomById(item.roomId);
                        final displayname =
                            item.name ??
                            item.canonicalAlias ??
                            joinedRoom?.getLocalizedDisplayname() ??
                            L10n.of(context).emptyChat;
                        final avatarUrl = item.avatarUrl ?? joinedRoom?.avatar;
                        if (!displayname.toLowerCase().contains(filter)) {
                          return const SizedBox.shrink();
                        }
                        if (joinedRoom?.membership == Membership.leave) {
                          joinedRoom = null;
                        }
                        // MUQAM: the hats that open this group.
                        final groupHats = room.muqamHatsForGroup(item.roomId);
                        final groupHatNames = room.muqamHatList
                            .where((h) => groupHats.contains(h.id))
                            .map((h) => h.localizedName(context))
                            .join(', ');
                        final hatLocked =
                            groupHats.isNotEmpty &&
                            joinedRoom?.membership != Membership.invite &&
                            !room.muqamHatOpensGroup(
                              room.client.userID!,
                              item.roomId,
                            );

                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 1,
                          ),
                          child: Material(
                            borderRadius: BorderRadius.circular(
                              AppConfig.borderRadius,
                            ),
                            clipBehavior: Clip.hardEdge,
                            color:
                                joinedRoom != null &&
                                    widget.activeChat == joinedRoom.id
                                ? theme.colorScheme.secondaryContainer
                                : Colors.transparent,
                            child: HoverBuilder(
                              builder: (context, hovered) => ListTile(
                                visualDensity: const VisualDensity(
                                  vertical: -0.5,
                                ),
                                contentPadding: EdgeInsets.only(
                                  left: 8,
                                  right: joinedRoom == null ? 0 : 8,
                                ),
                                subtitle: groupHats.isEmpty
                                    ? null
                                    : Row(
                                        children: [
                                          Icon(
                                            Symbols.workspace_premium_rounded,
                                            size: 14,
                                            color: theme.colorScheme.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              L10n.of(
                                                context,
                                              ).muqamHatGroupFor(groupHatNames),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color:
                                                    theme.colorScheme.primary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                onTap: joinedRoom != null
                                    ? () => widget.onChatTab(joinedRoom!)
                                    : item.roomType == 'm.space'
                                    ? () => _joinChildRoom(item)
                                    : null,
                                onLongPress: joinedRoom != null
                                    ? () => _showSpaceChildEditMenu(
                                        context,
                                        item.roomId,
                                      )
                                    : null,
                                leading:
                                    hovered && (isAdmin || joinedRoom != null)
                                    ? SizedBox.square(
                                        dimension: avatarSize,
                                        child: IconButton(
                                          splashRadius: avatarSize,
                                          iconSize: 14,
                                          style: IconButton.styleFrom(
                                            foregroundColor: theme
                                                .colorScheme
                                                .onTertiaryContainer,
                                            backgroundColor: theme
                                                .colorScheme
                                                .tertiaryContainer,
                                          ),
                                          onPressed: () =>
                                              _showSpaceChildEditMenu(
                                                context,
                                                item.roomId,
                                              ),
                                          icon: const Icon(
                                            Symbols.edit_rounded,
                                          ),
                                        ),
                                      )
                                    : Avatar(
                                        size: avatarSize,
                                        mxContent: avatarUrl,
                                        name: '#',
                                        backgroundColor:
                                            theme.colorScheme.surfaceContainer,
                                        textColor:
                                            item.name?.colorScheme.primary ??
                                            theme.colorScheme.onSurface,
                                        shapeBorder: item.roomType == 'm.space'
                                            ? RoundedSuperellipseBorder(
                                                side: BorderSide(
                                                  color: theme
                                                      .colorScheme
                                                      .surfaceContainerHighest,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppConfig.borderRadius /
                                                          4,
                                                    ),
                                              )
                                            : null,
                                        borderRadius: item.roomType == 'm.space'
                                            ? BorderRadius.circular(
                                                AppConfig.borderRadius / 4,
                                              )
                                            : null,
                                      ),
                                title: Row(
                                  children: [
                                    if (joinedRoom != null &&
                                        joinedRoom.hasActiveMatrixRtcCall ==
                                            true)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 4.0,
                                        ),
                                        child: ActiveCallIndicator(
                                          room: joinedRoom,
                                        ),
                                      ),
                                    Expanded(
                                      child: Opacity(
                                        opacity: joinedRoom == null ? 0.5 : 1,
                                        child: Text(
                                          displayname,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    if (joinedRoom != null &&
                                        joinedRoom.pushRuleState !=
                                            PushRuleState.notify)
                                      const Padding(
                                        padding: EdgeInsets.only(left: 4.0),
                                        child: Icon(
                                          Symbols.notifications_off_rounded,
                                          size: 16,
                                        ),
                                      ),
                                    if (joinedRoom != null &&
                                        joinedRoom.membership ==
                                            Membership.join)
                                      UnreadBubble(room: joinedRoom)
                                    else if (hatLocked)
                                      TextButton(
                                        onPressed: null,
                                        child: Text(
                                          L10n.of(context).muqamHatGroupOnly,
                                        ),
                                      )
                                    else
                                      TextButton(
                                        onPressed: () => _joinChildRoom(item),
                                        child: Text(
                                          item.roomType != 'm.space'
                                              ? L10n.of(context).join
                                              : Matrix.of(context).client
                                                        .muqamRequestFor(
                                                          item.roomId,
                                                        ) !=
                                                    null
                                              ? L10n.of(context)
                                                    .muqamDoorPending
                                              : item.joinRule == 'knock'
                                              ? L10n.of(context)
                                                    .muqamRequestToJoin
                                              : L10n.of(context).join,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    // MUQAM: messages found in this MUQAM's groups.
                    if (_messageHits != null || _searchingMessages)
                      SliverToBoxAdapter(
                        child: _MuqamMessageHits(
                          space: room,
                          hits: _messageHits ?? const [],
                          loading: _searchingMessages,
                          someEncrypted: _joinedGroups(room)
                              .any((r) => r.encrypted),
                        ),
                      ),
                    const SliverPadding(padding: EdgeInsets.only(top: 32)),
                  ],
                );
              },
            ),
    );
  }
}

/// MUQAM: the MUQAM's name, with the hat you wear in it under the name.
class _MuqamSpaceHeader extends StatefulWidget {
  final Room room;
  final String name;

  const _MuqamSpaceHeader({required this.room, required this.name});

  @override
  State<_MuqamSpaceHeader> createState() => _MuqamSpaceHeaderState();
}

class _MuqamSpaceHeaderState extends State<_MuqamSpaceHeader> {
  Room get room => widget.room;
  String get name => widget.name;

  /// Requests to join, asked from the server (see [MuqamInfoRoom.muqamKnocks]).
  int _requests = 0;
  StreamSubscription? _onSync;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(_MuqamSpaceHeader old) {
    super.didUpdateWidget(old);
    if (old.room.id != room.id) {
      _requests = 0;
      _listen();
    }
  }

  void _listen() {
    _onSync?.cancel();
    _onSync = room.client.onSync.stream
        .where((s) => s.rooms?.join?.containsKey(room.id) ?? false)
        .rateLimit(const Duration(seconds: 2))
        .listen((_) => _loadRequests());
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    if (!room.canInvite) return;
    final roomId = room.id;
    try {
      final knocks = await room.muqamKnocks();
      if (mounted && room.id == roomId) {
        setState(() => _requests = knocks.length);
      }
    } catch (e) {
      Logs().w('MUQAM: could not load the requests to join $roomId', e);
    }
  }

  @override
  void dispose() {
    _onSync?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final hats = room.muqamMyHats;
    final hatMuqam = room.muqamHatMuqamName;
    final myAsk = room.muqamHatAskOf(room.client.userID!);
    final requests = room.canInvite ? _requests : 0;
    final asks = room.canGiveMuqamHats ? room.muqamHatAsks.length : 0;
    Widget chip(String text, {IconData? icon, VoidCallback? onTap}) => InkWell(
      borderRadius: BorderRadius.circular(99),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: .min,
          spacing: 6,
          children: [
            Icon(
              icon ?? Symbols.workspace_premium_rounded,
              size: 16,
              color: theme.colorScheme.onPrimaryContainer,
            ),
            Flexible(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        spacing: 6,
        children: [
          // Tapping the name opens the switcher, as on the phone header.
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => showMuqamSwitcher(
              context,
              activeSpaceId: room.id,
              onPick: (id) => context.go('/rooms?spaceId=$id'),
            ),
            child: Row(
              mainAxisSize: .min,
              children: [
                Flexible(
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Icon(Symbols.arrow_drop_down_rounded),
              ],
            ),
          ),
          if (hatMuqam != null)
            Text(
              l10n.muqamHatMuqamHelp(hatMuqam),
              style: theme.textTheme.bodySmall,
            ),
          // Your hats here; tap to see the MUQAM's hats.
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (hats.isNotEmpty)
                chip(
                  l10n.muqamYourHat(
                    hats.map((h) => h.localizedName(context)).join(' · '),
                  ),
                  onTap: () => context.push('/rooms/${room.id}/details/hats'),
                )
              else if (hatMuqam == null && myAsk == null)
                ActionChip(
                  avatar: const Icon(Symbols.add_rounded, size: 18),
                  label: Text(
                    room.canGiveMuqamHats
                        ? l10n.muqamWearHat
                        : l10n.muqamAskForHat,
                  ),
                  onPressed: () => askForMuqamHat(context, room),
                ),
              if (myAsk != null)
                chip(
                  l10n.muqamHatAskWaiting(myAsk.hats.join(', ')),
                  icon: Symbols.hourglass_top_rounded,
                  onTap: () => context.push('/rooms/${room.id}/details/hats'),
                ),
              if (hats.isNotEmpty && hatMuqam == null && myAsk == null)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  iconSize: 18,
                  tooltip: room.canGiveMuqamHats
                      ? l10n.muqamWearHat
                      : l10n.muqamAskForHat,
                  icon: const Icon(Symbols.add_rounded),
                  onPressed: () => askForMuqamHat(context, room),
                ),
            ],
          ),
          if (requests > 0)
            ActionChip(
              avatar: const Icon(Symbols.how_to_reg_rounded, size: 18),
              label: Text(l10n.muqamRequestsToJoin(requests)),
              onPressed: () =>
                  context.push('/rooms/${room.id}/details/requests'),
            ),
          if (asks > 0)
            ActionChip(
              avatar: const Icon(Symbols.workspace_premium_rounded, size: 18),
              label: Text(l10n.muqamHatsToApprove(asks)),
              onPressed: () =>
                  context.push('/rooms/${room.id}/details/requests'),
            ),
        ],
      ),
    );
  }
}

/// MUQAM: the hats that open a group, picked by an owner.
class _GroupHatsDialog extends StatefulWidget {
  final List<MuqamHat> hats;
  final Set<String> initial;

  const _GroupHatsDialog({required this.hats, required this.initial});

  @override
  State<_GroupHatsDialog> createState() => _GroupHatsDialogState();
}

class _GroupHatsDialogState extends State<_GroupHatsDialog> {
  late final Set<String> picked = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return AlertDialog(
      title: Text(l10n.muqamHatGroupMenu),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Text(l10n.muqamHatGroupHelp),
              const SizedBox(height: 8),
              for (final hat in widget.hats)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: picked.contains(hat.id),
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      picked.add(hat.id);
                    } else {
                      picked.remove(hat.id);
                    }
                  }),
                  title: Text(hat.localizedName(context)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop([
            for (final hat in widget.hats)
              if (picked.contains(hat.id)) hat.id,
          ]),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// MUQAM: messages found in one MUQAM's groups.
class _MuqamMessageHits extends StatelessWidget {
  final Room space;
  final List<MatrixEvent> hits;
  final bool loading;
  final bool someEncrypted;

  const _MuqamMessageHits({
    required this.space,
    required this.hits,
    required this.loading,
    required this.someEncrypted,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final client = space.client;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            l10n.muqamSearchMessages,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
        if (loading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator.adaptive()),
          )
        else if (hits.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(l10n.muqamSearchNoMessages),
          ),
        if (!loading)
          for (final hit in hits)
            Builder(
              builder: (context) {
                final group = client.getRoomById(hit.roomId ?? '');
                final sender = group
                    ?.unsafeGetUserFromMemoryOrFallback(hit.senderId)
                    .calcDisplayname();
                return ListTile(
                  dense: true,
                  leading: const Icon(Symbols.chat_bubble_rounded),
                  title: Text(
                    [
                      group?.getLocalizedDisplayname() ?? hit.roomId ?? '',
                      ?sender,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    hit.content.tryGet<String>('body') ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: group == null
                      ? null
                      : () => context.go(
                          '/rooms/${group.id}?event=${hit.eventId}',
                        ),
                );
              },
            ),
        if (someEncrypted)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              l10n.muqamSearchEncrypted,
              style: theme.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}
