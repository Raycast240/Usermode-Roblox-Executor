#pragma once

#include <cstdint>

#ifdef IBNDETECTED_CORE_EXPORTS
#define IBN_API __declspec(dllexport)
#else
#define IBN_API __declspec(dllimport)
#endif

extern "C"
{
    IBN_API void* __cdecl ibn_create();
    IBN_API void __cdecl ibn_destroy(void* ctx);
    IBN_API int __cdecl ibn_attach(void* ctx, const char* process_name, char* error_buf, int error_buf_len);
    IBN_API int __cdecl ibn_refresh(void* ctx, char* error_buf, int error_buf_len);
    IBN_API void __cdecl ibn_detach(void* ctx);
    IBN_API int __cdecl ibn_execute(void* ctx, const char* source, char* error_buf, int error_buf_len);
    IBN_API std::uint32_t __cdecl ibn_get_process_id(void* ctx);
}
