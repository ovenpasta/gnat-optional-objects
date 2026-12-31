# Plan: optional objects (`null or T`) in GNAT

Status: plan only. Nothing in the GCC sources has been changed.

Revision 4. Implementation design replaced after the design spike
(`docs/DESIGN_phase2_3.md`). Proposal texts: see the links in `README.md` (References).
Revision 2 used the suffix `or null` from the February and May 2026
minutes; the current text has switched to the prefix `null or`.

## 1. What we are implementing

Tucker Taft's "object ownership" proposals to the Ada Rapporteur Group.
All are work items for a future Ada revision; none is in a standard.

| Proposal | Version read | Subject | Text |
|---|---|---|---|
| AI22-0152-1 | /11, 2026-10-14 | Optional objects (`null or T`) | http://www.ada-auth.org/cgi-bin/cvsweb.cgi/ai22s/ai22-0152-1.html |
| AI22-0169-1 | /04 | More flexible recursive types | http://www.ada-auth.org/cgi-bin/cvsweb.cgi/ai22s/ai22-0169-1.html |
| AI22-0164-3 | /03 | Move operation and bounded storage pools | http://www.ada-auth.org/cgi-bin/cvsweb.cgi/ai22s/ai22-0164-3.html |
| AI22-0164-1 | /02 | Move and Swap (earlier variant) | http://www.ada-auth.org/cgi-bin/cvsweb.cgi/ai22s/ai22-0164-1.html |
| AI22-0148-2 | /03 | Bounded and unbounded indefinite objects | http://www.ada-auth.org/cgi-bin/cvsweb.cgi/ai22s/ai22-0148-2.html |
| AI22-0165-1 | /05 | Static rather than dynamic checks | http://www.ada-auth.org/cgi-bin/cvsweb.cgi/ai22s/ai22-0165-1.html |

I read AI22-0152-1 in full and the summaries and recommendations of
AI22-0164-3, AI22-0169-1 and AI22-0148-2. The rest are saved but unread.

```ada
type Tree is record
   Data        : Element;
   Left, Right : null or Tree;       --  recursion allowed; default null
end record;

X : null or Tree;                    --  default initialized to null
...
X := (Data => E, others => <>);
X.Left := (Data => F, Left => <>, Right => (Data => G, others => <>));
X.Left.Right := null;                --  shrink
Y.Left := X.Right'Move;              --  X.Right is null afterwards
X := null;                           --  whole tree released

Age : null or Patient_Age;           --  works for scalars too
```

No access types, no `new`, no `.all`, no `Unchecked_Deallocation`, no
library, no reference counts, no collector.

## 2. Language rules (AI22-0152-1/11 unless noted)

### 2.1 Syntax

```
subtype_indication ::= [null_control] subtype_mark [constraint]
null_control       ::= null_exclusion | null_inclusion
null_exclusion     ::= not null
null_inclusion     ::= null or
```

- `null_control` replaces `null_exclusion` in discriminant, parameter and
  result specifications, object renamings and formal objects.
- `null or` may follow `is` in type declarations (enumeration, integer,
  real, array, record, private, task, protected) and formal types.
- Only reserved words are used, so no existing program can break.

### 2.2 Static semantics

- Every type has a null value. A first subtype excludes it unless declared
  with `null or`; access types include it as today; a derived type follows
  its parent subtype.
- `not null` is legal only on a subtype that includes null; `null or` only
  on one that excludes null or is null indeterminate.
- Untagged private types, untagged formal private types and incomplete
  views are *null indeterminate* unless they carry a `null_control`. Such
  a type cannot be given `not null`. Tagged private types must state it.
- The literal `null` resolves to any single type (no longer
  `universal_access`). New name-resolution rule: `null` as an actual
  parameter requires the formal's subtype to be an access type or to
  include null.
- A type may have a subcomponent of its own type if that subcomponent's
  subtype includes null. An incomplete view may be used as a component
  subtype if it includes null and the type is completed before the
  enclosing type is frozen. AI22-0169-1 generalises both.
- Index subtypes must exclude null. A dispatching operation's controlling
  subtypes must exclude null.
- Static matching requires both or neither to include null; subtype
  conformance likewise; generic formal and actual must agree unless the
  formal is null indeterminate.
- `null` of a static numeric or string subtype that includes null is a
  static expression.
- Not yet in the wording (author's notes): subcomponents of optional
  objects with variable views cannot be renamed; null as a case choice;
  convention C.

### 2.3 Dynamic semantics

| Construct | Meaning |
|---|---|
| declaration without initial value | The object is null, even if `Default_Value` or `Default_Component_Value` is specified. `Initialize` is not called. |
| `=`, `/=`, membership | Null equals only null. `X in S` is true for null if S includes null. |
| any other predefined operator, selection, indexing, most attributes | `Null_Check`; `Constraint_Error` if null. |
| conversion to a subtype that excludes null | `Null_Check`. |
| assignment | By copy, never by reference. |
| `X'Move` (AI22-0164-3) | Attribute function: yields X's value and leaves X at its implicit initial value (null). Uses pointer manipulation when source and target share a storage area. |
| predicates, invariants, default initial conditions | Not evaluated for null. |
| `'Value ("null")`, `'Image` / `Put_Image` | Read and write `NULL`. |
| by-reference parameter | Erroneous if the actual is set to null while the formal exists, other than through the formal. |

`Null_Check` is a new check name, a superset of `Access_Check`. AI22-0165-1
adds a way to require such checks to be proven statically.

### 2.4 Representation (implementation notes in the AI)

- Scalars with a spare bit pattern: that pattern is null (`null or
  Natural` fits in `Integer'Size`). Floats: a chosen NaN.
- Scalars using every bit pattern, and composites: one extra bit (padded
  as alignment requires).
- Recursive, large or unbounded values: a level of indirection, like an
  indefinite holder; null is a null pointer. The pointer is owned by the
  enclosing object.
- `'Size` and `'Object_Size` include the null representation.

### 2.5 Storage (AI22-0164-3, AI22-0148-2)

- The `Storage_Pool` aspect becomes specifiable on stand-alone objects:
  `Y : T with Storage_Pool => X'Storage_Pool;` puts Y in X's storage area
  so a later move into X is pointer manipulation. Bounded pools are added.
- `Constrained => False`, `Storage_Bound` and `Preallocated_Storage`
  control growth and limits for objects of indefinite subtypes.

### 2.6 Cyclic structures

Ownership is containment, so only trees can be built. The AI's own answer
for graphs and cursors is "an indexed set of tree nodes, where the nodes
are optional elements of a vector" and links are indices; with slot reuse,
a cursor is "an index and a generation number".

## 3. Scope of the prototype

The full AI touches most of the language. The prototype targets the part
that delivers automatic storage management, then widens.

In scope first:
- `null or` on subtype indications in object, component, parameter and
  result declarations and in subtype declarations.
- Record and array types, including recursive and mutually recursive ones.
- Default null, `= null`, `Null_Check`, copy assignment, automatic
  release, `'Move`.

Deferred (later phases):
- Scalars and the inline representations.
- `null or` in type declarations, private and formal types, null
  indeterminacy, conformance and matching rules.
- Tagged, class-wide, limited, task and protected types.
- `'Value`/`'Image`, static `null`, case choices, streaming.
- `Storage_Pool` on objects, bounded pools, AI22-0148-2 aspects,
  AI22-0165-1 static checks.
- The terminology changes ("null string" to "empty string") are RM
  editorial and need no compiler work beyond messages.

## 4. Implementation strategy in GNAT

The authoritative design is `docs/DESIGN_phase2_3.md`. Summary:

### 4.1 Representation: a generated record wrapper

The first idea (an access type carrying a flag) was rejected by the design
spike: GNAT copies elementary values freely, which would create second
owners, and the finalization routines reject non-composite types.

Instead, for each composite type T that is used with `null or`, the
compiler generates:

- a hidden access type to T that never gets a finalization collection;
- a hidden record wrapper with that pointer as its only component, marked
  as a controlled type (strict finalization) with a new
  `Is_Optional_Wrapper` flag;
- three subprograms: Adjust (deep copy), Finalize (release), and deep `=`.

`null or T` denotes the wrapper. GNAT's existing finalization machinery
then handles enclosing records and arrays, scope exit, exceptions and
by-reference parameter passing without modification. This was validated
by hand-written lowerings (`tools/spike/`, rerun with
`sh tools/spike/run_all.sh`): recursive tree, mutual recursion, optional
unconstrained array, controlled payload, exceptions; all leak-free under
valgrind.

### 4.2 What has to be written

| Area | Unit | Change |
|---|---|---|
| Entities | `gen_il-*`, `einfo.ads`, `exp_tss.ads` | `Is_Optional_Wrapper`, `Optional_Wrapper`, links to the generated subprograms. |
| Generation | `sem_ch3.adb` | Create wrapper and specs; first pass for self-referencing components (modelled on the existing anonymous-access pass). |
| Bodies | `exp_ch3.adb` (`Freeze_Type`) | Emit the three bodies when T is frozen. |
| Lookup | `exp_util.adb` (`Find_Controlled_Prim_Op`) | Find the wrapper's Adjust/Finalize directly. |
| `null` | `sem_type.adb`, `sem_res.adb` (`Resolve_Null`) | Accept `null` for wrappers only; the general rule is untouched. |
| Prefixes | `sem_ch4.adb`, `sem_attr.adb`, `sem_util.adb` (`Is_Variable`) | `X.Data`, `X (I)` dereference implicitly, with the existing access check; constant views stay constant. |
| Whole values | `sem_res.adb`, `sem_type.adb` | T where wrapper expected (allocate) and the reverse (checked dereference), only in the fallback reached after normal resolution fails. |
| Assignment | `exp_ch5.adb` | Own protocol: build the new value first, then swap and release. |
| Owner types | `freeze.adb`, `exp_ch5.adb` | Capture the right-hand side when it may lie inside storage the target owns. |

Not needed: changes to `Needs_Finalization`, `Make_Adjust_Call`,
`Make_Final_Call`, `Build_Finalizer`, gigi or the back end.

### 4.3 Decisions on the design note's open questions

1. Wrapper ownership: one wrapper per T, created in the unit that declares
   T when that unit uses `null or T`. `null or` of a type from another
   unit (including `String`) is rejected as not yet supported until step
   3.4 settles cross-unit wrappers.
2. Known deviation from the proposal: `null or T` is a distinct internal
   type, not a subtype of T. Visible effects (overloading, conformance,
   generic matching, membership) are documented, not fixed, in the
   prototype.
3. An exception escaping the generated copy or release is handled as
   RM 7.6.1 prescribes for Adjust and Finalize (it may become
   `Program_Error`); a partial copy may leak. (Revised after the 2.1
   review: this follows from decision 5.)
4. Constrained forms (`null or Rec (5)`) are rejected until after phase 3.
5. The wrapper uses strict finalization. (Revised after the 2.1 review:
   relaxed finalization spread to enclosing records and silently dropped
   the finalization guarantees of strictly controlled payloads.)
6. Deep structures must fail cleanly (no crash); the exception may be
   `Program_Error`. Iterative release is optional step 3.5.
7. The stock-GNAT defect found by the spike (a `Finalizable` type declared
   in a subprogram never has its Adjust/Finalize called) is not fixed in
   this fork; the generated wrappers do not depend on that lookup.
8. Null checks use the existing access check and message for now.
9. Hidden storage always comes from the standard global pool, whatever
   `Default_Storage_Pool` is in effect; `null or` is rejected under
   `Default_Storage_Pool (null)`, `No_Allocators` and `No_Finalization`.
   User-chosen pools arrive with the `Storage_Pool` aspect in phase 6.
10. Rejected for now, each with a specific message: generic units and
    instances, private types, non-first subtypes, components of protected
    types, declare expressions.

### 4.4 Interference (decided by the project owner)

Ownership prevents dangling owners and cycles, but a block can still be
released while a reference into it is live, when code running during that
reference's lifetime releases or replaces the owning optional. Design:
`docs/DESIGN_interference.md`.

Decision: **pins as a suppressible check; `Program_Error` on violation.**

- A statement, call or loop that holds a reference into an optional's
  storage across code that may run user subprograms pins the blocks it
  uses. Releasing or replacing a pinned block raises `Program_Error`
  before any state changes. Statements without calls take no pins.
- The check is on by default and can be suppressed (`pragma Suppress`,
  `-gnatp`). With the check suppressed, interference is erroneous, which
  is what AI22-0152-1 says for by-reference parameters.
- Pins are kept in a per-task side table keyed by block address, not in a
  block header: no memory overhead, representation identical with and
  without the check, units compiled either way can be mixed.
- The existing evaluation reordering and compile-time rejections stay.
- One case needs a static rule instead of a pin: an optional component in
  a variant part passed by reference while the discriminant may change.
- Not covered: unchecked features, tasks sharing optionals without
  synchronisation, container cursors stored in objects.
- Fail closed (rule adopted after three review rounds found constructs
  with no pin): every use of an optional's value next to code that may
  run user subprograms must be either pinned, covered by a recorded
  elision, or rejected at compile time as not yet supported. A verifier
  pass after expansion enforces this; a construct the compiler does not
  know how to protect is an error, never silently unprotected.
- Type support (detach test in the generated release, pins in the
  generated copy and equality) is always generated; suppression only
  removes pins and explicit release checks from the code compiled with
  the check off. (Replaces the earlier per-type suppression rule, which
  could not be made consistent across units compiled with different
  switches.)
- Later optimisation: skip pins where the callee provably cannot release
  the structure (restores tail calls in self-contained recursive code).

## 5. Phases

### Phase 0: baseline

- [x] GCC 16.1.0 sources in `gcc/src`, pristine commit; branch
      `optional-objects` for all changes.
- [x] Built with the Alire GNAT 16.1.0; installed in `gcc/install`.
- [x] Design notes in `docs/`.
- [x] `tools/rebuild.sh`, `tools/run-tests.sh`, and comparison against an
      unpatched compiler (`gcc/pristine`) over `gnat.dg`, for diagnostics
      (`tools/compare-gnatdg.sh`) and object code
      (`tools/compare-gnatdg-codegen.sh`).

### Phase 1: syntax (done, reviewed; commits 8cbffb006, 715bbc401)

- Parse `null or` in object, component, subtype, parameter and result
  declarations under `-gnatX0`; carry it in the tree; print it.
- Analysis reports "null inclusion is not yet supported".

### Phase 2: representation and null semantics

- 2.0 Flags and fields. (done: 46d2516db)
- 2.1 Generate wrapper, access type, specs and bodies for self-recursive
  and mutually recursive records and stand-alone objects, in a library
  spec, a package body and a subprogram. **This step can falsify the
  design; it goes first.** (done: 9f7a104c3; the design survived; review
  fixes in progress)
- 2.2 `null` literal, `= null`, deep `=`.
- 2.3 Prefix dereference and constant views.
- 2.4 Whole-value conversions, parameters, results, aggregates.
- 2.5 Legality guards: unsupported type kinds, constraints, foreign types,
  `No_Finalization`, stream attributes and `Put_Image` on types holding
  optionals.
- Deliverable: the tree example of section 1 (without `'Move`) runs and is
  leak-free.

### Phase 3: assignment protocol and robustness

- 3.1 Wrapper assignment: null, fresh value, move from a function result,
  copy then swap. `X := X.Left` must be correct.
- 3.2 Owner-type aliasing (`N := N.Next`).
- 3.3 Robustness: controlled payloads finalized exactly once, arrays of
  optionals, library-level objects.
- 3.4 Cross-unit wrappers.
- 3.5 (optional) Iterative release and copy for long chains.

### Phase 3b: interference check (pins) — done at 0e59161f3

- Pins in a side table (`System.Optional_Pins`), suppressible
  `Interference_Check`, fail-closed verifier (`-gnatd_O` prints its
  counts), cross-task detection.
- Acceptance state at 0e59161f3: suite 1282/1282 (ASan, ASan+valgrind,
  `-gnatVa`); 0 differences against the unpatched compiler in diagnostics
  (1771 files) and object code (1418 objects); fuzz full profile 7000
  programs with 0 failures at 2df18d775, then short runs (2500 quick, 400
  full) with 0 failures at 0e59161f3.
- Verification policy from here: short runs only (minutes). Fuzz with
  `tools/fuzz/run.sh --quick 2500 SEED 10` and `tools/fuzz/run.sh 400
  SEED 10`; suite with `tools/run-tests-fast.sh`; comparisons with the two
  `tools/compare-gnatdg*.sh` scripts.
- Known cost: with the check on, recursive code runs about 5x the
  instruction count of suppressed code; the interprocedural pin elision
  is not done.
- Known limits: unchecked features; unsynchronised task sharing;
  container cursors stored in objects; shapes the verifier rejects with a
  message naming the remedy (for example parts of mutable-discriminant
  components used across a call).

### Phase 4: `'Move` — done at 02fdb01b4

- `X'Move` for variables of an optional subtype (AI22-0164-3): yields the
  value and leaves X null, transferring the block with no copy. Works in
  assignments, initialisations, aggregate components, actuals, returns
  and conditional expressions. Moving a value that is still referenced
  raises `Program_Error`.
- `Y : T := X'Move` into a non-optional target copies once and releases.
- Not done: `'Move` on non-optional prefixes (unconstrained arrays),
  `Swap`, `Storage_Pool` on objects.
- Examples: `examples/list_move.adb` (prepend and in-place reversal: 8
  allocations for 8 nodes).

### Phase 5: cyclic structures — done at 6bd58d731

- Indexed sets need no new language feature. Examples, all without access
  types and leak-free: `examples/graph.adb` (array of optional nodes,
  edges as ids, cycle detection, stale ids), `examples/slot_map.adb`
  (index plus generation handles, a doubly linked ring),
  `examples/dom_tree.adb` (parent ids and child-id arrays).
- Each example file starts with its friction list. What would help most,
  ranked: (1) `null or` on types from other units and in generics, so a
  reusable indexed-set package can be written; (2) scalar and
  small-record optionals without a heap block; (3) rough edges: mixed
  `=` and `&` between `T` and `null or T`, array conversion, a
  conditional-expression rejection without a suggested fix; (4) a
  reference type onto an optional payload; (5) a built-in growable store.
- Also fixed here: the leak when an allocator aggregate raises after an
  optional component was built.

### Step 3.4 and rough edges — done at 28f0e9f1d

- `null or T` for record and array types declared in other units
  (library packages, child units, instances, `Standard`: `null or
  String`), usable across unit interfaces. The wrapper of a foreign type
  is generated in every compilation that needs it, under a canonical name
  derived from T, with link-once (weak) support subprograms, so each
  object file that refers to it also defines it and the linker keeps one
  copy. Design comment: `Build_Foreign_Wrapper` in `optional_objects.adb`.
- Still rejected with specific messages: limited views, incomplete and
  Ghost types of other units, private types (including
  `Unbounded_String`), tagged, controlled and limited types.
- Mixed `=` and `/=` between `T` and `null or T`; optional arrays as
  operands of `&`, relational and logical operators and conversions; a
  false rejection of a conditional expression removed; every verifier
  rejection now prints a "possible fix" line.
- `X'Move` of a pinned block was briefly allowed, then reverted by the
  owner's decision (a8bf4c41b): it raises `Program_Error` before any
  change, like any release of a referenced value.
- Examples: `examples/words.adb` (`null or String` in a recursive list).

### Generics and private types — done at 7609cafed

- `null or Formal` inside generic units (formal private types, definite
  and indefinite; recursive record types declared in the generic). The
  wrapper is made per instance for the actual, reusing the actual's
  wrapper, so `null or E` in an instance and `null or Actual` outside are
  the same type. Errors that depend on the actual are reported at the
  instantiation.
- `null or T` for untagged private types (local or from other units,
  e.g. `Unbounded_String`, `Ada.Calendar.Time`), specific tagged types
  and controlled types. A private type whose full view is elementary but
  hidden is held in a heap block (correct, not optimal).
- Optional subtypes as container actuals (`Vectors`, lists, maps).
- Still rejected: class-wide, interface, abstract, limited, task and
  protected types; elementary types; `null or` in generic subprogram
  profiles and generic formal parts; selection through an overloaded
  container index (`V (I).C`; `V.Element (I).C` works).
- Deliverable: generic `examples/slot_maps.ads`/`.adb` with a demo and a
  generic list built on it (build with `-gnatX0`).
- Stock GNAT 16.1 defect seen, not fixed: an untagged derived type of a
  record with a controlled component finalizes that component twice.

### Fixes after the first release — done at 28af2619c

- Type invariants of `null or T` parameters and results are checked after
  calls; invariant functions may have `null or T` parameters.
- Null inclusions in private recursive types.
- Crashes: checks of predicates and invariants after calls on parts of
  optional objects, library-level generic units and instances, a component
  of type `T` before one of type `null or T`, and an unrelated crash of
  the GCC optimizer (`tree-ssa-sccvn.cc`).
- Undefined symbols at link time for some private types.
- Known defect: the invariants of `null or T` components are not checked.

### Scalar optionals and constrained optional subtypes — done at 938b5a4fc4

Design in `docs/DESIGN_scalars.md`; supported forms, limits and known
defects in `README.md`.

### Phase 6: storage pools on objects

- `Storage_Pool` aspect on objects, per-scope bulk release, bounded pools,
  then the AI22-0148-2 aspects.

### Phase 7: scalars and inline representation

### Phase 8: rest of the proposal

- True subtype semantics, `null or` in type declarations, private, formal,
  tagged, limited, task and protected types, null indeterminacy,
  conformance, `'Value`/`'Image`, static `null`, streaming, convention C.

## 6. Risks

1. **Step 2.1 freeze ordering.** The wrapper's bodies need T frozen while
   T needs the wrapper's specs. Hand-written code works; generated code
   has to reproduce that order in every declarative context.
2. **Standard controlled assignment is unsound here.** It finalizes the
   target before copying, so `X := X.Left` and `N := N.Next` read freed
   memory (reproduced under valgrind). Phase 3 replaces it; until then
   such assignments must be rejected or routed through a temporary.
3. **Distinct type instead of subtype** (decision 2 above) limits how
   closely the prototype matches the proposal.
4. **Streams and images** would expose the hidden pointer unless rejected.
5. **Recursion depth**: about 100,000 list nodes on an 8 MB stack.
6. **The proposals are still moving** (the syntax flipped between May and
   October 2026). Keep the syntax layer thin.
7. **Hidden deep copies**: `:=` on a large tree is O(size) by design.
8. **Maintenance**: this is a fork of the GNAT front end.

## 7. Decisions

Settled by following the proposals:

- Spelling: prefix `null or`.
- Assignment copies; `'Move` is an attribute function.
- Null test: `= null`, `/= null`, membership.
- Cycles: indices (plus generation) into a vector of optional nodes.

Decided by the project owner:

- The earlier `arc` library is deleted. No library work; language feature
  only.
- Composite types first; scalars in phase 7.

## 8. References

- AI22-0152-1 (version 11):
  http://www.ada-auth.org/cgi-bin/cvsweb.cgi/ai22s/ai22-0152-1.html?rev=Top1.13
- Other AIs: same address pattern, `ai22-0169-1`, `ai22-0164-3`,
  `ai22-0164-1`, `ai22-0148-2`, `ai22-0165-1`.
- ARG issue #149:
  https://github.com/Ada-Rapporteur-Group/User-Community-Input/issues/149
- ARG minutes, February 2026:
  http://www.ada-auth.org/ai-files/minutes/min-2602.txt
- ARG minutes, May 2026:
  http://www.ada-auth.org/ai-files/minutes/min-2605.txt
- Taft, "A Pointer-Free Path to Object-Oriented Parallel Programming"
  (ParaSail, 2012):
  http://parasail-programming-language.blogspot.com/2012/08/a-pointer-free-path-to-object-oriented.html
