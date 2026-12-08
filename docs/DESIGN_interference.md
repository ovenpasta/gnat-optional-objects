# Design note: interference, one invariant and one mechanism

Status: design spike; nothing under `gcc/src` was changed. Line numbers refer
to commit `14b7a7ea9`, prefix `gcc/ada/` (`oo` = `optional_objects.adb`).
Experiments: `tools/spike2/`. Labels: **[V-run]** compiled and run here;
**[V-code]** read in the source; **[I]** inference, not checked.

## 0. Recommendation

Adopt **pin counts with a release check (M1)**. The invariant is: *the heap
block of an optional object is never released while a reference into it is
live*. Each block gets an 8-byte header holding a pin count. A statement,
declaration or condition that both dereferences an optional and may run user
code pins every block it dereferences until it completes. So does a loop over
part of an optional value. An explicit release or replacement of a pinned
block raises `Program_Error` ("optional object is in use") before any state
changes. An implicit release (scope exit, an enclosing assignment, a
discriminant change) detaches the block and raises `Program_Error`. A detached
block is freed by its last unpin. Add one static rule (W5). Keep
`Capture_Assignment_Source`. Retire the other reordering code once pins pass
the suite.

In the hand-written prototype all nine interference cases (two of them new:
W7, W8) go from invalid accesses to `Program_Error`, 0 invalid accesses under
valgrind at -O0 and -O2 [V-run]. The cost is real: header +48% peak memory for
a 24-byte node (0% for 16 bytes); pins +80–110% on pure recursive-descent
micro-benchmarks, and lost tail calls (a 10^6-deep recursion that ran in
constant stack now overflows, §3.3). Static elision (§4.3 E4) is needed to
bring self-contained recursive code back to header-only cost.

## 1. The problem, restated

Ownership makes a second owner impossible, but not a **reference**: an address,
bounds, or a by-reference view into a block, held while code runs that
releases or replaces the owner. The release frees the block (wrapper Finalize,
`oo:2868-2922`, or the swap of `Expand_Optional_Assignment`, `oo:1458`).

Kinds of reference [V-code, V-run]:

| Kind | Lifetime | Examples (reproducer) |
|---|---|---|
| R1 expression temporaries made by the expander or the back end (pointer, bounds) | one statement or declaration | `I := Nuke + X.Left.Data`, `X.Left.Name & Repl`, branches of conditional and declare expressions (review4 s02, s05, s07–s09) |
| R2 by-reference actuals, including calls the expander makes: target-name procedures, Adjust/Finalize, `"="`, predicates | one call | H1; t01 (W2); imp (W6); **W7**, **W8** below |
| R3 in-place targets | one statement | `Y (F).O.V := (others => Repl)` (k01, W3) |
| R4 loops and iterators over part of the value | one loop | `for E of X.Left.V loop` (H1) |
| R5 the wrapper *slot* itself, passed by reference, inside a variant | one call | v01 (W5) |
| R6 renamings, `'Access`, generic `in out` formals, aliased parameters whose result is kept | a scope or unbounded | rejected today (`oo:1323`, `oo:1078`) except aliased parameters |

**New findings [V-run]** (`tools/spike2/repro/`, run with
`tools/spike2/rt.sh <file>`; invalid accesses with today's compiler):
**W7** `w7.adb`: in `Y := X`, a user `Adjust` of a payload component of the
copy does `X.Left := null`; the generated Adjust (`oo:2839-2866`) has already
bitwise-copied `X.all`, so the copy's `Left._p` is a snapshot of the freed
block, read next: 8 invalid reads. **W8** `w8.adb`: the generated wrapper
equality calls a user `"="` of the payload with both values by reference;
it does `O1 := null` and reads its operand: 64 errors. **`fin_body/`**: a
`Finalizable` type declared in a library *package body* never has its
`Finalize` called (relaxed or strict), the e3 defect again; generated guard
objects must not depend on finding primitives.

Today's compiler, rerun here: s05 has 8 errors, s02 4991, s09 3, t01 7,
k01 254 (heap overflow write), imp 8, and v01 writes `Victim = 42`.

## 2. Candidates

**M1, pin counts.** Covers R1–R4 and the implicit calls of R2 with one check
at the single point where blocks die. Does not cover R5: the slot is
overwritten in place and no block is involved (§4.7). Costs a header, plus
pin traffic in regions that contain calls.

**M2, global quarantine** (per-task depth counter; releases deferred while
any region is active). Three problems: (1) *unbounded growth*: any
by-reference call is a region, so a long call such as `Process (Root.Left)`
defers every release in the program until it returns (Insert recursion is
such a region); (2) *payload finalization*: if the payload's `Finalize` runs
at release time, a stale reference reads a finalized payload (an
`Unbounded_String` inside has freed its buffer, so the read is invalid
again); if it is deferred too, finalization moves away from the point RM
7.6.1 defines for legal programs; (3) writes through stale references are
silently lost. Not recommended. Its useful part, deferring only the
*pinned* block, is in M1 as the "detach" path.

**M3, generalised reordering.** Cannot be complete: in H1, R4 and W6 the
reference must live while the user code runs, so there is nothing to
reorder; the implicit calls (W6, W7, W8) are inside generated code; and in R1
the back end chooses when to load a pointer (s05 case 4: GCC loads `X._p`
before calling `Nuke`). Each review round found another construct. Hoisting
stays within Ada's freedom to order operands and actuals, but not across
short-circuit and conditional boundaries, which need per-branch action lists.

**M4, static rejection only.** Without verified `Global` contracts, which GNAT
does not check outside SPARK, a callee may reach any library-level or up-level
optional. The rule would therefore have to reject every call that receives a
part of an optional rooted at a formal or a global. That is the core
recursive pattern: `Insert (T.Left, V)`, `Count (T.Left)` and `Print (T.Left)`
in `examples/tree_demo.adb` lines 16, 23 and 29. About 60 call sites in
`tests/optional/opt_nat_*.adb` and `tree_demo` pass a part of an optional to
a call. Unusable alone; useful as an elision proof (§4.3). **M5** (M1 plus
static elision, with `Capture_Assignment_Source` kept to close a right-hand
side's region before the store) is the recommendation.

**M1 variants:** *detach everywhere* (no exception, lost writes, innermost
pin only); *innermost pins with exception* (ancestor release detected during
deep finalization, after the release); *count in the owner pointer's low bits*
(no header; mask per dereference, saturates at 15); *address-keyed side
table* (no header; a hash operation per pin; the falsification vehicle, §5).

## 3. Prototype (hand-written, ordinary Ada) [V-run]

`tools/spike2/proto/`: `src/*.gp` are gnatprep templates and `build.sh`
builds one variant; `run_interf.sh` runs the interference cases at -O0 and
-O2, with and without pins, under valgrind (`run_interf.log`); `run_bench.sh N
R` and `summarize.py` run the benchmark (`results_1e6.txt`,
`results_1e5_tree.txt`).

What is modelled, in e1 style:

- **Block:** `type Block (L) is record H : Pins.Header; V : Node (L); end
  record`, designated by the owned pointer. `Header` = 32-bit count, orphan
  flag, padding (8 bytes). **Runtime** `pins.ads`: `Pin`, `Unpin_Last`,
  `Check_Release`, `Raise_In_Use`, plain or atomic.
- **Release protocol** (`nodes.adb`): `Set_Null`, `Set_New`, `Assign` check
  the old block before changing anything; the wrapper `Finalize` (implicit
  path) detaches a pinned block and raises; `Unpin` frees an orphan when its
  count reaches 0; the wrapper `Adjust` pins the source and its directly
  owned children during the copy (W7).
- **Regions:** one slot variable per dereference site. Order: null check,
  pin, then store the slot, so an abort can leave the count too high but never
  too low. Unpin on normal exit and in an `exception when others` handler,
  which stands in for GNAT's `At_End`.

### 3.1 Interference cases (`src/interf.adb`)

| # | Source construct (lowered by hand) | No pins (today's shape) | With pins |
|---|---|---|---|
| 1 | `I := Nuke + X.Left.Data` | invalid reads | PE at `X := null` inside `Nuke` |
| 2 | `S := X.Left.Name & Repl` (bounds 4000 captured, `Repl` makes them 1) | over-read | PE in `Repl` |
| 3 | `Cnt ((if C then X.Left.Name else Y), Nuke)` | invalid read | PE; the slot is set only in the branch taken |
| 4 | H1: `Upd (X.Left.V)`, callee releases X, then writes its formal | invalid write | PE in callee, X unchanged; the write goes to the still-owned block |
| 5 | `for E of X.Left.V loop ... X := null ...` | invalid reads | PE at `X := null` |
| 6 | W5 (block): `P5 (R, R.Opt.V)`, P5 changes R's discriminant | invalid write | Deep_Finalize raises; GNAT abandons the assignment (R.K stays True, see the `-gnatG` of P5); the block is detached, the write goes to it, and it is freed at unpin |
| 7 | W6: `X.Left.P := V`, old `P`'s Finalize does `X := null` | invalid writes | PE "adjust/finalize raised PROGRAM_ERROR: optional object is in use" |
| 8 | W3: `X.Left.V := (others => Nuke)` built in place | invalid writes | PE |
| 9 | W7: `Y := X`, user Adjust of the copy does `X.Left := null` | invalid reads | PE; Y unchanged |

valgrind memcheck (`run_interf.log`): without pins, -O0 has 552 errors (32
contexts) and -O2 545 (27), with invalid accesses attributed to all 9 cases.
With pins: **0 invalid accesses** at -O0 and -O2. One leak of 208 bytes
remains: case 9's partial copy when `Adjust` raises inside the allocator
(the known decision-3 leak).

### 3.2 Legitimate patterns (`src/trees.adb.gp`, `src/bench.adb`)

Identical checksums in every variant; valgrind 0 errors at N=3000 (tree and
list): recursive `Insert (T.Left, V)` with `in out` (pins T's block for the
call); recursive `Sum` and `Count` (one pin per node); `X := F (X.Left.Data)`
(no pin, §4.3 E2); `X := X.Right` and tree copy (no pin, no user code); list
prepend, reversal with moves and iterative release (no pin).

### 3.3 Cost, -O2, one CPU (`taskset`), median of 5

Workload: 10^6 random keys, 10 sums, copy and release; a list of 10^6
elements in a separate process.

| Variant | insert | sum x10 | copy | release | list | peak tree / list |
|---|---|---|---|---|---|---|
| base (today, no header) | 0.310 s | 0.384 s | 0.104 s | 0.021 s | 0.034 s | 64.5 / 33.2 MB |
| header only (all pins elided) | +25% | +11% | +16% | +5% | 0% | **95.7** / 33.2 MB |
| pins, handler (= `At_End`) | +111% | +91% | +19% | +14% | +2% | same |
| pins, no unpin on exception (unsafe; attribution only) | +82% | +29% | +16% | +9% | +1% | same |
| pins, `Limited_Controlled` guard | +132% | +156% | +20% | +9% | −1% | same |
| pins, atomic counts | +125% | +58% | +16% | +6% | +5% | same |

At 10^5 keys (cache-resident, `results_1e5_tree.txt`), insert/sum: header
+26%/+4%, pins +111%/+36%, guard +178%/+89%, atomic +198%/+49%. Run-to-run
spread is about ±20 points (an earlier full run gave pins +111%/+80%, atomic
+158%/+74%). The benchmark took 35.0 million pins (insert plus 10 sums). The
relaxed `Finalizable` guard variant is void: its `Finalize` was never called
(the package-body defect of §1).

Where the cost comes from [V-run]:

- **Memory.** glibc rounds a 24-byte request to a 32-byte chunk and a 32-byte
  one to 48, so the header costs one size class for half of the payload
  sizes: +48% for the binary tree of `Integer`, 0% for the 16-byte list node.
  [I] A per-type pool with 8-byte granularity (phase 6) would bring
  header-plus-payload back to today's chunk size.
- **Time.** Today `Insert` compiles to a **loop** (tail call eliminated;
  `objdump` of `b_base/trees.o` shows no self-call); the unpin after the call
  makes it real recursion. The handler costs about 30–60 points in `Sum`
  (no-EH gives +29%). A controlled guard costs about twice the handler
  (master-node attach plus abort deferral, visible in `-gnatG`): **use an
  `At_End` cleanup in the finalizer, not a controlled guard object.**
- **Stack depth (behaviour change).** `Append (L.Next, V)` recursion on a
  list of 10^6 elements, 8 MB stack: today a loop that works; with pins it
  overflows (the run ends with `PROGRAM_ERROR` "finalize/adjust raised
  exception"). At 5·10^4 both work. Only E4 restores the old behaviour.

## 4. Specification

### 4.1 Invariant and representation

**Invariant.** A heap block of an optional object is freed only when its pin
count is 0. A *reference* is any address, bounds or by-reference view
derived from a dereference `P._p.all` that is used after another call (user
code) may have run.

**Representation.** `TNIR` designates a generated block record
`TNIB [(discriminants of T, or bounds of an unconstrained array)] is record
_h : Optional_Pins.Header; _v : T [(discriminants)]; end record`, and a
dereference becomes `P._p.all._v`. The header is 8 bytes (16 when T's
alignment is 16). [I] Unconstrained arrays become thin pointers to a
discriminated block, so `null or Vec` shrinks from 16 bytes to 8.

### 4.2 Operations

| Operation | Effect |
|---|---|
| Pin (B) | `B._h.Count += 1` (atomic if §4.8 says so) |
| Unpin (B) | `Count -= 1`; if 0 and `Orphan`: finalize `B._v`, free B |
| Explicit release or replacement of the owner (wrapper assignment of null, new value, copy or move-*out*; `'Move` of a pinned block) | if the old block is pinned: raise `Program_Error` "optional object is in use" **before** any change. The target and the source keep their values; a new value already built is finalized. |
| Implicit release: wrapper Finalize reached from scope exit, an enclosing object's assignment, a discriminant change, deep release of an ancestor, `Unchecked_Deallocation` of a user object that contains optionals | if pinned: the slot becomes null, `Orphan := True`, and `Program_Error` propagates per RM 7.6.1 (for an assignment, GNAT abandons the copy, §3.1 case 6). The block and its payload's finalization are deferred to the last unpin. |
| In-place writes into a pinned block, including replacing optionals that the block owns | allowed (`Insert (T.Left)` must work) |

Moving a pinned block out of its owner is also refused. This "freezes" the
owner slot, so a name can be pinned once per region instead of at each
dereference site (`if Slot = null then pin`); the prototype's `Sum` does this
(one pin per node rather than three).

### 4.3 Which constructs pin

A **region** is a statement with its pre-actions, an object declaration's
initialization, a condition, case selector or return expression, or a loop
with an iterator over a name (R4). In practice it is the transient scope of
the construct.

Within a region that **needs pins**, every evaluated optional dereference
pins its block and records it in a slot of the region. The pins are released
when the region ends, normally, by exception or by abort. A dereference
inside a conditional or short-circuit branch pins only if the branch is
evaluated; slots start null.

**Chain pins.** In `X.Left.Right.Data` each of the three dereferences pins.
A pinned descendant therefore always implies pinned ancestors from the
region's root. The ancestors above a formal root were pinned by the caller's
region. So the check on the top block at an explicit release is complete,
and the exception comes before any change.

A region needs pins if, after expansion, it contains **both** a marked
optional dereference **and** a possibly interfering call: a subprogram or
entry call (direct, indirect, dispatching, imported); a call to the deep
Adjust, Finalize or `"="` of a type whose copy, finalization or equality may
reach user code; a predicate or invariant check; an `Initialize` call; an
allocator with a user-defined pool; a user `Put_Image` or stream attribute.
Calls to the wrapper's own Adjust, Finalize and equality when T reaches no
user code, and to runtime units without callbacks, are safe-listed by entity.

Pins are elided when:

- **E1** the region contains no such call (`T.Left := ...`,
  `if V < T.Data`, `X := X.Left` without user controlled parts or `"="`,
  moves);
- **E2** the dereferences appear only in by-copy actuals of the single
  outermost call, with no other call (`X := F (X.Left.Data)`);
- **E3** the chain root is an object local to the current subprogram that is
  not aliased, renamed, `'Address`'d or up-level referenced
  (`Is_Uplevel_Referenced_Entity`), and is not an actual of a call in the
  region;
- **E4** (later, §5 step 9) every call is to a subprogram proved
  "non-local-release-free" in the same unit, **and** no writable
  by-reference actual statically overlaps another reference in the region.

### 4.4 Wrapper assignment and the final store

For an assignment whose target is a wrapper, the right-hand side is evaluated
in **its own region**, which ends before the swap: use the
`Capture_Assignment_Source` shape `declare Tmp : W := Rhs; begin Lhs := Tmp;
end;`, whose declaration's transient scope closes the pins. Then
`Expand_Optional_Assignment` reads the old block, does **Check_Release** (or
Detach), and swaps. So `X := F (X.Left.Data)`, `X := G (X.Left)` and
`X := X.Left` never see their own pins. The old block is the target's
*owned* block; the target's chain is the blocks that *contain* the slot;
they are disjoint.

For any other target that has controlled parts, the region covers the store,
because user `Finalize`/`Adjust` run during it (W6).

### 4.5 Generated subprograms

Wrapper Adjust: if T's copy may reach user `Adjust`, pin Src and each block
Src owns directly (W7); the copy holds snapshots only of those, and deeper
blocks are read after the user code of their level has run. Wrapper
equality: if T's `"="` may reach user code, pin both blocks for the call
(W8). Wrapper Finalize: detach and raise when pinned (§4.2). Expander-made
calls with by-reference actuals (target-name procedures, t01) are inside the
statement's region: no special case.

### 4.6 User-visible semantics

- **Exception:** `Program_Error`, message "optional object is in use",
  raised at the release, in the task and frame that attempts it. When that
  frame is a user `Finalize`/`Adjust` called during an assignment, RM 7.6.1
  turns it into `Program_Error` at the assignment.
- **State afterwards:** explicit release, everything unchanged; implicit
  release, the owner is null and the old value stays readable and writable
  through live references until the last unpin (writes made through them
  are lost). No leak.
- **Determinism:** whether a program gets `Program_Error` or success can
  depend on the evaluation order the compiler picks, within Ada's freedom.
  Memory safety does not.

### 4.7 W5 (wrapper slot in a variant): static rule

Pins cannot cover R5. The reference is to the slot, which the discriminant
change overwrites. Pinning the block that the slot owns would also forbid
the release *through the formal*, which the AI allows (`Clear (X)`).

**Rule.** Reject an actual for a by-reference, `in out` or `out` formal, or
an iterator name, that is or contains a wrapper and is a
discriminant-dependent component of a possibly mutable object, using the
existing RM 8.5.1(5) renaming test `Is_Dependent_Component_Of_Mutable_Object`
(`sem_util.adb:17501`). v01 is then rejected; case 6 (a part *inside* the
block) stays legal and safe.

### 4.8 Tasking and abort

- **Concurrent reads.** Concurrent unsynchronised *reads* of the same
  optional are legal Ada (9.10), but with pins both readers write the count.
  Plain counts can race to a value that is too high (spurious PE or leak) or
  too low (lost protection when a task later interferes with itself).
  Options: always atomic, or a documented erroneousness. Parallel read-only
  traversals also contend on the root header's cache line, an inherent cost
  for a design goal of the proposal. (Rendezvous and protected actions
  synchronise, so plain counts are correct across them.)
- **Abort.** "Check, pin, record slot" plus an `At_End` unpin keeps
  `count >= live references` at every instruction, so it is never unsafe; an
  abort between the pin and the slot store leaks a pin. Deferring abort
  around those two instructions closes the window at the cost of two
  soft-link calls per pin when `Abort_Allowed` [I].

### 4.9 What the existing code becomes

| Code | Becomes |
|---|---|
| `Capture_Assignment_Source` (`oo:436`, hook `sem_ch5.adb:433`) | **Stays.** It is the means of closing the right-hand-side region before the swap (§4.4), and it avoids spurious PE (`X.Left.Data := F` where F replaces X succeeds). Its "KNOWN GAP" (`oo:775-781`, k01) is no longer unsafe: it becomes PE. |
| `Distribute_Conditional` (`oo:454`) | stays (protocol choice per branch) |
| `Expand_Optional_Assignment` (`oo:1458`) | gains Check_Release/Detach before `Swap` (`oo:1491`) |
| `Expand_Owned_Source_Assignment`, `Source_May_Be_Owned` (`oo:1725`, `3616`) | stay (owner aliasing `N := N.Next` is a protocol matter, not interference) |
| `Order_Optional_Actuals` (`oo:3243`, `sem_res.adb:4233`), `Is_Risky_Actual` (`oo:2310`), `Hoist_Optional_Indexes` (`oo:2024`, `sem_res.adb:9827`, `11918`), `Recheck_Optional_Dereferences` (`oo:3365`), copy-back rechecks `Make_Optional_Null_Checks` (`oo:2697`, `exp_ch6.adb:2193`) | **redundant for safety**. They only turn some PE into success. Remove after step 7 to simplify, or keep as an optimisation (owner decision). |
| Overlapping-actuals rejection (`Check_Optional_Actuals`, `oo:824`, `sem_res.adb:5360`) | no longer needed for safety (`Swap (X, X.Left)` releasing A gives PE). It also rejects calls that are well defined under pins, e.g. `Assign (X.Left, X)`. Could become a warning. |
| Renaming and `'Access` rejections (`oo:1323`, `sem_ch8.adb:1593`; `oo:1078`) | keep. A renaming could later be legal with a scope-long region; `'Access` cannot. |
| new | W5 rule (§4.7); a rule for aliased parameters whose result may be kept (Reference functions on a container inside an optional) |

## 5. Implementation plan (front end; gigi unchanged [I])

Each step is separately testable against: `tools/run-tests.sh`, the review3
and review4 reproducers, `tools/spike2/repro/w7`, `w8`, `tree_demo`, valgrind.

1. **(M) The falsifier: regions with an address-keyed pin table, no
   representation change.**
   - Runtime `s-optpin.ads/.adb` (`Pin`, `Unpin`, `Check_Release`, `Detach`
     on a hash set of addresses), `rtsfind.ads` entries. Mark each dereference built by `Make_Designated_Ref` (`oo:2577`), which
     serves `Rewrite_Optional_Prefix` `oo:3525` (callers `sem_ch4.adb:2840`,
     `5443`, `6420`, `sem_attr.adb:2142`), `Resolve_Optional_Conversion`
     `oo:3476` (callers `sem_res.adb:2571`, `3161`) and
     `Expand_Optional_Equality` `oo:1638`; there, call
     `Establish_Transient_Scope` (`exp_ch7.adb:4197`).
   - New `Process_Pin_Region (N)` in `expander.adb:537-553`, just before
     `Wrap_Transient_Statement`/`Declaration`/`Expression`: scan N and the
     scope's pending actions for marked dereferences and non-safe-listed
     calls; if both are present, rewrite each `P._p.all` as
     `Pin_Ref (Slot_k, P._p).all` and declare `Slot_k`.
   - Unpin in a new case of `Build_Finalizer` (`exp_ch7.adb:1791`) for slot
     objects: an `At_End` finalizer, exception- and abort-safe, not a
     controlled guard (§3.3).
   - Release checks in the generated Finalize (`oo:2868-2922`) and before
     `Swap` (`oo:1491`); extend `Capture_Assignment_Source` (`oo:647-664`) to
     a wrapper target whose right-hand side has dereferences and calls.
   - *Expected:* every review4 reproducer gives PE or CE, 0 valgrind errors;
     suite unchanged. *Falsified if* a context that holds dereferences has no transient scope
     (`Find_Transient_Context` returns Empty: declare expressions, contracts,
     default expressions, iteration schemes, build-in-place returns,
     library-level elaboration) and no other place gives a region; or the
     right-hand-side region cannot be closed before the swap; or the suite
     shows self-pins (spurious PE).
2. **(S) Loops.** In `Expand_Iterator_Loop_Over_Array` (`exp_ch5.adb:5117`)
   and `..._Over_Container` (`5407`), wrap the loop in a block with one slot
   pinned before the loop.
3. **(S) Generated subprograms.** Wrapper Adjust and equality pins in
   `Make_Wrapper_Bodies` (`oo:2751`), plus a "may reach user code"
   classification per type (computed at freeze, next to
   `Build_Pending_Wrapper_Bodies`, `exp_ch3.adb:10157`). Tests: w7 and w8 give
   PE, valgrind clean.
4. **(M) The header** `TNIB` replaces the table. Touches `Build_Wrapper`
   (`oo:256`), `Make_Designated_Ref`, `Is_Optional_Dereference` (`oo:2284`),
   `Optional_Deref_Owner` (`oo:3162`), `Is_Optional_Aggregate` (`oo:2261`), the
   implicit allocation (`oo:3456-3470`), the generated bodies, and
   `Complete_Optional_Wrapper` (`oo:1402`), which completes TNIB after T for
   self- and mutual recursion. Rerun §3.3 with the real compiler.
5. **(S) The W5 rule** in `Check_Optional_Actuals` (`oo:824`), plus loop names.
6. **(S) Elision E1–E3.**
7. **(S) Retire** `Order_Optional_Actuals`, `Hoist_Optional_Indexes`,
   `Recheck_Optional_Dereferences` and the copy-back rechecks. Count the tests
   that move from success to PE.
8. **(S) Tasking.** An atomic option (`System.Atomic_Operations` or the
   `__atomic` builtins), chosen by an owner decision.
9. **(L, optional) E4**, the interprocedural "non-local-release-free"
   analysis. It needs callee bodies that are complete at the call (recursion),
   e.g. a per-subprogram constant whose value is fixed at the end of the unit
   and folded by the back end [I]. It restores tail calls and header-only cost
   for `Insert`, `Sum`, `Count` and `Append`.

## 6. Limits

**What stays unsafe or undefined after the mechanism:**

- Unchecked features (erroneous in standard Ada): `Unchecked_Conversion` of
  wrappers or blocks, `'Address` of parts plus overlays,
  `Unchecked_Deallocation` of a user object while a reference into it (not
  into an optional block) is live.
- Values that hold references by design and are stored in objects:
  container cursors, iterators and `Reference` objects into a container that
  lives inside an optional block. When the block is released the container
  is finalized and they dangle (standard Ada: invalid cursors). Pins do not
  see them; the aliased-parameter rule covers only `Reference` results.
- Tasks: unsynchronised update and read stays erroneous (9.10); with
  non-atomic counts, concurrent legal reads can corrupt them (§4.8).
- W5 relies on the static rule; formals whose constrainedness is unknown are
  rejected conservatively.
- References created *by* foreign code (C) are not covered (releases are).
- Any reference the expander creates outside a region (e.g. a future
  optimisation caching a pointer across statements). Front-end rule: every
  `P._p.all` goes through `Make_Designated_Ref`.

**What it costs users:**

- New `Program_Error` on code that is arguably fine: releasing an optional
  inside a loop over one of its parts, then exiting (as with the
  Ada.Containers tampering checks); a user `Adjust`/`Finalize`/`"="` that
  touches the structure being copied or compared; a callee that replaces,
  through a global, the tree whose part it received; and, if the reordering
  code is removed, `X.Left.Data := F` with F replacing X (keep
  `Capture_Assignment_Source` to avoid this).
- Implicit releases of pinned blocks make the owner null and lose writes
  made through stale references (only in programs that also got the PE).
- Time, memory and lost tail calls (deep recursion can overflow) as in §3.3,
  until E4.

## 7. Recommendation and open questions

| Mechanism | Covers (R1–R6, W7, W8) | Never an invalid access? | Cost | Risk |
|---|---|---|---|---|
| M1 pins with PE (recommended, plus E1–E4 and the W5 rule) | R1–R4, W7, W8; R5 by the static rule; R6 stays rejected | yes, except §6 | +8 bytes per block (0–50% memory); 0 to +110% time on call-heavy recursion before E4 | moderate: regions in every context (step 1) |
| M1 with detach and no exception | same | yes | fewer pins (innermost only) | silent lost updates |
| M2 global quarantine | R1–R4 | only if payload finalization is deferred too | no header; unbounded growth | semantics of 7.6.1 timing |
| M3 reordering | part of R1, R3 | no (H1, W5–W8 impossible) | small | endless reviews |
| M4 static only | everything it accepts | yes | none at run time | rejects the core recursive idiom |

**Open questions for the project owner:**

1. **Exception or deferred release** on the explicit-release path? PE before
   the change is recommended, in the spirit of the tampering checks.
2. **Header:** is 8 bytes per optional value acceptable (+48% for a 24-byte
   node), or should the owner-pointer low bits or a custom pool come first?
3. **Which exception:** `Program_Error`, or a new
   `Optional_Error`/`Tampering_Error`? The proposal has none.
4. **Counts:** always atomic, or plain with concurrent pinned reads documented
   as erroneous?
5. **Existing rejections:** keep the overlapping-actuals rejection as an error
   or make it a warning? Retire the reordering code (§4.9) or keep it to
   reduce PE?
6. **Is E4 required before release,** given the loss of tail calls and deep
   recursion (§3.3)?
7. **Tell the ARG?** The amended 6.4.1(18/3) speaks of "set to null", but
   under this representation replacing a value also releases the block. Pins
   make both defined; the AI could say so.
