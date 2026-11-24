// The 32-bit offsets of a gather with constant lane offsets are exact when the
// range of the index proves that every lane's sum fits in 32 bits: 32 * i +
// 4 * lane for an 8-bit i is a dword gather with scale 4.

// RUN: %{ispc} %s --target=avx2-i32x8 --nowrap -O2 --emit-asm -o - | FileCheck %s

// REQUIRES: X86_ENABLED

// CHECK-LABEL: f___
// CHECK: vpgatherdd {{.*}},4)
// CHECK-NOT: vpgatherqd
// CHECK: ret
export void f(varying int a[], uniform int8 i[], uniform int o[]) {
    varying int *varying p = a + i[programIndex];
    o[programIndex] = *p;
}
