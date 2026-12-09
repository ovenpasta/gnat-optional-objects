# Design note: phases 2 and 3 of `null or T` (composite types)

Status: design spike. No file under `gcc/src` was changed. Line numbers refer
to the pristine GCC 16.1.0 tree (`gcc/src`, commit `6afcc4f6d`, upstream tag releases/gcc-16.1.0), path prefix
`gcc/ada/`. Experiments live in `tools/spike/` and are rerun by
`sh tools/spike/run_all.sh` (stock compiler in `gcc/install/bin`, valgrind).

Labels: **[V-code]** read in the source; **[V-run]** compiled and run here
(output quoted); **[I]** my inference, not checked.

## 0. Recommendation in one paragraph

Do not use an access type with a flag (plan §4.1). Represent `null or T` as an
**internally generated record wrapper** `W` with one component
`_p : T_Ptr` (`T_Ptr` an internal named access type with
`No_Heap_Finalization`). Mark `W` with the existing flags `Is_Controlled_Active`
and `Has_Relaxed_Finalization`, plus a new `Is_Optional_Wrapper`, and give it three
generated subprograms: Adjust (deep copy), Finalize (release) and the "EQ"
type-support subprogram (TSS) for deep `=`. GNAT's existing controlled-type
machinery then gives deep adjust and finalize of enclosing records and arrays,
finalization at scope exit and on exceptions, master nodes and Finalize_Address,
all **unchanged**. One lookup in `exp_util.adb` has to learn about `W`. The new
work is in analysis and resolution: a first pass for self-reference
(modelled on AI-382, `sem_ch3`), the null literal, implicit dereference of a
`W` prefix, and implicit allocation and dereference through the same "no
interpretation fits" fallback that `Allow_Integer_Address` uses. Expansion also needs its
own assignment rule for `W`, because the standard controlled protocol
(finalize the target, then copy) is **unsound** here (§5). It reads freed memory
for `X := X.Left`.

## 1. Evidence from hand-written lowerings [V-run]

`e1/` (library package `Trees`), `e2/` (types in a package nested in a
subprogram, mutual recursion, `null or` an unconstrained array, deep `=`) and
`e4/` (a list) write by hand what the compiler would generate:

```ada
type Tree;  type Tree_Ptr is access Tree;           -- hidden
type Opt_Tree is record P : Tree_Ptr; end record    -- W = "null or Tree"
  with Finalizable => (Adjust => Adjust, Finalize => Finalize,
                       Relaxed_Finalization => True);
procedure Adjust   (X : in out Opt_Tree);  -- if X.P /= null then X.P := new Tree'(X.P.all)
procedure Finalize (X : in out Opt_Tree);  -- Free (X.P)  (finalizes X.P.all, recursive)
type Tree is record Data : Integer; Pay : Counted; Left, Right : Opt_Tree; end record;
```

Results (`run_all.sh`):

| Check | Result |
|---|---|
| default null; build 3 nodes; `Y := X` deep (changing Y leaves X intact) | ok, both relaxed and strict |
| controlled payload `Counted` alive count: 6 after copy, 3 after Y's scope, 0 at end | ok: each payload finalized exactly once |
| `X.Left := null` releases the subtree; release on exception propagation | ok |
| record containing optionals, array of optionals: deep copy and release | ok |
| null check on `X.P.Data` raises Constraint_Error ("access check failed") | ok |
| mutual recursion A/B via incomplete types; `null or Vec` (unconstrained array) | ok (`e2/p_False`) |
| deep `=` composed into enclosing records (user `=` on wrapper) | ok |
| `pragma No_Heap_Finalization (Tree_Ptr)` with a strict payload: no collection, `-gnatG` has 0 collection calls | ok, valgrind clean |
| valgrind `--leak-check=full`, all passing variants | `in use at exit: 0 bytes`, `0 errors` |
| **`X := X.P.Left` through the standard controlled assignment** | **Invalid read / STORAGE_ERROR** (`e1/relaxed_unsafe`) |
| **record level `N := N.Next.P.all`** | **Invalid read / STORAGE_ERROR** (`e2/p_True`) |
| same via a temporary (`Tmp : constant Node := N.Next.P.all; N := Tmp;`) | ok, clean |
| Finalizable type declared directly in a subprogram declarative part (`e3/local_fin.adb`) | **Adjust/Finalize silently never called** (prints only `end`) |
| list of 100_000 nodes copied and released, 8 MB stack | ok; at 200_000: `PROGRAM_ERROR raise check failed`; at 1_000_000 the run **hung** (killed) |

Expansion of the failing case (`e1/relaxed_unsafe/expanded.txt`):

```
if not (x'address = x.p.all.left'address) then
   trees__finalize (x);          -- frees x.p.all, including .left
   x := x.p.all.left;            -- reads freed memory
   trees__adjust (x);
```

The address test (`exp_ch5.adb:3174-3236`, `Needs_Self_Protection`) only
catches exact self-assignment. It does not catch "the source is inside storage
that the target owns". With ordinary Ada types that situation is impossible:
no type can contain itself. With optional components it is the normal way to
shrink a tree.

The `e3` result is a stock-GNAT problem. `Find_Controlled_Prim_Op`
(`exp_util.adb:6259`) finds the procedures by name in `Primitive_Operations`
(`exp_util.adb:6922-6956`). A type declared in a subprogram declarative part has
no user primitives, so lookup returns Empty and the aspect is silently ignored.
Generated wrappers must therefore not depend on primitive-operation lookup.

Conclusion: the run-time model (owned pointer, deep Adjust, recursive Free) is
implementable with existing GNAT finalization. The protocols for assignment and
moves need their own expansion.

## 2. Q1: entity representation

### (a) Access type with a flag (plan §4.1)

Comes for free: the null value, `= null`, selection and indexing through an
implicit dereference with an access check, and incomplete designated types.

Breaks [V-code]:
- `Make_Adjust_Call` ends in `else raise Program_Error;` (`exp_ch7.adb:5568`)
  for anything that is not class-wide, an interface, a type with controlled
  components, `Is_Controlled` or tagged. `Make_Final_Call` (`exp_ch7.adb:7851`)
  and `Make_Init_Call` have the same shape. Each needs a new kind, and the
  "inline code" would be an if-statement plus a free statement.
- `Needs_Finalization` (`sem_util.adb:23417`) only looks into records and arrays.
  Freeze propagation sets `Has_Controlled_Component` only for components that
  have controlled components or are `Is_Controlled` (`freeze.adb:5936-5948`).
  `Build_Controlling_Procs` asserts the type is an array or a record
  (`exp_ch7.adb:1527-1533`). `Make_Finalize_Address_Body` is only built for
  `Is_Controlled` records and arrays (`exp_ch3.adb:6731`).
- **Ownership on a by-copy elementary type conflicts with the expander.**
  `Remove_Side_Effects` copies elementary values into a constant
  (`exp_util.adb:12761-12770`, "If this is an elementary ... just make a
  constant"). Under (a) each such copy becomes a second owner, giving a double
  free or a need to exempt it. Expander-made access-typed objects already have a
  special finalization meaning (`Is_Finalizable_Access`, `exp_util.adb:8991`,
  used by `Build_Finalizer` at `exp_ch7.adb:2567-2577`). An `in out` parameter of
  access type is passed by copy and not copied back when an exception
  propagates [I: RM 6.4.1(17)]. If the callee freed the tree, the caller then
  holds a dangling owner.
- Equality: access `=` compares pointers. It cannot be overridden, and record
  equality would not compose deep `=` for it.
- It cannot be written by hand in Ada (no Adjust/Finalize on access types), so it
  cannot be validated before compiler work starts.

Verdict: "inline code in Make_Adjust_Call/Make_Final_Call for a flagged
access type" works against the machinery. It needs new cases in at least the 6
places above, plus an audit of every place where the expander copies
elementary values. **Not recommended.**

### (b) Generated record wrapper (recommended)

Comes for free [V-run and V-code]:
- Deep adjust and finalize of enclosing records and arrays: freeze sets
  `Has_Controlled_Component` because the component `Is_Controlled`
  (`freeze.adb:5936-5948`). `Build_Record_Deep_Procs` (`exp_ch7.adb:3488`) and
  the array equivalent then call W's Adjust and Finalize.
- Stand-alone objects: master nodes, finalizers and exception paths (e1: released on
  exception). Finalize_Address is built because `Is_Controlled`
  (`exp_ch3.adb:6731`).
- By-reference parameter passing: `Is_By_Reference_Type` returns True for
  `Is_Controlled` records (`sem_aux.adb:873`). Nothing is copied silently.
- `Remove_Side_Effects` uses a reference, not a copy, for by-reference types
  (`exp_util.adb:12766`, `not Is_By_Reference_Type`).
- Deep `=`: the "EQ" TSS (`exp_tss.ads:84`) is used both for `W = W`
  (`exp_ch4.adb:8760`) and for composition inside records and arrays
  (`exp_ch4.adb:2458`).
- No finalization collection: set `No_Heap_Finalization` on the hidden access
  type (`exp_ch7.adb:1099`). Collections are then never created, whatever is
  inside T. That removes per-object headers and any cross-unit collection
  lifetime problem (e1 `strict_nhf`).
- Relaxed finalization propagates to enclosing types made only of wrappers
  (`freeze.adb:5951-5954`, `5990-5996`). None of the 23 occurrences of
  `Has_Relaxed_Finalization` (about 20 code references, not ~30) needs a new
  case.
- Null checks come from `X._p.all` (§7).
- Back end: plain record plus access type, as compiled in e1, e2 and e4.

Costs: every use of a `W` value as a `T` needs an explicit `._p.all` (prefixes
and whole values), `null` must be made acceptable for `W`, and implicit
allocation must be added. Plan (a) needs the same: its "free" implicit
dereference only covers prefixes, not whole values such as `Y : Tree := X` or
actuals.

### (c) Other precedents found

- **Mutably tagged types** (`mutably_tagged.ads`, `sem_ch3.adb:6852`,
  `18370-18375`): the object or component type is replaced by a generated
  equivalent record, and references are wrapped in conversions back
  (`sem_ch2.adb:88`, `sem_ch4.adb:2934`). This is the precedent for "semantic
  type differs from representation type". It is in place rather than a pointer.
  It needed about 170 references across 24 files: a warning about what a
  rewrite-every-reference design costs. (b) avoids most of that because W
  is a real type that keeps its identity.
- **Generalized references** (`Implicit_Dereference`):
  `Check_Implicit_Dereference` (`sem_util.adb:3471`) adds a second
  interpretation of the designated type to names, and `sem_res.adb:2871-2895`
  rewrites the chosen one with `Build_Explicit_Dereference`. It is close to what
  we need, but adding interpretations makes `X = Y` and `X := Y` ambiguous once
  T values are also accepted where W is expected (§6). Use it as a model, not
  as the mechanism.
- **Remote access-to-subprogram types**: `Resolve_Null` already rewrites `null`
  into a record aggregate for a record type (`sem_res.adb:10552-10558`,
  `Remote_AST_Null_Value`). This is the precedent for null of a record type.
- **Gigi heap objects**: top-level objects of variable or very large size become
  a hidden reference (`gcc-interface/decl.cc:1406-1454`), but "we will never free
  such memory". They are not owned, so they are not a precedent.
- **Source-level macro expansion** (generate literally the e1 text, including the
  `Finalizable` aspect): quickest to write, but it fails for types in
  subprograms (e3). It also depends on `Core_Extensions_Allowed` in every client
  that re-analyses the spec (`sem_ch13.adb:5015`, `exp_util.adb:11867`).
  Rejected.

## 3. Representation details (recommended option)

For a designated base type T (record or array, untagged, not limited) and a
"home" declarative region:

```
type T_OP is access T;                  -- E_Access_Type, internal,
                                        -- No_Heap_Finalization
type T_OW is record _p : T_OP; end record;
   -- Is_Optional_Wrapper, Is_Controlled_Active, Has_Relaxed_Finalization,
   -- Is_Internal; T.Optional_Wrapper := T_OW (cache)
procedure T_OW_Adj (X : in out T_OW);   -- Src := X._p; X._p := null;
                                        -- if Src /= null then X._p := new T'(Src.all)
procedure T_OW_Fin (X : in out T_OW);   -- if X._p /= null: Deep_Finalize (X._p.all);
                                        -- free X._p; X._p := null
function  T_OWEQ (L, R : T_OW) return Boolean;   -- TSS "EQ": null only = null,
                                                 -- else L._p.all = R._p.all
```

- `Adj` sets the pointer to null before copying, so a failed copy never leaves
  two owners (e4 `Adjust`) [I: partial copies leak but are never freed twice].
- `Fin` should build the same tree as `Expand_Unc_Deallocation`
  (`exp_intr.adb`): a finalize call on the designated object plus
  `N_Free_Statement`. No generic instance is needed.
- Do not set `No_Raise` on these procedures. `Validate_Finalizable_Aspect` does
  that for relaxed types (`sem_ch13.adb:19257-19266`), and e4 shows the effect: a
  `Storage_Error` from deep recursion becomes "raise check failed".
- Lookup, the only finalization change: in `Find_Controlled_Prim_Op`
  (`exp_util.adb:6259`), `if Is_Optional_Wrapper (T) then return <stored Adjust or
  Finalize, Empty for Initialize>`. Store them as two new TSS codes (needs the
  list in `exp_tss.ads` and `snames.adb-tmpl`) or as two entity fields.
  `sem_elab.adb:19338` calls `Name_Of_Controlled_Prim_Op` directly; it must
  tolerate W [I].
- The `null or T` subtype indication denotes `T_OW`. A constraint (`null or
  Rec (5)`) is out of scope for phase 2 (open question 4).

## 4. Q2: life cycle of the entities

**Self-recursive component** `Left : null or Tree` inside `Tree`.
`Record_Type_Declaration` already runs a first pass before analysing components:
`Check_Anonymous_Access_Components (N, T, Prev, Component_List (Def))`
(`sem_ch3.adb:23303`). For a self-referential anonymous access component
(AI-382) it creates an incomplete declaration of T
(`Build_Incomplete_Type_Declaration`, `sem_ch3.adb:12017-12145`, inserted
"before Typ_Decl"), declares an access type before the record, and rewrites the
component definition to name it (`sem_ch3.adb:12322-12345`). Extend this pass:
for a component with `Null_Inclusion_Present` whose subtype mark `Designates_T`,
call `Build_Incomplete_Type_Declaration`, insert and analyse `T_OP`, `T_OW` and the
three specs before `Typ_Decl`, and rewrite the component to `T_OW`.

This is exactly the e1 layout, so the current errors are never reached:
`reference to current instance of type does not denote a type (RM 8.6)`
(`sem_ch8.adb:8960-8966`) and `invalid use of type before its full
declaration` (`sem_ch3.adb:22907`); e3 `rec_err.ads` shows both [V-run].

The **bodies** need T frozen (allocator, `T'Deep_Adjust`). Generate them at T's
freeze: in `Freeze_Type` (`exp_ch3.adb:9806`), after
`Expand_Freeze_Record_Type` or `Expand_Freeze_Array_Type` has set T's own TSSs
(`exp_ch3.adb:6710-6732`), do `if Present (Optional_Wrapper (T)) then
Append_Freeze_Actions (T, <bodies>)`. T's own deep procedures only need W's specs.
That order is what e1 and e2 have by hand.

**Incomplete T** (`type A; type B is record X : null or A; end record;`): make W
when B's component is analysed (an access type to an incomplete type is legal).
Record W as pending on A's incomplete view, and emit the bodies at the freeze of
A's full view (look through `Full_View`). The AI rule "completed before the
enclosing type is frozen" is no longer needed for representation. Keep it as a
legality check in step 2.5 [I].

**Stand-alone object, formal or result** whose T is already declared: reuse the
cached W if `Scope (W)` is open or W is at library level. Otherwise create it:
- T in the current compilation and not yet frozen: insert W and the specs before
  the referencing declaration; bodies at T's freeze as above.
- T frozen (including T from another unit or `Standard`): insert W, the specs and
  the bodies immediately, with `Insert_Actions` before the declaration. For a
  foreign T, insert them at library level of the unit being analysed instead:
  `Insert_Library_Level_Actions` (`exp_util.ads:168-174`) for the main unit;
  open question 1 for withed specs.

Formals: `in` passes W by reference, so no copy. `in out` and `out` require a W
variable. Results: W is returned like any non-limited controlled record (e1
`Make`); the caller finalizes the result temporary.

## 5. Q4: assignment and initialisation (`Expand_N_Assignment_Statement`, `exp_ch5.adb:2390`)

Add a branch before the tagged/controlled case at `exp_ch5.adb:2974`:
`if Is_Optional_Wrapper (Typ) then Expand_Optional_Assignment (N); return;`.
Each case evaluates the new value before releasing the old one ("copy then
swap"), so self-assignment and `X := X.Left` are correct and a failed copy leaves
the target unchanged:

| Right-hand side | Generated code |
|---|---|
| `null` | `Fin (Lhs)` |
| implicit allocation of a T value V | `New : T_OP := new T'(V); Old : T_OP := Lhs._p; Lhs._p := New; Free (Old)` |
| function call returning W (result object R) | move: `Old := Lhs._p; Lhs._p := R._p; R._p := null; Free (Old)`; R's finalization becomes a no-op. Avoids the adjust plus finalize pair seen in e1 (`x.p.all.left := R175b.all; trees__adjust (...)`) |
| W aggregate (internal) | same as implicit allocation |
| any other W name | `New := (if Rhs._p = null then null else new T'(Rhs._p.all)); Old := Lhs._p; Lhs._p := New; Free (Old)` |

The generic path must not be used even for W aggregates. e2 shows
`x := (P => new A'(..))` expanded as temporary, `fin_a (x); x := A158b;
adj_a (x);` followed by finalizing the temporary: a full deep copy plus release
of a tree that was just built [V-run].

**Enclosing types** (records or arrays containing W, e.g. `N := N.Next`, where
the right-hand side is a dereference of `N.Next._p`). The generic controlled
path stays, but the right-hand side must be captured first whenever it is a name
that may lie in storage the target owns. Conservatively: any right-hand side name
containing an explicit dereference, or a by-reference formal. Generate
`Tmp : T := Rhs;` with `Is_Ignored_For_Finalization (Tmp)` (flag exists,
`einfo.ads:2823`, honoured at `exp_ch7.adb:2533`), then
`Final (Lhs); Lhs := Tmp` with `No_Ctrl_Actions`. This is one deep copy, as
today. The simple form `Tmp : constant T := Rhs; Lhs := Tmp;` is correct with two
copies (e2 "record-level via temp", valgrind clean) and is a fine first cut.

Driving this needs a type flag "has an owned subcomponent", propagated in
`freeze.adb` beside `Has_Controlled_Component`.

**Object initialisation**: `Y : W := X` uses the normal copy plus Adjust (a deep
copy, verified). `Y : W := <T value>` becomes default initialisation plus
`Y._p := new T'(V)`, with no Adjust.

**Arrays** of W: `Expand_Assign_Array` produces per-component assignments,
which then get the W branch [I]. e1 `B := A` was correct with the generic path.

## 6. Q5: resolution

The null literal today: `Analyze_Null` sets `Universal_Access`
(`sem_ch4.adb:3692-3694`). `Covers` accepts it for access types
(`sem_type.adb:916`); so does `Specific_Type` (`sem_type.adb:3399-3405`,
`3422-3426`). `Resolve_Null` (`sem_res.adb:10472`) gives it the context type.

Minimal changes, each guarded by `Is_Optional_Wrapper` on the expected or
actual type:

1. **null**: add `or else Is_Optional_Wrapper (T1)` beside `Is_Access_Type`
   at `sem_type.adb:916`, `3401` and `3424`. In `Resolve_Null`, for a W type,
   rewrite to an aggregate `(_p => null)` of type W (like
   `Remote_AST_Null_Value`). Leave it as is when the parent is `=`, `/=` or the
   right-hand side of an assignment; the W branches in `Expand_N_Op_Eq` and §5
   then produce `X._p = null` or `Fin (X)`. **The general rule
   (`universal_access`) is untouched.** The AI's parameter rule (null actual
   requires a formal that is access or includes null) then holds automatically.
2. **Prefix dereference** (`X.Data`, `X (I)`, slices, array attributes): in
   `Analyze_Selected_Component`, next to the access-prefix case
   (`sem_ch4.adb:5415-5438`), add `elsif Is_Optional_Wrapper (Prefix_Type)`.
   Rewrite the prefix as `Explicit_Dereference (Selected_Component (Pref, _p))`,
   analyse it and continue with T. Do the same in
   `Analyze_Indexed_Component_Form`, `Analyze_Slice` and `Analyze_Attribute` for
   array attributes.
3. **Constant views**: an implicit dereference of a constant or `in` W must
   not be a variable. Add one case to `Is_Variable` (`sem_util.adb:22097`;
   dereference cases at `22225-22250`): a dereference of `P._p` where `P` is a W
   is a variable iff `P` is. Without it, `procedure Q (X : null or Tree)` could do
   `X.Data := 0` [I: today an explicit dereference of an access-to-variable is a
   variable].
4. **Whole values, both directions** (`X := <T value>`, `Y : Tree := X`, actuals,
   return expressions): use the existing fallback in `Resolve` that is reached
   only after every interpretation has failed. It sits next to
   `Try_User_Defined_Literal`, `Address_Integer_Convert_OK` and
   `Null_To_Null_Address_Convert_OK` (`sem_res.adb:3141-3164`), which already
   rewrite and re-resolve:

   ```ada
   elsif Optional_Conversion_OK (Typ, Etype (N)) then   -- new
      Rewrite (N, Make_Optional_Conversion (Typ, Relocate_Node (N)));
      Analyze_And_Resolve (N, Typ); return;
   ```

   W to T becomes `N._p.all` (with the access check). T to W becomes an internal
   W aggregate `(_p => new T'(N))`, recognised by §5. For overloaded calls,
   `Analyze_One_Call` first filters with `Has_Compatible_Type`
   (`sem_ch4.adb:4108`). Add the same predicate there, beside the
   concurrent-type and user-literal disjuncts (`sem_type.adb:2477-2492`).
5. **Aggregates** expected as W: `Covers (W, Any_Composite)` is true, so an
   aggregate would be resolved as a W aggregate. At the start of `Resolve` (or of
   `Resolve_Aggregate`), if `Typ` is W and N is an aggregate (including
   extension and delta aggregates), resolve N with T and wrap it.

Why existing programs resolve exactly as before: every new disjunct requires a W
type, W exists only through `null or` syntax, and the fallback in (4) is reached
only when resolution would otherwise report a type error. Test: bootstrap plus
the `gnat.dg` and ACATS baseline before and after (plan Phase 0 item still open).

Ambiguities in new code: with `P (A : Tree)` and `P (A : null or Tree)` both
visible, `P (X)` is ambiguous. Under the AI those two declarations are
homographs, so it is an error either way.

## 7. Q6: null checks

Reuse as is. `Resolve_Explicit_Dereference` calls `Apply_Access_Check` when the
prefix may be null (`sem_res.adb:9347-9352`). That calls
`Install_Null_Excluding_Check` (`checks.adb:541-573`, `8449`), so every
`X._p.all` generated in §6 is checked. e1 `-gnatG` shows
`[constraint_error when x.p = null "access check failed"]` [V-run]. It can be
suppressed with `Access_Check`.

The `Null_Check` name of the AI can be an alias of `Access_Check` in
`snames`/`types.ads`. A distinct failure reason (`CE_Null_Check_Failed`) would
touch `types.ads`, gigi's `types.h` and `a-except` [I]. Defer it.
`Null_Exclusion_Static_Checks` (`checks.adb:4450`) concerns `not null` and is
not needed.

## 8. Q7: recursion and incomplete types

Today's rejections [V-run, V-code]:

- Self reference: `Find_Type` reports "reference to current instance of type
  does not denote a type (RM 8.6)" (`sem_ch8.adb:8960-8966`).
- Incomplete component type: `Process_Subtype.Check_Incomplete` reports "invalid
  use of type before its full declaration" (`sem_ch3.adb:22903-22908`).

Both are bypassed because the component definition is rewritten to W before
`Find_Type` or `Process_Subtype` see the mark (§4). Freezing then only needs W,
whose component is an access type. Freezing an access type does not freeze its
designated type, so e2's mutual recursion compiles.

Legality still to add (step 2.5):
- the type must be completed in the same region (already required for
  incomplete types);
- forbid a non-null default on a component that recurses, otherwise default
  initialisation recurses forever (AI22-0169-1 rule) [I].

## 9. Q8: back end (gigi)

No change needed [V-run]. W is an ordinary record, `T_OP` an ordinary access
type; e1, e2 and e4 compile at `-O0` and `-O2`.

Debug info: gdb shows `$1 = (p => 0x4672c0)` and `print x.p.all` works [V-run].
That is usable for a prototype. A nicer view (show `null` or the designated
value) would need a GNAT encoding in `exp_dbug` or gigi; optional.

## 10. Q3 summary: finalization sites under (b)

| Site | Change |
|---|---|
| `Needs_Finalization` (`sem_util.adb:23417`), `Is_Controlled` (`einfo-utils.adb:1536`), `Has_Controlled_Component` (`freeze.adb:5936-5948`) | none: W sets `Is_Controlled_Active` |
| `Build_Finalizer` and master nodes (`exp_ch7.adb:2556-2566`) | none |
| `Make_Adjust_Call` / `Make_Final_Call` / `Make_Init_Call` (`exp_ch7.adb:5484`, `7851`, `~8505`) | none: they reach `Find_Controlled_Prim_Op` |
| `Find_Controlled_Prim_Op` (`exp_util.adb:6259`) | **new 3-line case for W** |
| `Make_Finalize_Address_Body` (`exp_ch7.adb:8068`; built at `exp_ch3.adb:6731`) | none |
| collections (`Allows_Finalization_Collection`, `exp_ch7.adb:1009`) | none: `No_Heap_Finalization` on `T_OP` (`exp_ch7.adb:1099`) |
| `Has_Relaxed_Finalization` sites | none |
| `Expand_N_Assignment_Statement` (`exp_ch5.adb:2390`, `2974`) | **new W branch plus capture of the right-hand side for owner types (§5)** |
| `Freeze_Type` (`exp_ch3.adb:9806`) | **emit pending W bodies at T's freeze** |
| Restriction `No_Finalization` | **reject `null or`**: `Needs_Finalization` returns False under it (`sem_util.adb:23471`), which would leak silently |

## 11. Q9: steps for phases 2 and 3 (dependency order)

Phase 1 is assumed to provide the `Null_Inclusion_Present` syntax-tree field and
the parsing. Each step: files, a demonstrating test under `tests/optional/`,
size.

- **2.0 (S)** gen_il: `Is_Optional_Wrapper` flag and `Optional_Wrapper` field on
  types; two TSS codes or two fields.
  Files: `gen_il-fields.ads`, `gen_il-gen-gen_entities.adb`, `einfo.ads`,
  `exp_tss.ads`, `snames.adb-tmpl`.
  Test: the compiler builds; baseline unchanged.
- **2.1 (M), the FALSIFIER.** Generate `T_OP` and `T_OW`, the specs and the
  bodies:
  - self-recursive first pass in `sem_ch3`;
  - stand-alone objects and `subtype S is null or T`;
  - bodies at T's freeze (`exp_ch3` `Freeze_Type`);
  - the `Find_Controlled_Prim_Op` case.

  No resolution work yet. Test: e1's `Tree` written with `null or` in three
  places (library spec, package body, subprogram declarative part), plus e2's
  mutual recursion. Compile; `-gnatG` must show the W layout and T's Deep_Adjust
  calling W's Adjust, and gigi must accept it. Values are built with
  `Unchecked_Conversion` from a user record `(P : access Tree)` to
  `subtype O is null or Tree`. Run the e1 checks under valgrind.
  If freeze ordering (bodies needing T frozen, W frozen before T), gigi
  elaboration order, or the incomplete-view handling fails here, the design is
  wrong. **Try this first.**
- **2.2 (S)** The null literal: `Covers`/`Specific_Type`, `Resolve_Null`, the
  `= null` expansion, and the EQ TSS body.
  Test: `X = null`, `X /= null`, `X := null`, deep `=` of records containing
  optionals.
- **2.3 (M)** Prefix dereference: selected, indexed, slice, array attributes;
  `Is_Variable` for constant views.
  Files: `sem_ch4.adb`, `sem_attr.adb`, `sem_util.adb`.
  Test: `X.Left.Right.Data`, Constraint_Error on null, a B-test rejecting an
  update through an `in` formal.
- **2.4 (M)** Whole-value conversions: the `Resolve` fallback,
  `Has_Compatible_Type`, aggregates expected as W.
  Files: `sem_res.adb`, `sem_type.adb`.
  Test: plan §1 example minus `'Move`; parameters of each mode; returns; nested
  aggregates `(Data => F, Left => <>, Right => (Data => G, others => <>))`.
- **2.5 (S)** Legality guards: reject for elementary, access, tagged,
  class-wide, limited, task and protected types; constraints; recursive non-null
  defaults; `No_Finalization`; `No_Implicit_Heap_Allocations`; stream
  attributes and `Put_Image` on types containing W (until implemented, so the
  pointer is not silently streamed or printed).
  Test: B-tests.
- **3.1 (M)** The W assignment branch (§5): null, fresh value, move from a
  function result, copy then swap.
  Files: `exp_ch5.adb`, possibly `exp_ch6.adb` for result objects.
  Test: `X := X.Left`, self-assignment, `X.Left := F (..)` (with no extra
  allocation: count `malloc` calls with valgrind), exception during the copy
  leaving the target intact; valgrind clean.
- **3.2 (M)** Owner-type aliasing: the type flag in `freeze.adb`; right-hand
  side capture in `exp_ch5.adb`.
  Test: e2 `N := N.Next`, valgrind clean.
- **3.3 (S)** Robustness: Adjust nulls the pointer before copying; controlled
  payload finalized exactly once; arrays of optionals; library-level objects.
  Test: e1 checks ported to `null or` syntax.
- **3.4 (M)** Cross-unit: W for a foreign T; `Covers` between wrappers of the
  same T with an unchecked view conversion.
  Test: three units exchanging `null or P.Rec`.
- **3.5 (M, optional)** Deep structures: iterative release for linear chains, a
  copy loop for tail recursion.
  Test: e4 at 10^6 nodes (today about 10^5 is the limit on an 8 MB stack, and
  10^6 hung).

## 12. Q10: open questions

1. **One W per T, or per unit?** For a foreign T (another unit, `Standard`), W
   must be generated in each compilation. Wrappers are layout-identical, but are
   two wrappers of the same T one type for `Covers` (with a view conversion),
   or an error? Which unit owns W when a withed spec mentions `null or Q.T`?
2. **Accept the type-level divergence from the AI for now?** The AI makes `null
   or T` a *subtype* of T. Here it is a distinct type, which differs in
   homographs and overloading, conformance, generic matching and membership. Plan
   (a) diverged the same way.
3. **Failure of Adjust.** When a deep copy raises (`Storage_Error`), should it
   propagate as is (do not mark W relaxed's procedures No_Raise; accept leaks of
   the partial copy), or be converted to Program_Error per 7.6.1?
4. Constrained `null or Rec (5)` / `null or String (1 .. 10)`: phase 2 or later?
5. Should `null or T` keep `Has_Relaxed_Finalization` (cheaper, no 7.6.1(18)
   handlers in assignments, `exp_ch5.adb:3240-3254`), or use strict semantics
   when T has strict controlled parts?
6. Recursion depth: is iterative release needed before the phase 3 deliverable?
   The 10^6 hang must at least become a clean Storage_Error.
7. Should the stock-GNAT Finalizable bug in subprogram declarative parts (e3) be
   reported or fixed in this fork?
8. Message and check: keep "access check failed" and `Access_Check` until the
   scalar phase, or add `Null_Check` now?

## 13. Where this contradicts OPTIONAL_PLAN.md

- §4.1 hypothesis (an access type with a flag, and inline Adjust/Finalize in
  `Make_Adjust_Call`/`Make_Final_Call`): rejected. It conflicts with
  by-copy elementary handling (§2a). The plan's risk-1 fallback ("lower into an
  internal record") becomes the primary design.
- §4.2 table: `Needs_Finalization` needs no change. `Make_Adjust_Call`,
  `Make_Final_Call`, `Make_Finalize_Address_Body`, the deep bodies and
  `Build_Finalizer` need no change. The changes are instead in
  `Find_Controlled_Prim_Op`, `Freeze_Type` and `Expand_N_Assignment_Statement`.
  `Has_Relaxed_Finalization` has about 20 code references, and none needs a case.
- Resolution: "`null` for any single type" is **not** needed for the composite
  target. Only W is added beside `universal_access`.
- Phase split: under (b), automatic release and deep copy come with the
  representation (step 2.1), so phase 2 will not "still leak". Phase 3 is about
  the assignment protocol (the aliasing unsoundness), moves, robustness and
  cross-unit use.
- Phase 1 deliverable "`X = null`, `X := null`, `X.Data` work": not possible
  without the representation and the resolution steps 2.1-2.3.
- New risk not in the plan: the standard controlled assignment protocol frees
  the source in `X := X.Left` and `N := N.Next` (§1, §5).
- New risk not in the plan: stream attributes and `Put_Image` of types with
  optional components would silently handle the hidden pointer unless rejected.
