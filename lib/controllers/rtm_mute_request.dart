import 'dart:convert';
import 'dart:developer';

import 'package:agora_rtm/agora_rtm.dart';
import 'package:agora_uikit/controllers/session_controller.dart';
import 'package:agora_uikit/models/agora_rtm_mute_request.dart';
import 'package:agora_uikit/models/rtm_message.dart';
import 'package:agora_uikit/src/enums.dart';

Future<void> hostControl({
  required int index,
  required bool mute,
  required SessionController sessionController,
  required Device device,
}) async {
  String? peerId;

  var muteRequest = MuteRequest(
    rtcId: sessionController.value.users[index].uid,
    mute: mute,
    device: device.index,
    isForceful: false,
  );

  var json = jsonEncode(muteRequest);
  Message message = Message(text: json);
  
  for (var entry in sessionController.value.uidToUserIdMap!.entries) {
    if (entry.key == sessionController.value.users[index].uid) {
      peerId = entry.value;
      if (sessionController.value.isLoggedIn && peerId != null) {
        final publishResult = await sessionController.value.agoraRtmClient!
            .publish(
          peerId,
          message.text,
          channelType: RtmChannelType.user,
        );
        if (publishResult.$1.error) {
          log("Failed to send mute request: ${publishResult.$1.reason}", level: Level.warning.value);
        }
        return;
      } else {
        log("User not logged in", level: Level.warning.value);
        return;
      }
    }
  }
  log("Peer RTM ID not found", level: Level.warning.value);
}
