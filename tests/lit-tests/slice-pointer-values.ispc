// Slice pointers as values: a pointer and an offset. A gather of a struct
// whose uniform member is a slice pointer takes both parts of the first lane
// that is on, and a comparison of slice pointers compares both parts.

// RUN: %{ispc} %s --target=sse4-i32x4 --nowrap -O2 --woff -o %t.o
// RUN: %{ispc} %s --target=sse4-i32x4 --nowrap -O0 --woff --emit-llvm-text -o - | FileCheck %s

// REQUIRES: X86_ENABLED

struct S {
    int x;
};
struct B {
    soa<8> S *uniform p;
};

// CHECK-LABEL: @load_bound___
// CHECK: ret
uniform int load_bound(uniform B *varying q) {
    varying B b = *q;
    return b.p->x;
}

soa<8> S *uniform t[8];
// CHECK-LABEL: @null_cmp___
// CHECK: %slice_ptr_cmp = icmp eq <4 x {{ptr|i64}}>
// CHECK: %slice_offset_cmp = icmp eq <4 x i32>
// CHECK: and <4 x i1> %slice_ptr_cmp, %slice_offset_cmp
bool null_cmp() { return t[programIndex] == NULL; }

// A gather of two entries of a table indexed by lane & 1 isn't a broadcast:
// the lanes differ although a bitcast makes it look so.
// CHECK-LABEL: @two_entries___
// CHECK: ret <4 x i32>
unmasked int two_entries(uniform int p[], uniform uintptr_t a) { return p[((uniform int *uniform)a)[programIndex & 1]]; }
