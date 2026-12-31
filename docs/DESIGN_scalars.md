# Design: scalar optionals (`null or Integer`)

Extends `DESIGN_phase2_3.md` (composite optionals, called *boxed* here).
Rules are those of AI22-0152-1.

## 1. Representation

For a scalar type T, `null or T` is a plain record, called an *inline* wrapper:

```ada
type TNI is record
   _h : Boolean := False;    --  has a value
   _v : T;                   --  meaningful only if _h
end record;
```

- It has its own entity flag, `Is_Inline_Optional` (base type only).
  **`Is_Optional_Wrapper` stays False for it.** About 100 places in the front
  end test `Is_Optional_Wrapper` to handle the pointer, ownership,
  finalization, moves or pins; none of them concerns an inline wrapper, and
  this way none of them can apply to it by mistake.
- `Is_Optional_Type (T)` is True for both forms. Only name resolution,
  legality and the routines of the table below use it.
- It is **not** controlled: no Adjust, Finalize, Release, Move or equality
  subprograms, no access type, no heap block, no pins, and
  `Has_Optional_Component` is not set on enclosing types because of it.
- The form depends on the wrapper, never on T: a private type whose full view
  is scalar has a boxed wrapper (its clients only see the partial view, and all
  units must agree on the representation).
- `Optional_Value_Type (W)` returns T for both forms: the type of `_v`, or the
  designated type (`Optional_Designated_Type`) of a boxed wrapper.
  `Optional_Designated_Type`, `Optional_Access_Type`, `Make_Component_Ref` and
  `Make_Designated_Ref` are only for boxed wrappers.

## 2. Values

| Source | Boxed (existing) | Inline |
|---|---|---|
| `null` where W is expected | `(_p => null)` | `(_h => False, _v => <>)` |
| T value V where W is expected | `(_p => new T'(V))` | `(_h => True, _v => T'(V))` |
| W value X where T is expected | `X._p.all`, access check | `X._v`, null check |
| `X = null` | `X._p = null` | `not X._h` |
| `X = Y`, both W | call to the equality function | `X._h = Y._h and then (not X._h or else X._v = Y._v)` |
| `X = V`, V of type T | `if X._p = null then False else ...` | `X._h and then X._v = V` |
| `X := Y` | copy, then swap | ordinary record assignment |
| `X := null` | `Finalize (X)` | `X._h := False` |

The null check: evaluating `X._v` raises Constraint_Error if `X._h` is False.
It is generated when the selected component `X._v` is expanded, by inserting
`[constraint_error when not X._h]` before it (as `Generate_Discriminant_Check`
does), unless access checks are suppressed. `X` must be evaluated once.
The check is made only for selections flagged `Do_Optional_Value_Check`, set by
the conversion of an expression of the program (`Resolve_Optional_Conversion`).
All other selections of `_v` are the compiler's own (initialization, aggregates,
equality under a test of `_h`) and have no check.

An atomic or volatile optional is read once, as a whole, and `_h` and `_v` are
taken from that copy; `null` is assigned to it as a whole.

Reading `_v` of a null value never happens, so an invalid `_v` is harmless; it
must not be subject to validity, range or predicate checks when a whole
wrapper is copied or initialized by default.

## 3. Subtypes

`null or Natural` and `null or Integer` are subtypes of one type (they are
assignable to each other), so they share one wrapper base type:

- one wrapper record per scalar *base* type, whose `_v` is of the first subtype
  (unconstrained base range for the predefined types);
- `null or S` for another subtype S is a record subtype of that wrapper, with a
  link to S. `Optional_Value_Subtype` returns S for it;
- a T value converted to `null or S` is qualified with S (range and predicate
  checks);
- assigning a value of `null or S1` where `null or S2` is expected checks, if
  the value is not null, that it belongs to S2 (Constraint_Error or
  Assertion_Error). Null passes without any check.

Consequences for the code (from the review of step 1):

- `null or S1` and `null or S2` have the same base type, so resolution sees no
  conversion between them and records without discriminants get no constraint
  check. One routine, "check a wrapper value against a subtype", must be called
  at every place where a value takes a subtype: assignment, initialization,
  defaults, actuals (in, and the copy back of out and in out), results,
  components of aggregates, allocators, qualified expressions, conversions.
  The target subtype comes from the context, not from the type of the
  expression, which may be the base wrapper.
- A range check raises Constraint_Error whatever the assertion policy: it must
  not be implemented as a predicate of the record subtype.
- `Optional_Value_Type` has to be split: the linked subtype (conversions,
  messages), the base type (equality: `X = -1` is False for `null or Natural`,
  it does not raise), and the type of `_v` (layout).
- `_v` keeps the first subtype T, so that layout and validity checks are those
  of T. S may have values outside of T (`T'Base range ...`): `null or S` is
  then rejected with a clear error, unless S is statically within T, or T is
  unconstrained. A nonstatic S of the same type as T, `T range A .. B`, is
  always within T.
- Wrappers are looked up by first subtype; the subtypes are cached apart.
  Whether a type is held in line is also decided from its first subtype.
- Static matching of two such subtypes compares the linked subtypes (profiles
  of access-to-subprogram types, 'Access, conformance).

## 4. Operators and contexts

An optional operand of a predefined operator other than `=` and `/=` is
replaced by its value (null check). Ranges, conditions, case selectors,
attributes and conversions likewise. Membership does not raise.

## 5. Steps

1. Inline wrapper for first subtypes: declarations, components, parameters,
   results, `null`, conversions, equality, assignment, defaults.
2. Other subtypes and range constraints.
3. Operators, ranges, conditions, membership, attributes, conversions,
   actuals of mode out and in out.
4. Generics, containers, `'Move`, streams, `'Image`, `'Value`.

Anything not yet done must be rejected with a clear message, never compiled
into wrong code.
