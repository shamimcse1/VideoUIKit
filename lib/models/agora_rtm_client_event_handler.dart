import 'package:agora_rtm/agora_rtm.dart';

/// Handles all the callbacks or event handler for the Agora RTM client class
class AgoraRtmClientEventHandler {
  /// Occurs when you receive error events.
  final void Function(dynamic error)? onError;

  /// Occurs when the connection state between the SDK and the Agora RTM system changes.
  final void Function(LinkStateEvent linkStateEvent)?
      onConnectionStateChanged2;

  /// Occurs when the local user receives a peer-to-peer message.
  final void Function(MessageEvent messageEvent)? onMessageReceived;

  /// Occurs when your token expires.
  final void Function(TokenEvent tokenEvent)? onTokenExpired;

  final void Function(TokenEvent tokenEvent)? onTokenPrivilegeWillExpire;

  final void Function(PresenceEvent presenceEvent)?
      onPeersOnlineStatusChanged;

  const AgoraRtmClientEventHandler({
    this.onError,
    this.onMessageReceived,
    this.onTokenExpired,
    this.onTokenPrivilegeWillExpire,
    this.onConnectionStateChanged2,
    this.onPeersOnlineStatusChanged,
  });
}
