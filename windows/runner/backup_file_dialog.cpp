#include "backup_file_dialog.h"

#include <shobjidl.h>
#include <wrl/client.h>

#include <regex>
#include <variant>

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include "utils.h"

namespace {

HRESULT PickBackupPath(HWND owner, const wchar_t* filename, bool csv,
                       std::string* path) {
  Microsoft::WRL::ComPtr<IFileDialog> dialog;
  HRESULT status = CoCreateInstance(
      filename ? CLSID_FileSaveDialog : CLSID_FileOpenDialog, nullptr,
      CLSCTX_INPROC_SERVER, IID_PPV_ARGS(dialog.GetAddressOf()));
  if (FAILED(status)) return status;

  FILEOPENDIALOGOPTIONS options{};
  status = dialog->GetOptions(&options);
  if (FAILED(status)) return status;
  status = dialog->SetOptions(options | FOS_FORCEFILESYSTEM | FOS_NOCHANGEDIR);
  if (FAILED(status)) return status;

  const COMDLG_FILTERSPEC type = csv
      ? COMDLG_FILTERSPEC{L"CSV (*.csv)", L"*.csv"}
      : COMDLG_FILTERSPEC{L"JSON (*.json)", L"*.json"};
  status = dialog->SetFileTypes(1, &type);
  if (FAILED(status)) return status;

  if (filename) {
    status = dialog->SetFileName(filename);
    if (FAILED(status)) return status;
    status = dialog->SetDefaultExtension(csv ? L"csv" : L"json");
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

    const wchar_t* filename = nullptr;
    std::wstring history_filename;
    bool csv = false;
    if (save) {
      const auto* name = call.arguments()
          ? std::get_if<std::string>(call.arguments()) : nullptr;
      if (!name || *name == "brainvolve-progress.json") {
        filename = L"brainvolve-progress.json";
      } else if (*name == "brainvolve-history.json") {
        filename = L"brainvolve-history.json";
      } else if (*name == "brainvolve-history.csv") {
        filename = L"brainvolve-history.csv";
        csv = true;
      } else if (std::regex_match(*name, std::regex(
                     R"(brainvolve-history-part-[1-9][0-9]{0,8}\.(csv|json))"))) {
        history_filename.assign(name->begin(), name->end());
        filename = history_filename.c_str();
        csv = name->compare(name->size() - 4, 4, ".csv") == 0;
      } else {
        result->Error("file_unavailable");
        return;
      }
    }

    std::string path;
    const HRESULT status = PickBackupPath(owner, filename, csv, &path);
    if (status == HRESULT_FROM_WIN32(ERROR_CANCELLED)) {
      result->Success();
    } else if (FAILED(status) || path.empty()) {
      result->Error("file_unavailable");
    } else {
      result->Success(flutter::EncodableValue(path));
    }
  });
}
