# Optional objects for GNAT (`null or T`)

An experimental implementation, in the GNAT Ada compiler (GCC 16.1.0), of
the Ada proposal **AI22-0152-1 "Optional objects"** by Tucker Taft, with
the companion `'Move` attribute of **AI22-0164-3**: pointer-free recursive
data structures with automatic, deterministic storage management.

```ada
pragma Extensions_Allowed (All_Extensions);   --  or compile with -gnatX0

type Tree is record
   Data        : Integer;
   Left, Right : null or Tree;     --  optional component: recursion allowed
end record;

procedure Insert (T : in out null or Tree; V : Integer) is
begin
   if T = null then
      T := (Data => V, Left => null, Right => null);
   elsif V < T.Data then
      Insert (T.Left, V);
   else
      Insert (T.Right, V);
   end if;
end Insert;

Root, Copy : null or Tree;
...
Copy := Root;                 --  deep copy: no aliasing
Root.Left := null;            --  the subtree is released here
Root := Root.Right;           --  replace a tree by its own subtree
L := (Val => V, Next => L'Move);   --  move: no copy
```

No access types, no `new`, no `Unchecked_Deallocation`, no reference
counting, no garbage collector. Storage is owned by the enclosing object
and released when it is overwritten, set to `null` or goes out of scope.
Cyclic structures are written as indexed sets (nodes in an array or
container, links as ids), as the proposal describes; see
`examples/graph.adb` and the generic `examples/slot_maps.ads`.

**Status: experimental research prototype.** It follows the proposal as
of October 2026 (the ARG has approved the intent, not the wording), it is
a fork of the GNAT front end, and it is not endorsed by AdaCore, the ARG
or the GCC project. Do not use it for anything that matters.

## What works

- `null or T` on objects, components, array components, subtypes,
  parameters of all modes and function results, for record and array
  types (local, from other units, `String`), untagged private types
  (`Unbounded_String`), specific tagged and controlled types.
- Recursive and mutually recursive record types through optional
  components.
- Scalar optionals: `null or Natural` as a subtype, and types such as
  `type Score is null or range 0 .. 100`, held in line without heap use.
  Predefined operators (except `=` and `/=`), conditions and `case`
  selectors raise `Constraint_Error` for null; `'Image` of null is `NULL`;
  `X in S` is true for null only if `S` includes null. See
  `examples/optional_scalars.adb`.
- Constrained optional subtypes: `null or String (1 .. 3)`.
- Types derived from optional scalar types, and private types completed by
  an optional scalar type.
- `= null`, `/= null`, deep `=`, mixed `=` between `T` and `null or T`,
  implicit dereference (`X.Comp`, `X (I)`, slices, attributes), optional
  arrays as operands of `&` and relational operators, `for E of X`.
- `X'Move` (yields the value, leaves `X` null, no copy).
- `null or Element` inside generic units, with the instance and the
  client agreeing on the type; optional subtypes as container actuals.

## The interference check

Value semantics prevents dangling owners and cycles, but a block can
still be released while a reference into it is live (for example a
procedure that sets a global optional to `null` while its caller passed a
part of it by reference). The compiler protects against this with
**pins**: a construct that holds such a reference across code that may
run user subprograms pins the heap block, and releasing, replacing or
moving a pinned block raises `Program_Error` ("optional object is in
use") before anything changes. A fail-closed verifier rejects at compile
time any construct it cannot protect, with a suggested fix.

The check is on by default and can be suppressed like other checks:
`pragma Suppress (Interference_Check)` or `-gnatp`. Suppressed, it costs
nothing; with the check on, pointer-heavy recursive code currently costs
several times the instructions of suppressed code.

## Known limits

- Not supported yet: `type T is null or` with a record, array or access
  definition, or as a generic formal type; class-wide, interface, limited,
  task and protected types; types derived from optional records and arrays
  (rejected with an error); optional discriminants; `'Image` and some other
  attributes of optional records and arrays; storage pools on objects;
  `'Swap`.
- **Known wrong results**, being fixed:
  - `O'((if B then F else V))`, with an optional record or array subtype
    `O` and a function call `F`, can yield null instead of the value of `F`;
  - after `Z : O renames S'(Y.C)`, where `S` has a predicate or a
    constraint, `Z` can show an old value of `Y.C`;
  - in a generic, the range of a constrained actual subtype is not always
    checked for a formal derived type or an `in out` formal object;
  - some conditional expressions with optional records or arrays leak
    memory.
- **Changed since the first release:** null satisfies every predicate (it
  is not evaluated for null), as in the proposal. A predicate such as
  `S /= null` therefore no longer excludes null, and gets a warning; use
  `not null S` (scalar types only for now) or a subtype without null.
- With `-gnata`, the invariant of `T` is checked for parameters and
  results of type `null or T`, but not for components of that type.
- Some legal shapes are rejected by the verifier (it prints a possible
  fix, usually "store the value in a constant first").
- Not covered by the check: unchecked features, tasks sharing optionals
  without synchronisation, container cursors stored in objects.
- Linux x86-64 only has been tested. The run-time part assumes ELF and
  zero-cost exceptions.

The full plan, decisions and status are in `OPTIONAL_PLAN.md`; the
design is in `docs/DESIGN_phase2_3.md` and `docs/DESIGN_interference.md`.

## Getting the compiler

Three ways, all GNAT 16.1.0 plus patches. The Alire crate and the
prebuilt tarball (release `16.1.0-optional.1`) contain only the
first 58 patches, without scalar optionals; for the current version, build
from source.
Compile with `-gnatX0` (or
`pragma Extensions_Allowed (All_Extensions)`).

### With Alire (Linux x86-64)

```sh
alr index --add git+https://github.com/ovenpasta/alire-index-gnat-optional --name gnat_optional
alr toolchain --select gnat_optional gprbuild
alr init --bin try_optional && cd try_optional
# put "pragma Extensions_Allowed (All_Extensions);" at the top of your units
alr build
```

Switch back with `alr toolchain --select gnat_native`.

### Prebuilt tarball (Linux x86-64)

Download `gnat-optional-x86_64-linux-16.1.0-optional.1.tar.gz` from the
[releases](https://github.com/ovenpasta/gnat-optional-objects/releases),
then:

```sh
tar -xzf gnat-optional-x86_64-linux-16.1.0-optional.1.tar.gz
export PATH=$PWD/gnat-optional-x86_64-linux-16.1.0-optional.1/bin:$PATH
gnatmake -gnatX0 examples/tree_demo.adb && ./tree_demo
```

It was built on Debian 13 and needs glibc 2.41 or newer. It includes the
sanitizer run-times (`-fsanitize=address`).

### From source

The compiler changes are 102 commits on top of the GCC 16.1.0 release:

- browse them on the `optional-objects` branch of
  [ovenpasta/gcc](https://github.com/ovenpasta/gcc/tree/optional-objects),
- or apply `patches/` to the release tarball with `./build.sh`, which
  downloads GCC 16.1.0, applies the patches and builds C and Ada (needs a
  GNAT 16 on `PATH`, for example Alire's `gnat_native`; about 10 GB of
  disk).

The changes are in the front end (`gcc/ada`), one run-time unit
(`System.Optional_Pins`) and a small hook in `s-tasini`. Patches 68 and
75 fix a crash in the GCC optimizer that is not related to optional objects.

## Testing

- `tools/run-tests-fast.sh` runs `tests/optional` (about 1,900 cases) in
  parallel under AddressSanitizer; `--mem=both` adds valgrind.
- `tools/fuzz/run.sh --quick N` generates random programs using optional
  objects and checks that, with the check on, no sanitizer error ever
  occurs and that programs without interference behave identically with
  the check suppressed.
- `tools/compare-gnatdg.sh` and `tools/compare-gnatdg-codegen.sh` check
  that programs not using the feature are compiled exactly as by the
  unmodified compiler (same diagnostics, same object code).

## References

- AI22-0152-1 Optional objects:
  http://www.ada-auth.org/cgi-bin/cvsweb.cgi/ai22s/ai22-0152-1.html
- AI22-0164-3 Move operation:
  http://www.ada-auth.org/cgi-bin/cvsweb.cgi/ai22s/ai22-0164-3.html
- ARG issue #149, "Object ownership and optional objects and components":
  https://github.com/Ada-Rapporteur-Group/User-Community-Input/issues/149
- S. Tucker Taft, "A Pointer-Free Path to Object-Oriented Parallel
  Programming" (ParaSail, 2012).

## License

GPL-3.0-or-later (see `COPYING3`), like GCC. The run-time unit
`System.Optional_Pins` carries the GCC Runtime Library Exception, like the
rest of the GNAT run-time library.
