#include "secure_credentials.h"
#include <windows.h>
#include <wincrypt.h>
#include <shlobj.h>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <vector>

namespace {
int HexDigit(unsigned char c) {
  if (c >= '0' && c <= '9') return c - '0';
  if (c >= 'a' && c <= 'f') return c - 'a' + 10;
  if (c >= 'A' && c <= 'F') return c - 'A' + 10;
  return -1;
}
}

bool LoadProtectedValue(const wchar_t* filename, std::string& payload) {
  payload.clear();
  PWSTR local = nullptr;
  if (FAILED(SHGetKnownFolderPath(FOLDERID_LocalAppData, 0, nullptr, &local))) return false;
  const auto path = std::filesystem::path(local) / L"BinanceQuant" / filename;
  CoTaskMemFree(local);
  std::ifstream file(path, std::ios::binary);
  if (!file) return false;
  file.seekg(0, std::ios::end);
  if (file.tellg() <= 0 || file.tellg() > 64 * 1024) return false;
  file.seekg(0);
  std::string text((std::istreambuf_iterator<char>(file)), {});
  if (text.empty() || text.size() > 64 * 1024) return false;
  // PowerShell editions write either UTF-8 or BOM-marked UTF-16LE hex text.
  if (text.size() >= 2 && static_cast<unsigned char>(text[0]) == 255 &&
      static_cast<unsigned char>(text[1]) == 254) {
    if (text.size() % 2 != 0) return false;
    std::string ascii;
    for (size_t i = 2; i < text.size(); i += 2) {
      if (text[i + 1] != 0) return false;
      ascii.push_back(text[i]);
    }
    text = std::move(ascii);
  } else if (text.size() >= 3 && static_cast<unsigned char>(text[0]) == 239 &&
             static_cast<unsigned char>(text[1]) == 187 &&
             static_cast<unsigned char>(text[2]) == 191) {
    text.erase(0, 3);
  }
  std::vector<BYTE> encrypted;
  int high = -1;
  for (unsigned char c : text) {
    if (c == ' ' || c == '\r' || c == '\n' || c == '\t') continue;
    const int digit = HexDigit(c);
    if (digit < 0) return false;
    if (high < 0) high = digit;
    else {
      encrypted.push_back(static_cast<BYTE>(high * 16 + digit));
      high = -1;
    }
  }
  if (high >= 0 || encrypted.empty()) return false;
  DATA_BLOB input{static_cast<DWORD>(encrypted.size()), encrypted.data()};
  DATA_BLOB clear{};
  if (!CryptUnprotectData(&input, nullptr, nullptr, nullptr, nullptr,
                         CRYPTPROTECT_UI_FORBIDDEN, &clear)) return false;
  bool ok = false;
  if (clear.cbData > 0 && clear.cbData % sizeof(wchar_t) == 0) {
    const auto wide = reinterpret_cast<const wchar_t*>(clear.pbData);
    const int count = static_cast<int>(clear.cbData / sizeof(wchar_t));
    const int size = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, wide,
                                       count, nullptr, 0, nullptr, nullptr);
    if (size > 0) {
      payload.resize(size);
      ok = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, wide, count,
                              payload.data(), size, nullptr, nullptr) == size;
    }
  }
  SecureZeroMemory(clear.pbData, clear.cbData);
  LocalFree(clear.pbData);
  if (!ok) payload.clear();
  return ok;
}

bool LoadSecureCredentials(std::string& payload) {
  return LoadProtectedValue(L"client.dpapi", payload);
}

bool LoadAccountToken(std::string& payload) {
  return LoadProtectedValue(L"account.dpapi", payload);
}
