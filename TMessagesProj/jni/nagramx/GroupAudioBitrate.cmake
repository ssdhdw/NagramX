# Keep NagramX's configurable group-call audio bitrate without modifying the
# pinned tgcalls submodule. Compile a generated copy with the small adaptation.
set(NAGRAM_GROUP_SOURCE "${CMAKE_CURRENT_SOURCE_DIR}/tgcalls/tgcalls/group/GroupInstanceCustomImpl.cpp")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${NAGRAM_GROUP_SOURCE}")
file(READ "${NAGRAM_GROUP_SOURCE}" NAGRAM_GROUP_CODE)
string(PREPEND NAGRAM_GROUP_CODE "#include \"nagramx/GroupAudioBitrate.h\"\n")
string(REPLACE "_onMutedSpeechActivityDetected(std::move(descriptor.onMutedSpeechActivityDetected)) {" "_onMutedSpeechActivityDetected(std::move(descriptor.onMutedSpeechActivityDetected)) {\n        nagramx::groupAudioBitrate.store(_outgoingAudioBitrateKbit * 1000);" NAGRAM_GROUP_CODE "${NAGRAM_GROUP_CODE}")
string(REPLACE "~GroupInstanceCustomInternal() {" "~GroupInstanceCustomInternal() {\n        nagramx::groupAudioBitrate.store(0);" NAGRAM_GROUP_CODE "${NAGRAM_GROUP_CODE}")
string(REPLACE "const uint8_t opusMinBitrateKbps" "const int opusMinBitrateKbps" NAGRAM_GROUP_CODE "${NAGRAM_GROUP_CODE}")
string(REPLACE "const uint8_t opusMaxBitrateKbps" "const int opusMaxBitrateKbps" NAGRAM_GROUP_CODE "${NAGRAM_GROUP_CODE}")
string(REPLACE "const uint8_t opusStartBitrateKbps" "const int opusStartBitrateKbps" NAGRAM_GROUP_CODE "${NAGRAM_GROUP_CODE}")
string(REPLACE "const int opusStartBitrateKbps = _outgoingAudioBitrateKbit;\n        const uint8_t opusPTimeMs = 120;" "const int opusStartBitrateKbps = _outgoingAudioBitrateKbit;\n        const uint8_t opusPTimeMs = _outgoingAudioBitrateKbit == 32 ? 120 : 10;" NAGRAM_GROUP_CODE "${NAGRAM_GROUP_CODE}")
foreach(NAGRAM_BITRATE_FIELD min_bitrate_bps start_bitrate_bps max_bitrate_bps)
    string(REPLACE "preferences.${NAGRAM_BITRATE_FIELD} = 32000;" "preferences.${NAGRAM_BITRATE_FIELD} = _outgoingAudioBitrateKbit * 1000;" NAGRAM_GROUP_CODE "${NAGRAM_GROUP_CODE}")
endforeach()
file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/nagramx")
set(NAGRAM_GROUP_GENERATED "${CMAKE_CURRENT_BINARY_DIR}/nagramx/GroupInstanceCustomImpl.cpp")
file(WRITE "${NAGRAM_GROUP_GENERATED}" "${NAGRAM_GROUP_CODE}")
set_source_files_properties("${NAGRAM_GROUP_GENERATED}" PROPERTIES
        INCLUDE_DIRECTORIES "${CMAKE_CURRENT_SOURCE_DIR}/tgcalls/tgcalls/group")

set(NAGRAM_VOICE_SOURCE "${CMAKE_CURRENT_SOURCE_DIR}/voip/webrtc/media/engine/webrtc_voice_engine.cc")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${NAGRAM_VOICE_SOURCE}")
file(READ "${NAGRAM_VOICE_SOURCE}" NAGRAM_VOICE_CODE)
string(REPLACE "\r\n" "\n" NAGRAM_VOICE_CODE "${NAGRAM_VOICE_CODE}")
set(NAGRAM_VOICE_ANCHOR "    UpdateAllowedBitrateRange();\n\n    // Encoder will only use two channels")
string(FIND "${NAGRAM_VOICE_CODE}" "${NAGRAM_VOICE_ANCHOR}" NAGRAM_VOICE_OFFSET)
if(NAGRAM_VOICE_OFFSET EQUAL -1)
    message(FATAL_ERROR "Cannot locate the WebRTC group audio bitrate hook")
endif()
string(PREPEND NAGRAM_VOICE_CODE "#include \"nagramx/GroupAudioBitrate.h\"\n")
string(REPLACE "${NAGRAM_VOICE_ANCHOR}" [=[    const int customAudioBitrate = nagramx::groupAudioBitrate.load();
    if (customAudioBitrate != 0) {
      config_.send_codec_spec->target_bitrate_bps = customAudioBitrate;
      config_.max_bitrate_bps = customAudioBitrate;
      config_.min_bitrate_bps = customAudioBitrate;
    }
    UpdateAllowedBitrateRange();

    // Encoder will only use two channels]=] NAGRAM_VOICE_CODE "${NAGRAM_VOICE_CODE}")
set(NAGRAM_VOICE_GENERATED "${CMAKE_CURRENT_BINARY_DIR}/nagramx/webrtc_voice_engine.cc")
file(WRITE "${NAGRAM_VOICE_GENERATED}" "${NAGRAM_VOICE_CODE}")
