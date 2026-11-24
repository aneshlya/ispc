// With 32-bit addressing, the address of the element of a lane in a member
// of a varying struct, foo[i].g, is one 32-bit index: i times the size of
// the struct, plus the offset of the member, plus the offsets of the lanes.
// The frontend emits it as one GEP of dwords, so the gather takes the 32-bit
// index with scale 4, like the gather of a member at offset 0.

// RUN: %{ispc} %s --target=avx2-i32x8 --arch=x86-64 --nostdlib -O2 --emit-llvm-text -o - | FileCheck %s
// RUN: %{ispc} %s --target=avx2-i32x8 --arch=x86-64 --nostdlib -O0 --emit-llvm-text -o - | FileCheck %s --check-prefix=O0

// REQUIRES: X86_ENABLED

struct Foo {
    float f;
    float g;
};

// CHECK-LABEL: @member___
// CHECK: [[I:%[^ ]+]] = shl <8 x i32> %i, splat (i32 4)
// CHECK-NEXT: [[J:%[^ ]+]] = or disjoint <8 x i32> [[I]], <i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15>
// CHECK: @llvm.x86.avx2.gather.d.ps.256({{.*}}, <8 x i32> [[J]], {{.*}}, i8 4)
// O0-LABEL: @member___
// O0: [[A:%[^ ]+]] = add nsw <8 x i32> %{{[^ ]+}}, <i32 8, i32 9, i32 10, i32 11, i32 12, i32 13, i32 14, i32 15>
// O0-NEXT: [[E:%[^ ]+]] = sext <8 x i32> [[A]] to <8 x i64>
// O0-NEXT: getelementptr [4 x i8], ptr %{{[^ ]+}}, <8 x i64> [[E]]
// O0-NOT: getelementptr i8, ptr %{{[^ ]+}}, i64 32
float member(uniform float a[], int i) {
    varying Foo foo[4];
    foo[programIndex & 3].f = a[programIndex];
    foo[programIndex & 3].g = a[programIndex] * 2;
    return foo[i].g;
}
