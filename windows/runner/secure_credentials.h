#pragma once
#include <string>

// Reads only the current user's fixed credential store; never logs plaintext.
bool LoadSecureCredentials(std::string& payload);
bool LoadAccountToken(std::string& payload);
