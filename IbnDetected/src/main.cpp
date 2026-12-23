#include "attachment/attach.h"
#include "execution/execute.h"
#include "memory/memory.h"

#include <windows.h>

#include <filesystem>
#include <fstream>
#include <iostream>
#include <iterator>
#include <string>

namespace
{
    int fail(const std::string& message)
    {
        std::cerr << message << '\n';
        std::cin.get();
        return 1;
    }
}

int main()
{
    memory_t memory;
    attachment_t attachment(memory);
    if (!attachment.attach("RobloxPlayerBeta.exe"))
        return fail("failed to attach: " + attachment.last_error());

    std::wstring path(32768, L'\0');
    path.resize(GetModuleFileNameW(nullptr, path.data(), static_cast<DWORD>(path.size())));
    const auto script = std::filesystem::path(path).parent_path() / "main.luau";

    std::ifstream file(script, std::ios::binary);
    if (!file)
        return fail("failed to open " + script.string());

    const std::string source{ std::istreambuf_iterator<char>(file), std::istreambuf_iterator<char>() };

    executor_t executor(attachment);
    std::string error;
    if (!executor.execute(source, error))
        return fail(error);

    std::cout << "initialized\n";
    std::cin.get();
    return 0;
}