#pragma once
#include <Windows.h>
#include <cstdint>

namespace CDoF::GalleryIntegration {
inline std::uint32_t GetPreviewTargetID() noexcept
{
    using Query = std::uint32_t(*)() noexcept;
    static Query query{};
    if (!query) {
        auto module=GetModuleHandleW(L"OutfitGallery.dll");
        if (!module) return 0;
        query=reinterpret_cast<Query>(GetProcAddress(module,"OutfitGallery_GetPreviewTargetV1"));
        if (!query) return 0;
    }
    return query();
}
}
