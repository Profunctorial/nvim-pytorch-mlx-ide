// mlx:body
// Apple Silicon 32-wide SIMD-group RMSNorm kernel body for mx.fast.metal_kernel
// Inputs:  inp (rows, cols), weight (cols,)
// Output:  out (rows, cols)
// Template params: T (float | half | bfloat), COLS (int)

constexpr uint SIMD_SIZE = 32;
threadgroup float shared_sums[32];

const uint row = threadgroup_position_in_grid.x;
const uint tid = thread_position_in_threadgroup.x;
const uint tg_size = threads_per_threadgroup.x;
const uint simd_lane = thread_index_in_simdgroup;
const uint simd_id = simdgroup_index_in_threadgroup;
const uint num_simds = (tg_size + SIMD_SIZE - 1) / SIMD_SIZE;

const uint row_offset = row * COLS;

// 1. Accumulate sum of squares in FP32 for numerical stability
float local_ss = 0.0f;
for (uint c = tid; c < COLS; c += tg_size) {
    float v = float(inp[row_offset + c]);
    local_ss += v * v;
}

// 2. Intra-SIMD reduction (hardware 32-lane warp reduction on Apple GPUs)
local_ss = simd_sum(local_ss);
if (simd_lane == 0) {
    shared_sums[simd_id] = local_ss;
}
threadgroup_barrier(mem_flags::mem_threadgroup);

// 3. Cross-SIMD reduction in first SIMD group
float total_ss = (tid < num_simds) ? shared_sums[tid] : 0.0f;
total_ss = simd_sum(total_ss);
if (tid == 0) {
    shared_sums[0] = rsqrt(total_ss / float(COLS) + 1e-6f);
}
threadgroup_barrier(mem_flags::mem_threadgroup);

const float inv_rms = shared_sums[0];

// 4. Normalize and apply learned weight
for (uint c = tid; c < COLS; c += tg_size) {
    float v = float(inp[row_offset + c]);
    float w = float(weight[c]);
    out[row_offset + c] = T(v * inv_rms * w);
}
