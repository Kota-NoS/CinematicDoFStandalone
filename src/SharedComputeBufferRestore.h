#pragma once
#include <d3d11.h>
#include <wrl/client.h>

// b5 belongs to Community Shaders outside our dispatch. In particular HDR
// output reads its TonemapOwner here, even when no HUD draws take place.
class SharedComputeBufferRestore final
{
public:
    explicit SharedComputeBufferRestore(ID3D11DeviceContext* context) : context_(context)
    {
        context_->CSGetConstantBuffers(5, 1, saved_.GetAddressOf());
    }
    ~SharedComputeBufferRestore()
    {
        auto* buffer = saved_.Get();
        context_->CSSetConstantBuffers(5, 1, &buffer);
    }
    SharedComputeBufferRestore(const SharedComputeBufferRestore&) = delete;
    SharedComputeBufferRestore& operator=(const SharedComputeBufferRestore&) = delete;
private:
    ID3D11DeviceContext* context_;
    Microsoft::WRL::ComPtr<ID3D11Buffer> saved_;
};
