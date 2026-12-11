#pragma once

namespace CDoF::detail
{
    // Older CDoF thunks may remain inside another renderer's saved call chain.
    // Only the outermost invocation may replay geometry or mutate GPU state.
    class DirectDrawInvocation
    {
    public:
        DirectDrawInvocation() noexcept : outermost_(depth_++ == 0) {}
        ~DirectDrawInvocation() { --depth_; }
        DirectDrawInvocation(const DirectDrawInvocation&) = delete;
        DirectDrawInvocation& operator=(const DirectDrawInvocation&) = delete;
        [[nodiscard]] bool IsOutermost() const noexcept { return outermost_; }
    private:
        inline static thread_local unsigned depth_{};
        bool outermost_;
    };
}
