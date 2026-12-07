/*
 * oneclick-launcher.c — tiny Windows GUI launcher for the "One-Click Run" folder.
 * Starts .\bin\Pealos.exe relative to its own directory with no console window.
 */
#define UNICODE
#define _UNICODE
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <wchar.h>

static void show_error(const wchar_t *msg) {
  MessageBoxW(NULL, msg, L"Pealos", MB_OK | MB_ICONERROR);
}

static const wchar_t *rest_of_cmdline(void) {
  const wchar_t *p = GetCommandLineW();
  if (!p) return L"";
  if (*p == L'"') {
    p++;
    while (*p && *p != L'"') p++;
    if (*p == L'"') p++;
  } else {
    while (*p && *p != L' ' && *p != L'\t') p++;
  }
  while (*p == L' ' || *p == L'\t') p++;
  return p;
}

int WINAPI WinMain(HINSTANCE hInst, HINSTANCE hPrev, LPSTR lpCmdLine, int nCmdShow) {
  (void)hInst;
  (void)hPrev;
  (void)lpCmdLine;

  wchar_t self[4096];
  DWORD n = GetModuleFileNameW(NULL, self, (DWORD)(sizeof(self) / sizeof(self[0])));
  if (n == 0 || n >= sizeof(self) / sizeof(self[0])) {
    show_error(L"Could not determine launcher location.");
    return 1;
  }

  wchar_t *sep = wcsrchr(self, L'\\');
  if (!sep) sep = wcsrchr(self, L'/');
  if (!sep) {
    show_error(L"Invalid launcher path.");
    return 1;
  }
  *sep = L'\0';

  wchar_t workdir[4096];
  wchar_t target[4096];
  if (_snwprintf(workdir, 4096, L"%ls\\bin", self) < 0 ||
      _snwprintf(target, 4096, L"%ls\\bin\\Pealos.exe", self) < 0) {
    show_error(L"Launcher path is too long.");
    return 1;
  }

  const wchar_t *args = rest_of_cmdline();
  wchar_t cmdline[8192];
  if (args && args[0]) {
    if (_snwprintf(cmdline, 8192, L"\"%ls\" %ls", target, args) < 0) {
      show_error(L"Command line is too long.");
      return 1;
    }
  } else {
    if (_snwprintf(cmdline, 8192, L"\"%ls\"", target) < 0) {
      show_error(L"Command line is too long.");
      return 1;
    }
  }

  STARTUPINFOW si;
  PROCESS_INFORMATION pi;
  ZeroMemory(&si, sizeof(si));
  si.cb = sizeof(si);
  si.dwFlags = STARTF_USESHOWWINDOW;
  si.wShowWindow = (WORD)nCmdShow;
  ZeroMemory(&pi, sizeof(pi));

  if (!CreateProcessW(target, cmdline, NULL, NULL, FALSE, 0, NULL, workdir, &si, &pi)) {
    show_error(
      L"Could not start Pealos (bin\\Pealos.exe not found).\n\n"
      L"Keep Pealos.exe inside the \"One-Click Run\" folder together with the \"bin\" folder."
    );
    return 1;
  }

  CloseHandle(pi.hThread);
  CloseHandle(pi.hProcess);
  return 0;
}
