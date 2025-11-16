import 'dart:convert';
import 'dart:developer';

import 'package:agora_rtm/agora_rtm.dart';
import 'package:agora_uikit/controllers/rtm_channel_event_handler.dart';
import 'package:agora_uikit/controllers/session_controller.dart';
import 'package:agora_uikit/models/agora_rtm_channel_event_handler.dart';
import 'package:agora_uikit/models/agora_rtm_mute_request.dart';
import 'package:agora_uikit/models/rtm_message.dart';
import 'package:agora_uikit/src/enums.dart';

/// Function to join the RTM channel and send the user data to everyone inside that channel.
Future<void> rtmMethods(
    {required AgoraRtmChannelEventHandler agoraRtmChannelEventHandler,
    required SessionController sessionController}) async {
  await _loginToRtm(sessionController);
  await _joinRtmChannel(
    agoraRtmChannelEventHandler,
    sessionController,
  );
  await sendUserData(
    toChannel: true,
    username: sessionController.value.connectionData!.username!,
    sessionController: sessionController,
  );
}

Future<void> _loginToRtm(SessionController sessionController) async {
  if (!sessionController.value.isLoggedIn &&
      sessionController.value.agoraRtmClient != null) {
    try {
      final token = sessionController.value.connectionData!.tempRtmToken ??
          sessionController.value.generatedRtmToken;
      if (token == null) {
        log('RTM token is null, cannot login', level: Level.error.value);
        return;
      }
      final loginResult =
          await sessionController.value.agoraRtmClient!.login(token);
      if (loginResult.$1.error) {
        log(
          'Error occurred while trying to login: ${loginResult.$1.reason}',
          level: Level.error.value,
        );
      } else {
        sessionController.value =
            sessionController.value.copyWith(isLoggedIn: true);
        log(
          'Username : ${sessionController.value.connectionData!.username} and rtmId : ${sessionController.value.generatedRtmId} logged in',
          level: Level.info.value,
        );
      }
    } catch (e) {
      log(
        'Error occurred while trying to login. ${e.toString()}',
        level: Level.error.value,
      );
    }
  }
}

Future<StreamChannel?> _createChannel({
  required String rtmChannelName,
  required AgoraRtmChannelEventHandler agoraRtmChannelEventHandler,
  required SessionController sessionController,
}) async {
  if (sessionController.value.agoraRtmClient == null) {
    return null;
  }

  final channelResult = await sessionController.value.agoraRtmClient!
      .createStreamChannel(rtmChannelName);

  if (channelResult.$1.error || channelResult.$2 == null) {
    log('Failed to create channel: ${channelResult.$1.reason}',
        level: Level.error.value);
    return null;
  }

  final channel = channelResult.$2!;

  await rtmChannelEventHandler(
    channel: channel,
    agoraRtmChannelEventHandler: agoraRtmChannelEventHandler,
    sessionController: sessionController,
  );
  return channel;
}

Future<void> _joinRtmChannel(
    AgoraRtmChannelEventHandler agoraRtmChannelEventHandler,
    SessionController sessionController) async {
  if (!sessionController.value.isInChannel) {
    try {
      final channel = await _createChannel(
        rtmChannelName:
            sessionController.value.connectionData?.rtmChannelName ??
                sessionController.value.connectionData!.channelName,
        agoraRtmChannelEventHandler: agoraRtmChannelEventHandler,
        sessionController: sessionController,
      );

      if (channel != null) {
        sessionController.value = sessionController.value.copyWith(
          agoraRtmChannel: channel,
        );

        final joinResult = await channel.join(
          token: sessionController.value.generatedRtmToken,
        );

        if (joinResult.$1.error) {
          log('RTM Join channel error : ${joinResult.$1.reason}',
              level: Level.error.value);
        } else {
          sessionController.value =
              sessionController.value.copyWith(isInChannel: true);
        }
      }
    } catch (e) {
      log('RTM Join channel error : ${e.toString()}', level: Level.error.value);
    }
  }
}

Future<void> sendUserData({
  required bool toChannel,
  required String username,
  String? peerRtmId,
  required SessionController sessionController,
}) async {
  int ts = DateTime.now().millisecondsSinceEpoch;

  var userData = UserData(
    rtmId: sessionController.value.generatedRtmId!,
    rtcId: sessionController.value.localUid,
    username: username,
    role: sessionController.value.clientRoleType.index,
  );

  var json = jsonEncode(userData);

  Message message = Message(text: json, ts: ts, offline: false);

  if (sessionController.value.agoraRtmChannel != null && toChannel) {
    // For channel messages, we need to publish to a topic or use presence
    // Since the new API uses topics, we'll use publish for now
    // Note: This may need adjustment based on your specific use case
    final publishResult = await sessionController.value.agoraRtmClient!.publish(
      sessionController.value.connectionData?.rtmChannelName ??
          sessionController.value.connectionData!.channelName,
      message.text,
      channelType: RtmChannelType.message,
    );
    if (publishResult.$1.error) {
      log('Failed to send message to channel: ${publishResult.$1.reason}',
          level: Level.error.value);
    } else {
      log('User data sent to channel', level: Level.info.value);
    }
  } else if (sessionController.value.agoraRtmClient != null &&
      !toChannel &&
      peerRtmId != null) {
    // For peer-to-peer messages, use publish with user channel type
    final publishResult = await sessionController.value.agoraRtmClient!.publish(
      peerRtmId,
      message.text,
      channelType: RtmChannelType.user,
    );
    if (publishResult.$1.error) {
      log('Failed to send message to peer: ${publishResult.$1.reason}',
          level: Level.error.value);
    } else {
      log('User data sent to peer', level: Level.info.value);
    }
  } else {
    log("No user in the channel", level: Level.warning.value);
  }
}
