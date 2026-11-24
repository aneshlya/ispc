// Varying pointers of another address space keep it through comparisons with
// NULL, foreach_unique over them, slice casts and calls through them: the
// vectors of pointers are cast between address spaces with addrspacecast.

// RUN: %{ispc} %s --target=avx2-i32x8 --nostdlib -O0 --emit-llvm-text -o - | FileCheck %s

// REQUIRES: X86_ENABLED

#define AS1 __attribute__((address_space(1)))

// The global fp1 below, a constant varying function pointer of another space.
// CHECK: @fp1 = global <8 x i64> <i64 ptrtoint (ptr addrspace(1) addrspacecast (ptr @h___ to ptr addrspace(1)) to i64)

// CHECK-LABEL: @null_cmp___
// CHECK: addrspacecast ptr null to ptr addrspace(1)
// CHECK: icmp {{.*}}<8 x {{ptr addrspace\(1\)|i64}}>
bool null_cmp(AS1 uniform int *varying p) { return p == NULL; }

// CHECK-LABEL: @unique___
// CHECK: icmp eq <8 x {{ptr addrspace\(1\)|i64}}>
void unique(AS1 uniform int *uniform p) {
    foreach_unique (q in &p[programIndex]) {
    }
}

struct S {
    int x;
};
void g(soa<8> S *varying q);
// CHECK-LABEL: @"slice_cast___
// CHECK: addrspacecast <8 x ptr addrspace(1)> %{{[^ ]+}} to <8 x ptr>
void slice_cast(AS1 soa<8> S *varying p) { g((soa<8> S *varying)p); }

typedef void (*F)();
// CHECK-LABEL: @call___
// CHECK: addrspacecast ptr addrspace(1) %{{[^ ]+}} to ptr
void call(AS1 F p) { p(); }

// The address of a member or an element keeps the space of the pointer or
// reference it is taken through.
// CHECK-LABEL: @member_null___
// CHECK: icmp {{.*}}<8 x {{ptr addrspace\(1\)|i64}}>
bool member_null(AS1 uniform S *varying p) { return &p->x == NULL; }

// CHECK-LABEL: @vector_member_null___
// CHECK: icmp {{.*}}<8 x {{ptr addrspace\(1\)|i64}}>
bool vector_member_null(AS1 uniform int<4> *varying p) { return &p->x == NULL; }

// CHECK-LABEL: @reference_null___
// CHECK: icmp {{.*}}<8 x {{ptr addrspace\(1\)|i64}}>
bool reference_null(AS1 uniform int (&a)[8]) { return &a[programIndex] == NULL; }

// A uniform slice pointer smeared to a varying one of the default space.
// CHECK-LABEL: @"uniform_slice_cast___
// CHECK: addrspacecast ptr addrspace(1) %{{[^ ]+}} to ptr
void uniform_slice_cast(AS1 soa<8> S *uniform p) { g((soa<8> S *varying)p); }

// A constant varying function pointer of another space.
typedef AS1 F F1;
void h() {}
varying F1 fp1 = (varying F1)&h;

// The address of a reference is in the space of the reference.
// CHECK-LABEL: @reference_address___
// CHECK: icmp {{.*}}<8 x {{ptr addrspace\(1\)|i64}}>
bool reference_address(AS1 uniform int &a) { return &(&a)[(varying int)0] == NULL; }

// An array of another space decays to a pointer of its space; an explicit
// cast may change the space.
// CHECK-LABEL: @decay_cast___
// CHECK: addrspacecast ptr addrspace(1) %{{[^ ]+}} to ptr
bool decay_cast(AS1 uniform int (*uniform p)[8]) { return ((uniform int *varying)*p) == NULL; }

// The same with a uniform pointer as the destination of the cast.
// CHECK-LABEL: @decay_cast_uniform___
// CHECK: addrspacecast ptr addrspace(4) %{{[^ ]+}} to ptr
int decay_cast_uniform(__attribute__((address_space(4))) uniform int (*uniform p)[8]) {
    return ((uniform int *uniform)*p)[programIndex];
}
