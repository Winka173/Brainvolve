#include "backup_file_dialog.h"

#include <shobjidl.h>
#include <wrl/client.h>

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include "utils.h"

namespace {

HRESULT PickBackupPath(HWND owner, bool save, std::string* path) {
  Microsoft::WRL::ComPtr<IFileDialog> dialog;
  HRESULT status = CoCreateInstance(
      save ? CLSID_FileSaveDialog : CLSID_FileOpenDialog, nullptr,
      CLSCTX_INPROC_SERVER, IID_PPV_ARGS(dialog.GetAddressOf()));
  if (FAILED(status)) return status;

  FILEOPENDIALOGOPTIONS options{};
  status = dialog->GetOptions(&options);
  if (FAILED(status)) return status;
  status = dialog->SetOptions(options | FOS_FORCEFILESYSTEM | FOS_NOCHANGEDIR);
  if (FAILED(status)) return status;

  const COMDLG_FILTERSPEC types[] = {{L"Cognivia backup (*.json)", L"*.json"}};
  status = dialog->SetFileTypes(1, types);
  if (FAILED(status)) return status;

  if (save) {
    status = dialog->SetFileName(L"cognivia-progress.json");
    if (FAILED(status)) return status;
    status = dialog->SetDefaultExtension(L"json");
    if (FAILED(status)) return status;
  }

  status = dialog->Show(owner);
  if (FAILED(status)) return status;

  Microsoft::WRL::ComPtr<IShellItem> item;
  status = dialog->GetResult(item.GetAddressOf());
  if (FAILED(status)) return status;

  PWSTR wide_path = nullptr;
  status = item->GetDisplayName(SIGDN_FILESYSPATH, &wide_path);
  if (SUCCEEDED(status)) {
    *path = Utf8FromUtf16(wide_path);
    CoTaskMemFree(wide_path);
  }
  return status;
}

}  // namespace

void RegisterBackupFileDialog(flutter::BinaryMessenger* messenger, HWND owner) {
  flutter::MethodChannel<flutter::EncodableValue> channel(
      messenger, "cognivia/backup",
      &flutter::StandardMethodCodec::GetInstance());
  channel.SetMethodCallHandler([owner](const auto& call, auto result) {
    const bool save = call.method_name() == "savePath";
    if (!save && call.method_name() != "pickPath") {
      result->NotImplemented();
      return;
    }

    std::string path;
    const HRESULT status = PickBackupPath(owner, save, &path);
    if (status == HRESULT_FROM_WIN32(ERROR_CANCELLED)) {
      result->Success();
    } else if (FAILED(status) || path.empty()) {
      result->Error("file_unavailable");
    } else {
      result->Success(flutter::EncodableValue(path));
    }
  });
}
