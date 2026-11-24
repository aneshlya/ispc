// The optimizer sees the loads, stores, selects and comparisons of varying
// pointers as integer operations, so it folds them as it folds integers.

// RUN: %{ispc} %s --target=avx2-i32x8 --nowrap -O2 --emit-llvm-text -o - | FileCheck %s
// RUN: %{ispc} %s --target=sse4-i32x4 --arch=x86 --nowrap -O2 --emit-llvm-text -o - | FileCheck %s --check-prefix=CHECK32

// REQUIRES: X86_ENABLED

// The pointers stored to p are forwarded to *p, a vector load from a.
// CHECK-LABEL: @forward___
// CHECK: store <8 x i64> %{{.*}}, ptr @p
// CHECK-NEXT: load <8 x i32>, ptr %a
uniform int *varying p;
unmasked int forward(uniform int a[]) {
    p = &a[programIndex];
    return *p;
}

// Both arms of the select are based on a, so the gather keeps a as its base
// with 32-bit offsets.
// CHECK-LABEL: @choose___
// CHECK: @llvm.x86.avx2.gather.d.d.256(<8 x i32> poison, ptr {{.*}}%a, <8 x i32>
unmasked int choose(uniform int a[], uniform int i, int x) {
    return (i ? a + (varying int)i : a + x)[programIndex];
}

// &a[i] == a is i == 0.
// CHECK-LABEL: @same___
// CHECK: icmp eq <8 x i32> %i, zeroinitializer
unmasked bool same(uniform int a[], int i) {
    return &a[i] == a;
}

// Through a 32-bit pointer, a 64-bit integer keeps only its low 32 bits.
// CHECK32-LABEL: @through_pointer___
// CHECK32: and <4 x i64> %x, splat (i64 4294967295)
unmasked uint64 through_pointer(uint64 x) { return (uint64)((uniform int *varying)x); }
