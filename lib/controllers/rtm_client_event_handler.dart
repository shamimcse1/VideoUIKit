import 'dart:convert';
import 'dart:developer';

import 'package:agora_rtm/agora_rtm.dart';
import 'package:agora_uikit/controllers/rtm_controller_helper.dart';
import 'package:agora_uikit/controllers/rtm_token_handler.dart';
import 'package:agora_uikit/controllers/session_controller.dart';
import 'package:agora_uikit/models/agora_rtm_client_event_handler.dart';
import 'package:agora_uikit/models/rtm_message.dart';
import 'package:agora_uikit/src/enums.dart';

Future<void> rtmClientEventHandler({
  required RtmClient agoraRtmClient,
  required AgoraRtmClientEventHandler agoraRtmClientEventHandler,
  required SessionController sessionController,
}) async {
  const String tag = "AgoraVideoUIKit";

  agoraRtmClient.addListener(
    message: (MessageEvent event) {
      agoraRtmClientEventHandler.onMessageReceived?.call(event);
      
      // Extract message text from event
      String? messageText;
      if (event.messageType == RtmMessageType.string && event.message != null) {
        messageText = String.fromCharCodes(event.message!);
      } else if (event.message != null) {
        messageText = String.fromCharCodes(event.message!);
      }
      
      if (messageText != null) {
        Message msg = Message(text: messageText);
        String? messageType;

        try {
          final body = json.decode(messageText);
          messageType = body['messageType'];
        } catch (e) {
          log('Error decoding message: $e', level: Level.error.value, name: tag);
        }

        if (messageType != null) {
          messageReceived(
            messageType: messageType,
            message: msg.toJson(),
            sessionController: sessionController,
          );
        }
      }
    },
    linkState: (LinkStateEvent event) {
      agoraRtmClientEventHandler.onConnectionStateChanged2?.call(event);

      log(
        'Connection state changed : ${event.currentState?.toString()}, reason : ${event.reasonCode?.toString()}',
        level: Level.info.value,
        name: tag,
      );
      if (event.currentState == RtmLinkState.failed) {
        agoraRtmClient.logout();
      }
    },
    token: (TokenEvent event) {
      if (event.eventType == RtmTokenEventType.willExpire) {
        agoraRtmClientEventHandler.onTokenPrivilegeWillExpire?.call(event);
      } else {
        agoraRtmClientEventHandler.onTokenExpired?.call(event);
        getRtmToken(
          tokenUrl: sessionController.value.connectionData!.tokenUrl,
          sessionController: sessionController,
        );
      }
    },
    presence: (PresenceEvent event) {
      agoraRtmClientEventHandler.onPeersOnlineStatusChanged?.call(event);
    },
  );
}
