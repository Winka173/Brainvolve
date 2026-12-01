#ifndef RUNNER_BACKUP_FILE_DIALOG_H_
#define RUNNER_BACKUP_FILE_DIALOG_H_

#include <windows.h>
#include <flutter/binary_messenger.h>

void RegisterBackupFileDialog(flutter::BinaryMessenger* messenger, HWND owner);

#endif
