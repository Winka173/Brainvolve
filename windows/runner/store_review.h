#ifndef RUNNER_STORE_REVIEW_H_
#define RUNNER_STORE_REVIEW_H_

#include <flutter/binary_messenger.h>
#include <windows.h>

// "cognivia/store": `review` opens the Microsoft Store's own rating dialog
// over |window|. See lib/core/platform/review_prompt.dart.
void RegisterStoreReview(flutter::BinaryMessenger* messenger, HWND window);

#endif  // RUNNER_STORE_REVIEW_H_
