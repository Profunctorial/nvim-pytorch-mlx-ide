#pragma once
// Clangd compatibility shim for Apple Metal Shading Language (MSL 3.x) & MLX kernels.
// Included automatically via ~/.config/clangd/config.yaml ONLY when clangd indexes .metal files
// (never passed to `xcrun metal`, which uses Apple's real Metal compiler & headers).

#include <cstddef>
#include <cstdint>
#include <limits>
#include <type_traits>

// Metal address-space & function qualifiers (valid in MSL, no-ops for host clangd AST)
#ifndef kernel
#define kernel
#endif
#ifndef vertex
#define vertex
#endif
#ifndef fragment
#define fragment
#endif
#ifndef device
#define device
#endif
#ifndef constant
#define constant
#endif
#ifndef threadgroup
#define threadgroup
#endif
#ifndef threadgroup_imageblock
#define threadgroup_imageblock
#endif
#ifndef thread
#define thread
#endif
#ifndef ray_data
#define ray_data
#endif
#ifndef object_data
#define object_data
#endif
#ifndef METAL_FUNC
#define METAL_FUNC inline
#endif

// Metal scalar types
using uchar = unsigned char;
using ushort = unsigned short;
using uint = unsigned int;
using ulong = unsigned long;
using half = __fp16;

// MSL 3.1 bfloat16 (Apple M2/M3/M4 MLX inference type)
struct bfloat {
  uint16_t bits;
  constexpr bfloat() noexcept = default;
  constexpr bfloat(float v) noexcept : bits(static_cast<uint16_t>(v)) {}
  constexpr bfloat(double v) noexcept : bits(static_cast<uint16_t>(v)) {}
  constexpr bfloat(int v) noexcept : bits(static_cast<uint16_t>(v)) {}
  constexpr operator float() const noexcept { return static_cast<float>(bits); }
  constexpr bfloat operator+(bfloat rhs) const noexcept { return bfloat(float(*this) + float(rhs)); }
  constexpr bfloat operator-(bfloat rhs) const noexcept { return bfloat(float(*this) - float(rhs)); }
  constexpr bfloat operator*(bfloat rhs) const noexcept { return bfloat(float(*this) * float(rhs)); }
  constexpr bfloat operator/(bfloat rhs) const noexcept { return bfloat(float(*this) / float(rhs)); }
  constexpr bfloat operator-() const noexcept { return bfloat(-float(*this)); }
  constexpr bfloat& operator+=(bfloat rhs) noexcept { *this = *this + rhs; return *this; }
  constexpr bfloat& operator-=(bfloat rhs) noexcept { *this = *this - rhs; return *this; }
  constexpr bfloat& operator*=(bfloat rhs) noexcept { *this = *this * rhs; return *this; }
  constexpr bfloat& operator/=(bfloat rhs) noexcept { *this = *this / rhs; return *this; }
};

// Metal vector types (Clang ext_vector_type enables .x/.y/.z/.w/.xy/.xyz swizzles & ops)
typedef float float2 __attribute__((ext_vector_type(2)));
typedef float float3 __attribute__((ext_vector_type(3)));
typedef float float4 __attribute__((ext_vector_type(4)));
typedef half half2 __attribute__((ext_vector_type(2)));
typedef half half3 __attribute__((ext_vector_type(3)));
typedef half half4 __attribute__((ext_vector_type(4)));
typedef int int2 __attribute__((ext_vector_type(2)));
typedef int int3 __attribute__((ext_vector_type(3)));
typedef int int4 __attribute__((ext_vector_type(4)));
typedef uint uint2 __attribute__((ext_vector_type(2)));
typedef uint uint3 __attribute__((ext_vector_type(3)));
typedef uint uint4 __attribute__((ext_vector_type(4)));
typedef long long2 __attribute__((ext_vector_type(2)));
typedef long long3 __attribute__((ext_vector_type(3)));
typedef long long4 __attribute__((ext_vector_type(4)));
typedef ulong ulong2 __attribute__((ext_vector_type(2)));
typedef ulong ulong3 __attribute__((ext_vector_type(3)));
typedef ulong ulong4 __attribute__((ext_vector_type(4)));
typedef short short2 __attribute__((ext_vector_type(2)));
typedef short short3 __attribute__((ext_vector_type(3)));
typedef short short4 __attribute__((ext_vector_type(4)));
typedef ushort ushort2 __attribute__((ext_vector_type(2)));
typedef ushort ushort3 __attribute__((ext_vector_type(3)));
typedef ushort ushort4 __attribute__((ext_vector_type(4)));
typedef signed char char2 __attribute__((ext_vector_type(2)));
typedef signed char char3 __attribute__((ext_vector_type(3)));
typedef signed char char4 __attribute__((ext_vector_type(4)));
typedef uchar uchar2 __attribute__((ext_vector_type(2)));
typedef uchar uchar3 __attribute__((ext_vector_type(3)));
typedef uchar uchar4 __attribute__((ext_vector_type(4)));
typedef bool bool2 __attribute__((ext_vector_type(2)));
typedef bool bool3 __attribute__((ext_vector_type(3)));
typedef bool bool4 __attribute__((ext_vector_type(4)));

struct bfloat2 { bfloat x, y; bfloat& operator[](uint i); };
struct bfloat3 { bfloat x, y, z; bfloat& operator[](uint i); };
struct bfloat4 { bfloat x, y, z, w; bfloat& operator[](uint i); };

using packed_float2 = float2;
using packed_float3 = float3;
using packed_float4 = float4;
using packed_half2 = half2;
using packed_half3 = half3;
using packed_half4 = half4;
using packed_int2 = int2;
using packed_int3 = int3;
using packed_int4 = int4;
using packed_uint2 = uint2;
using packed_uint3 = uint3;
using packed_uint4 = uint4;

namespace metal {

using ::uchar;
using ::ushort;
using ::uint;
using ::ulong;
using ::half;
using ::bfloat;
using ::float2; using ::float3; using ::float4;
using ::half2;  using ::half3;  using ::half4;
using ::bfloat2; using ::bfloat3; using ::bfloat4;
using ::int2;   using ::int3;   using ::int4;
using ::uint2;  using ::uint3;  using ::uint4;
using ::short2; using ::short3; using ::short4;
using ::ushort2; using ::ushort3; using ::ushort4;
using ::char2;  using ::char3;  using ::char4;
using ::uchar2; using ::uchar3; using ::uchar4;
using ::bool2;  using ::bool3;  using ::bool4;
using ::packed_float2; using ::packed_float3; using ::packed_float4;
using ::packed_half2;  using ::packed_half3;  using ::packed_half4;
using ::packed_int2;   using ::packed_int3;   using ::packed_int4;
using ::packed_uint2;  using ::packed_uint3;  using ::packed_uint4;

using std::enable_if_t;
using std::is_floating_point_v;
using std::is_integral_v;
using std::is_same_v;
using std::numeric_limits;

// Synchronization barriers
enum class mem_flags : uint {
  mem_none = 0,
  mem_device = 1,
  mem_threadgroup = 2,
  mem_texture = 4,
  mem_device_and_threadgroup = 3,
};

inline void threadgroup_barrier(mem_flags flags) noexcept;
inline void simdgroup_barrier(mem_flags flags) noexcept;

// Atomics
enum memory_order {
  memory_order_relaxed = 0,
};

template <typename T>
struct atomic {
  T value;
};
using atomic_int = atomic<int>;
using atomic_uint = atomic<uint>;
using atomic_float = atomic<float>;

template <typename T>
inline T atomic_load_explicit(const atomic<T>* object, memory_order order) noexcept;
template <typename T>
inline void atomic_store_explicit(atomic<T>* object, T desired, memory_order order) noexcept;
template <typename T>
inline T atomic_exchange_explicit(atomic<T>* object, T desired, memory_order order) noexcept;
template <typename T>
inline bool atomic_compare_exchange_weak_explicit(atomic<T>* object, T* expected, T desired, memory_order success, memory_order failure) noexcept;
template <typename T>
inline T atomic_fetch_add_explicit(atomic<T>* object, T operand, memory_order order) noexcept;
template <typename T>
inline T atomic_fetch_sub_explicit(atomic<T>* object, T operand, memory_order order) noexcept;
template <typename T>
inline T atomic_fetch_min_explicit(atomic<T>* object, T operand, memory_order order) noexcept;
template <typename T>
inline T atomic_fetch_max_explicit(atomic<T>* object, T operand, memory_order order) noexcept;
template <typename T>
inline T atomic_fetch_and_explicit(atomic<T>* object, T operand, memory_order order) noexcept;
template <typename T>
inline T atomic_fetch_or_explicit(atomic<T>* object, T operand, memory_order order) noexcept;
template <typename T>
inline T atomic_fetch_xor_explicit(atomic<T>* object, T operand, memory_order order) noexcept;

// SIMD-group (32-wide on Apple Silicon GPUs) warp-level primitives
template <typename T> inline T simd_sum(T data) noexcept;
template <typename T> inline T simd_product(T data) noexcept;
template <typename T> inline T simd_min(T data) noexcept;
template <typename T> inline T simd_max(T data) noexcept;
template <typename T> inline T simd_and(T data) noexcept;
template <typename T> inline T simd_or(T data) noexcept;
template <typename T> inline T simd_xor(T data) noexcept;
template <typename T> inline T simd_prefix_inclusive_sum(T data) noexcept;
template <typename T> inline T simd_prefix_exclusive_sum(T data) noexcept;
template <typename T> inline T simd_prefix_inclusive_product(T data) noexcept;
template <typename T> inline T simd_prefix_exclusive_product(T data) noexcept;
template <typename T> inline T simd_broadcast(T data, ushort broadcast_lane_id) noexcept;
template <typename T> inline T simd_broadcast_first(T data) noexcept;
template <typename T> inline T simd_shuffle(T data, ushort simd_lane_id) noexcept;
template <typename T> inline T simd_shuffle_down(T data, ushort delta) noexcept;
template <typename T> inline T simd_shuffle_up(T data, ushort delta) noexcept;
template <typename T> inline T simd_shuffle_xor(T data, ushort mask) noexcept;
template <typename T> inline T simd_shuffle_rotate_down(T data, ushort delta) noexcept;
template <typename T> inline T simd_shuffle_rotate_up(T data, ushort delta) noexcept;
inline bool simd_all(bool expr) noexcept;
inline bool simd_any(bool expr) noexcept;
inline bool simd_is_first() noexcept;
inline bool simd_is_helper_thread() noexcept;

template <typename T> inline T quad_sum(T data) noexcept;
template <typename T> inline T quad_broadcast(T data, ushort quad_lane_id) noexcept;
template <typename T> inline T quad_shuffle(T data, ushort quad_lane_id) noexcept;
template <typename T> inline T quad_shuffle_xor(T data, ushort mask) noexcept;

// Apple Silicon SIMD-group Matrix (8x8 hardware MMA units)
template <typename T, size_t C, size_t R>
struct simdgroup_matrix {
  T elements[C * R];
  constexpr simdgroup_matrix() noexcept = default;
  constexpr simdgroup_matrix(T diag) noexcept : elements{diag} {}
};
using simdgroup_float8x8 = simdgroup_matrix<float, 8, 8>;
using simdgroup_half8x8 = simdgroup_matrix<half, 8, 8>;
using simdgroup_bfloat8x8 = simdgroup_matrix<bfloat, 8, 8>;

template <typename T, size_t C, size_t R>
inline void simdgroup_load(simdgroup_matrix<T, C, R>& d, const T* src, ulong elements_per_row = C, ulong2 matrix_origin = {0, 0}, bool transpose_matrix = false) noexcept;
template <typename T, size_t C, size_t R>
inline void simdgroup_store(const simdgroup_matrix<T, C, R>& d, T* dst, ulong elements_per_row = C, ulong2 matrix_origin = {0, 0}, bool transpose_matrix = false) noexcept;
template <typename Td, typename Ta, typename Tb, size_t C, size_t R, size_t K>
inline void simdgroup_multiply(simdgroup_matrix<Td, C, R>& d, simdgroup_matrix<Ta, K, R> a, simdgroup_matrix<Tb, C, K> b) noexcept;
template <typename Td, typename Ta, typename Tb, typename Tc, size_t C, size_t R, size_t K>
inline void simdgroup_multiply_accumulate(simdgroup_matrix<Td, C, R>& d, simdgroup_matrix<Ta, K, R> a, simdgroup_matrix<Tb, C, K> b, simdgroup_matrix<Tc, C, R> c) noexcept;

// Math & common intrinsics
template <typename T> inline T abs(T x) noexcept;
template <typename T> inline T fabs(T x) noexcept;
template <typename T> inline T min(T x, T y) noexcept;
template <typename T> inline T max(T x, T y) noexcept;
template <typename T> inline T clamp(T x, T minval, T maxval) noexcept;
template <typename T> inline T mix(T x, T y, T a) noexcept;
template <typename T> inline T saturate(T x) noexcept;
template <typename T> inline T fma(T a, T b, T c) noexcept;
template <typename T> inline T sqrt(T x) noexcept;
template <typename T> inline T rsqrt(T x) noexcept;
template <typename T> inline T exp(T x) noexcept;
template <typename T> inline T exp2(T x) noexcept;
template <typename T> inline T exp10(T x) noexcept;
template <typename T> inline T log(T x) noexcept;
template <typename T> inline T log2(T x) noexcept;
template <typename T> inline T log10(T x) noexcept;
template <typename T> inline T pow(T x, T y) noexcept;
template <typename T> inline T powr(T x, T y) noexcept;
template <typename T> inline T sin(T x) noexcept;
template <typename T> inline T cos(T x) noexcept;
template <typename T> inline T tan(T x) noexcept;
template <typename T> inline T sinh(T x) noexcept;
template <typename T> inline T cosh(T x) noexcept;
template <typename T> inline T tanh(T x) noexcept;
template <typename T> inline T erf(T x) noexcept;
template <typename T> inline T erfc(T x) noexcept;
template <typename T> inline T floor(T x) noexcept;
template <typename T> inline T ceil(T x) noexcept;
template <typename T> inline T round(T x) noexcept;
template <typename T> inline T trunc(T x) noexcept;
template <typename T> inline T fract(T x) noexcept;
template <typename T> inline T fmod(T x, T y) noexcept;
template <typename T> inline T sign(T x) noexcept;
template <typename T> inline T step(T edge, T x) noexcept;
template <typename T> inline T smoothstep(T edge0, T edge1, T x) noexcept;
template <typename T> inline T dot(T x, T y) noexcept;
template <typename T> inline T length(T x) noexcept;
template <typename T> inline T normalize(T x) noexcept;
template <typename T> inline T select(T a, T b, bool c) noexcept;
template <typename T> inline bool isfinite(T x) noexcept;
template <typename T> inline bool isinf(T x) noexcept;
template <typename T> inline bool isnan(T x) noexcept;
template <typename T> inline T popcount(T x) noexcept;
template <typename T> inline T clz(T x) noexcept;
template <typename T> inline T ctz(T x) noexcept;
template <typename T, typename U> inline T as_type(U x) noexcept;

namespace fast {
template <typename T> inline T exp(T x) noexcept;
template <typename T> inline T exp2(T x) noexcept;
template <typename T> inline T log(T x) noexcept;
template <typename T> inline T log2(T x) noexcept;
template <typename T> inline T pow(T x, T y) noexcept;
template <typename T> inline T powr(T x, T y) noexcept;
template <typename T> inline T sqrt(T x) noexcept;
template <typename T> inline T rsqrt(T x) noexcept;
template <typename T> inline T sin(T x) noexcept;
template <typename T> inline T cos(T x) noexcept;
template <typename T> inline T tanh(T x) noexcept;
template <typename T> inline T divide(T x, T y) noexcept;
} // namespace fast

namespace precise {
template <typename T> inline T exp(T x) noexcept;
template <typename T> inline T log(T x) noexcept;
template <typename T> inline T sqrt(T x) noexcept;
template <typename T> inline T rsqrt(T x) noexcept;
} // namespace precise

} // namespace metal

#ifndef INFINITY
#define INFINITY (__builtin_inff())
#endif
#ifndef NAN
#define NAN (__builtin_nanf(""))
#endif
#ifndef M_PI_F
#define M_PI_F 3.14159265358979323846f
#endif
#ifndef M_SQRT2_F
#define M_SQRT2_F 1.41421356237309504880f
#endif
