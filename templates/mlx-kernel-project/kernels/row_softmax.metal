// Standalone Apple Metal Shading Language (MSL 3.1) online-style row softmax kernel.
// Try in Neovim:
//   <leader>am  -> :MetalCheck (Apple xcrun metal compiler diagnostics)
//   <leader>aA  -> :MetalViewAir (Godbolt-style Apple AIR LLVM IR viewer w/ line sync!)
//   <leader>aM  -> :MetalMetallibInfo (build .metallib & inspect with metal-objdump)

#include <metal_stdlib>
using namespace metal;

kernel void row_softmax(
    device const float* inp [[buffer(0)]],
    device float* out [[buffer(1)]],
    constant uint& cols [[buffer(2)]],
    uint row [[threadgroup_position_in_grid]],
    uint tid [[thread_index_in_threadgroup]],
    uint tg_size [[threads_per_threadgroup]],
    uint simd_lane [[thread_index_in_simdgroup]],
    uint simd_id [[simdgroup_index_in_threadgroup]]
) {
    constexpr uint SIMD_SIZE = 32;
    threadgroup float smem[32];

    const uint base = row * cols;
    const uint num_simds = (tg_size + SIMD_SIZE - 1) / SIMD_SIZE;

    // Pass 1: Row max (SIMD-group + threadgroup reduction)
    float local_max = -INFINITY;
    for (uint c = tid; c < cols; c += tg_size) {
        local_max = max(local_max, inp[base + c]);
    }
    local_max = simd_max(local_max);
    if (simd_lane == 0) {
        smem[simd_id] = local_max;
    }
    threadgroup_barrier(mem_flags::mem_threadgroup);

    float row_max = (tid < num_simds) ? smem[tid] : -INFINITY;
    row_max = simd_max(row_max);
    if (tid == 0) {
        smem[0] = row_max;
    }
    threadgroup_barrier(mem_flags::mem_threadgroup);
    row_max = smem[0];

    // Pass 2: Exp & sum
    float local_sum = 0.0f;
    for (uint c = tid; c < cols; c += tg_size) {
        float e = metal::fast::exp(inp[base + c] - row_max);
        out[base + c] = e;
        local_sum += e;
    }
    local_sum = simd_sum(local_sum);
    if (simd_lane == 0) {
        smem[simd_id] = local_sum;
    }
    threadgroup_barrier(mem_flags::mem_threadgroup);

    float total = (tid < num_simds) ? smem[tid] : 0.0f;
    total = simd_sum(total);
    if (tid == 0) {
        smem[0] = 1.0f / total;
    }
    threadgroup_barrier(mem_flags::mem_threadgroup);

    // Pass 3: Normalize
    const float inv_sum = smem[0];
    for (uint c = tid; c < cols; c += tg_size) {
        out[base + c] *= inv_sum;
    }
}
