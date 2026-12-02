#ifndef RUNNER_FEEDBACK_SOUNDS_H_
#define RUNNER_FEEDBACK_SOUNDS_H_

#include <flutter/binary_messenger.h>

void RegisterFeedbackSounds(flutter::BinaryMessenger* messenger);
void StopFeedbackSounds();

#endif  // RUNNER_FEEDBACK_SOUNDS_H_
