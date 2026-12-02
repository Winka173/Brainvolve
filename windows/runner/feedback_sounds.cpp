#include "feedback_sounds.h"

#include <windows.h>
#include <mmsystem.h>

#include <filesystem>
#include <string>

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

namespace {

bool IsMemoryCue(const std::string& name) {
  if (name.size() < 13 || name.compare(0, 7, "memory_") != 0 ||
      name[name.size() - 2] != '_' || name.back() < '1' || name.back() > '5') {
    return false;
  }
  const auto voice = name.substr(7, name.size() - 9);
  return voice == "soft" || voice == "bell" || voice == "reed";
}

bool PlayCue(const std::string& name) {
  if (name != "correct" && name != "review" && name != "complete" &&
      !IsMemoryCue(name)) {
    return false;
  }
  std::wstring module(32768, L'\0');
  const DWORD copied = GetModuleFileNameW(nullptr, module.data(),
                                         static_cast<DWORD>(module.size()));
  if (copied == 0 || copied >= static_cast<DWORD>(module.size())) {
    return false;
  }
  module.resize(copied);
  const auto file = std::filesystem::path(module).parent_path() /
                    L"data/flutter_assets/assets/audio" / (name + ".wav");
  return PlaySoundW(file.c_str(), nullptr, SND_ASYNC | SND_FILENAME | SND_NODEFAULT) != FALSE;
}

}  // namespace

void StopFeedbackSounds() {
  PlaySoundW(nullptr, nullptr, 0);
}

void RegisterFeedbackSounds(flutter::BinaryMessenger* messenger) {
  flutter::MethodChannel<flutter::EncodableValue> channel(
      messenger, "cognivia/audio", &flutter::StandardMethodCodec::GetInstance());
  channel.SetMethodCallHandler([](const auto& call, auto result) {
    if (call.method_name() == "stop") {
      StopFeedbackSounds();
      result->Success();
    } else if (call.method_name() == "play") {
      const auto* name = call.arguments()
          ? std::get_if<std::string>(call.arguments())
          : nullptr;
      result->Success(flutter::EncodableValue(name && PlayCue(*name)));
    } else {
      result->NotImplemented();
    }
  });
}
