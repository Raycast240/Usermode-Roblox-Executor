#pragma once

#define signature_constant_resource 101
#define signature_linear_a_resource 102
#define signature_linear_b_resource 103
#define signature_quadratic_resource 104
#define env_rc 105

#ifndef RC_INVOKED

#include <array>
#include <cstddef>
#include <cstdint>
namespace offsets
{
    namespace data_model
    {
        inline constexpr std::uintptr_t pointer = 0x8f87688;
        inline constexpr std::uintptr_t real = 0x1f8;
    }

    namespace instance
    {
        inline constexpr std::uintptr_t name = 0x68;
        inline constexpr std::uintptr_t name_string = 0x0;
        inline constexpr std::uintptr_t children = 0x70;
        inline constexpr std::uintptr_t children_end = 0x8;
    }

    namespace module_script
    {
        inline constexpr std::uintptr_t self = 0x8;
        inline constexpr std::uintptr_t is_core_script = 0x130;
        inline constexpr std::uintptr_t state = 0x138;
        inline constexpr std::uintptr_t pointer = 0x120;
    }

    namespace bytecode
    {
        inline constexpr std::uintptr_t pointer = 0x18;
        inline constexpr std::uintptr_t size = 0x28;
    }

    namespace dyn_bytecode
    {
        inline constexpr std::uint32_t key_value = 0x74171870;
        inline constexpr std::array<std::uint8_t, 4> marker{0x32, 0xc4, 0x6a, 1};
        inline constexpr std::size_t minimum_payload = 256;
        inline constexpr std::size_t maximum_payload = 64 * 1024 * 1024;
    }
}

#endif
