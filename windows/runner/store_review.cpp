#include "store_review.h"

// Classic COM support for C++/WinRT (IInitializeWithWindow) needs these
// before the WinRT headers.
#include <unknwn.h>
#include <shobjidl_core.h>

#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Services.Store.h>

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <string>

namespace {

using flutter::EncodableValue;
using Result = std::shared_ptr<flutter::MethodResult<EncodableValue>>;

// The Store's own rating dialog over the app's window (Windows 10 1809 and
// later). "done", "canceled", "offline" or "unavailable"; never throws.
winrt::fire_and_forget Review(HWND window, Result result) {
  using namespace winrt::Windows::Services::Store;
  std::string answer = "unavailable";
  winrt::apartment_context ui;
  try {
    auto context = StoreContext::GetDefault();
    winrt::check_hresult(
        context.as<::IInitializeWithWindow>()->Initialize(window));
    // A copy that did not come from the Store has no page to rate.
    auto license = co_await context.GetAppLicenseAsync();
    if (license && license.IsActive()) {
      auto rated = co_await context.RequestRateAndReviewAppAsync();
      switch (rated.Status()) {
        case StoreRateAndReviewStatus::Succeeded:
          answer = "done";
          break;
        case StoreRateAndReviewStatus::CanceledByUser:
          answer = "canceled";
          break;
        case StoreRateAndReviewStatus::NetworkError:
          answer = "offline";
          break;
        default:
          break;
      }
    }
  } catch (...) {
    answer = "unavailable";
  }
  co_await ui;
  result->Success(EncodableValue(answer));
}

}  // namespace

void RegisterStoreReview(flutter::BinaryMessenger* messenger, HWND window) {
  flutter::MethodChannel<EncodableValue> channel(
      messenger, "cognivia/store",
      &flutter::StandardMethodCodec::GetInstance());
  channel.SetMethodCallHandler([window](const auto& call, auto result) {
    if (call.method_name() == "review") {
      Review(window, Result(std::move(result)));
    } else {
      result->NotImplemented();
    }
  });
}
