#ifndef IBNDETECTED_CORE_EXPORTS
#define IBNDETECTED_CORE_EXPORTS
#endif
#include "bridge/ibndetected_api.h"

#include "attachment/attach.h"
#include "execution/execute.h"
#include "memory/memory.h"

#include <windows.h>

#include <algorithm>
#include <cstring>
#include <memory>
#include <mutex>
#include <string>

namespace
{
    struct ibn_context_t final
    {
        std::mutex mutex;
        memory_t memory;
        attachment_t attachment{ memory };
        executor_t executor{ attachment };
        bool attached = false;
    };

    void write_error(char* buffer, int buffer_len, const std::string& message)
    {
        if (!buffer || buffer_len <= 0)
            return;

        const std::size_t max_copy = static_cast<std::size_t>(buffer_len - 1);
        const std::size_t copy_len = (std::min)(max_copy, message.size());
        if (copy_len > 0)
            std::memcpy(buffer, message.data(), copy_len);
        buffer[copy_len] = '\0';
    }

    bool is_handle_alive(HANDLE process_handle)
    {
        if (!process_handle)
            return false;

        DWORD exit_code = 0;
        if (!GetExitCodeProcess(process_handle, &exit_code))
            return false;

        return exit_code == STILL_ACTIVE;
    }
}

void* __cdecl ibn_create()
{
    return new (std::nothrow) ibn_context_t();
}

void __cdecl ibn_destroy(void* ctx)
{
    delete static_cast<ibn_context_t*>(ctx);
}

int __cdecl ibn_attach(void* ctx, const char* process_name, char* error_buf, int error_buf_len)
{
    if (!ctx)
    {
        write_error(error_buf, error_buf_len, "invalid context");
        return 0;
    }

    auto* state = static_cast<ibn_context_t*>(ctx);
    std::lock_guard<std::mutex> lock(state->mutex);

    state->attached = false;
    state->executor.reset();

    const char* target = (process_name && process_name[0] != '\0') ? process_name : "RobloxPlayerBeta.exe";
    if (!state->attachment.attach(target))
    {
        write_error(error_buf, error_buf_len, state->attachment.last_error());
        return 0;
    }

    state->attached = true;
    write_error(error_buf, error_buf_len, "");
    return 1;
}

int __cdecl ibn_refresh(void* ctx, char* error_buf, int error_buf_len)
{
    if (!ctx)
    {
        write_error(error_buf, error_buf_len, "invalid context");
        return 0;
    }

    auto* state = static_cast<ibn_context_t*>(ctx);
    std::lock_guard<std::mutex> lock(state->mutex);

    if (!state->attached || !is_handle_alive(state->memory.get_process_handle()))
    {
        state->attached = false;
        state->memory.detach();
        state->executor.reset();
        write_error(error_buf, error_buf_len, "not attached");
        return 0;
    }

    if (!state->attachment.refresh())
    {
        write_error(error_buf, error_buf_len, state->attachment.last_error());
        return 0;
    }

    write_error(error_buf, error_buf_len, "");
    return 1;
}

void __cdecl ibn_detach(void* ctx)
{
    if (!ctx)
        return;

    auto* state = static_cast<ibn_context_t*>(ctx);
    std::lock_guard<std::mutex> lock(state->mutex);

    state->attached = false;
    state->memory.detach();
    state->executor.reset();
}

int __cdecl ibn_execute(void* ctx, const char* source, char* error_buf, int error_buf_len)
{
    if (!ctx)
    {
        write_error(error_buf, error_buf_len, "invalid context");
        return 0;
    }

    auto* state = static_cast<ibn_context_t*>(ctx);
    std::lock_guard<std::mutex> lock(state->mutex);

    if (!state->attached || !is_handle_alive(state->memory.get_process_handle()))
    {
        state->attached = false;
        state->memory.detach();
        state->executor.reset();
        write_error(error_buf, error_buf_len, "not attached to Roblox; click Attach first");
        return 0;
    }

    const std::string code = source ? std::string(source) : std::string();
    std::string error;
    if (!state->executor.execute(code, error))
    {
        write_error(error_buf, error_buf_len, error);
        return 0;
    }

    write_error(error_buf, error_buf_len, "");
    return 1;
}

std::uint32_t __cdecl ibn_get_process_id(void* ctx)
{
    if (!ctx)
        return 0;

    auto* state = static_cast<ibn_context_t*>(ctx);
    std::lock_guard<std::mutex> lock(state->mutex);
    return state->attached ? state->memory.get_process_id() : 0;
}
