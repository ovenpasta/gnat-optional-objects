--  Step 3.4: null inclusions of types declared in other units (record and
--  array types of a library package, of a child unit, of an instance, and
--  String), used across unit interfaces: parameters of all modes, function
--  results, components of records of other units, arrays of null or String,
--  deep copies, equality, 'Move, the interference check (a callee in another
--  unit releases the owner while the caller holds a part), a unit compiled
--  with the check suppressed, library-level objects in several units, and a
--  unit that only uses null or in its body. The wrapper of each type is
--  declared in every compilation that needs it, in its main unit, with link-
--  once subprograms (see Optional_Objects.Build_Foreign_Wrapper).

with Ada.Text_IO;          use Ada.Text_IO;
with Opt_Xu_Api;           use Opt_Xu_Api;
with Opt_Xu_Body_Only;
with Opt_Xu_Hold;          use Opt_Xu_Hold;
with Opt_Xu_Inst;
with Opt_Xu_Quiet;
with Opt_Xu_Types;         use Opt_Xu_Types;
with Opt_Xu_Types.Kids;
with Opt_Xu_Upper;

procedure Opt_Xu_Main is
   X  : null or Rec;
   N  : null or String := Name (42);
   H1 : Holder;
   H2 : Holder;
   R  : Row;
   A1 : null or Arr;
   A2 : null or Arr;
   Bx : Opt_Xu_Types.Kids.Box := Opt_Xu_Types.Kids.Mk (7, "kid");
   P1 : null or Opt_Xu_Inst.Pair := Opt_Xu_Inst.Pair'(1, 2);
   P2 : null or Opt_Xu_Inst.Pair;
   M  : null or Mat := Mat'((1, 2), (3, 4));
   V  : null or Var := Var'(Len => 4, Txt => "four");
   Nd : null or Node := Node'(1, Node'(2, null));

   function Str (X : null or String) return String is
     (if X = null then "<null>" else X);

   procedure Peek (X : Rec) is
      S : constant String := X.S;
   begin
      Opt_Xu_Quiet.Clear;
      Put_Line ("peek " & S);
   end Peek;

begin
   --  Parameters of all modes and results

   Put_Line (Image (X));
   X := Rec'(5, "abc");
   Bump (X);
   Put_Line (Image (X));
   Fill (X, 9);
   Put_Line (Image (X));
   Put_Line (Str (N) & "/" & Str (Name (1)));
   Put_Line (Boolean'Image (Name (0) = null));
   Put_Line (Boolean'Image (Same (N, Name (42))));
   Put_Line (Sum (M)'Image & Var_Len (V)'Image & Var_Len (null)'Image);

   --  Components of a record of another unit: copy and equality

   H1 := (V => X, N => N);
   H2 := H1;
   Put_Line (Boolean'Image (Opt_Xu_Hold."=" (H1, H2)));
   H2.V.N := 0;
   Put_Line (Boolean'Image (Opt_Xu_Hold."=" (H1, H2)) & H1.V.N'Image);
   H2 := H1;
   H2.N := Name (0);
   Put_Line (Boolean'Image (Opt_Xu_Hold."=" (H1, H2)));

   --  Arrays of null or String, library-level objects of other units

   Set (R (2), "hello");
   Put_Line (Str (R (2)) & R (2)'Length'Image);
   G := R (2);
   R (2) := null;
   GR := (others => G);
   Names (2) := GR (3);
   Put_Line (Str (G) & " " & Str (Names (2)) & " "
             & Boolean'Image (R (2) = null));

   --  'Move across units

   A1 := Arr'(1, 2);
   A2 := Arr'(3, 4, 5);
   Swap (A1, A2);
   Put_Line (A1'Length'Image & A2'Length'Image);
   declare
      Z : null or Arr := Take (A1);
   begin
      Put_Line (Boolean'Image (A1 = null) & Z'Length'Image & Z (3)'Image);
   end;

   --  A child unit, an instance, a type with its own wrapper

   Put_Line (Bx.R.S & Bx.N.Next.V'Image & " " & Str (Bx.T));
   Q (P1, P2);
   Put_Line (P2.A'Image & P1.A'Image);
   Nd.Next.Next := Node'(3, null);
   Put_Line (Nd.Next.Next.V'Image);

   --  A library-level function

   Put_Line (Str (Opt_Xu_Upper (N)) & " "
             & Boolean'Image (Opt_Xu_Upper (null) = null));

   --  A unit that uses null or only in its body

   Put_Line (Opt_Xu_Body_Only.Run);

   --  A unit compiled with the interference check suppressed

   Opt_Xu_Quiet.Put (X);
   X := null;
   Put_Line (Image (Opt_Xu_Quiet.Get));
   Opt_Xu_Quiet.Twice (N);
   Put_Line (N);

   --  The interference check across units: Show calls Kill, which releases
   --  Global, whose value the caller passes by reference (not detected with
   --  -gnatp, the release is then erroneous; Show does not read X after it)

   Global := Rec'(1, "glo");
   begin
      Show (Global);
      Put_Line ("no error");
   exception
      when Program_Error =>
         Put_Line ("Program_Error " & Image (Global));
   end;

   --  The same when the release is made by the unit compiled with the
   --  check suppressed: the release procedure of the wrapper still tests
   --  the pins taken by the caller (the block is detached from Store and
   --  released by the last unpin; erroneous and not detected with -gnatp)

   Opt_Xu_Quiet.Store := Rec'(2, "qui");
   begin
      Peek (Opt_Xu_Quiet.Store);
   exception
      when Program_Error =>
         Put_Line ("Program_Error " & Image (Opt_Xu_Quiet.Get));
   end;
end Opt_Xu_Main;


--  TEST: run -gnatX0
--  WITH: support/opt_xu_types.ads support/opt_xu_types-kids.ads support/opt_xu_types-kids.adb support/opt_xu_gen.ads support/opt_xu_inst.ads support/opt_xu_api.ads support/opt_xu_api.adb support/opt_xu_hold.ads support/opt_xu_body_only.ads support/opt_xu_body_only.adb support/opt_xu_quiet.ads support/opt_xu_quiet.adb support/opt_xu_upper.ads support/opt_xu_upper.adb
--  VALGRIND
--  OUTPUT: null
--  OUTPUT:  6 abc
--  OUTPUT:  9 fil
--  OUTPUT: n 42/n 1
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT:  10 4-1
--  OUTPUT: TRUE
--  OUTPUT: FALSE 9
--  OUTPUT: FALSE
--  OUTPUT: hello 5
--  OUTPUT: hello hello TRUE
--  OUTPUT:  3 2
--  OUTPUT: TRUE 3 5
--  OUTPUT: box 8 kid
--  OUTPUT:  101 1
--  OUTPUT:  3
--  OUTPUT: N 42 TRUE
--  OUTPUT: body 1 10 FALSE
--  OUTPUT:  9 fil
--  OUTPUT: n 42n 42
--  OUTPUT: Program_Error  1 glo
--  OUTPUT: Program_Error null

--  TEST: run -gnatX0 -O2
--  WITH: support/opt_xu_types.ads support/opt_xu_types-kids.ads support/opt_xu_types-kids.adb support/opt_xu_gen.ads support/opt_xu_inst.ads support/opt_xu_api.ads support/opt_xu_api.adb support/opt_xu_hold.ads support/opt_xu_body_only.ads support/opt_xu_body_only.adb support/opt_xu_quiet.ads support/opt_xu_quiet.adb support/opt_xu_upper.ads support/opt_xu_upper.adb
--  VALGRIND
--  OUTPUT: null
--  OUTPUT:  6 abc
--  OUTPUT:  9 fil
--  OUTPUT: n 42/n 1
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT:  10 4-1
--  OUTPUT: TRUE
--  OUTPUT: FALSE 9
--  OUTPUT: FALSE
--  OUTPUT: hello 5
--  OUTPUT: hello hello TRUE
--  OUTPUT:  3 2
--  OUTPUT: TRUE 3 5
--  OUTPUT: box 8 kid
--  OUTPUT:  101 1
--  OUTPUT:  3
--  OUTPUT: N 42 TRUE
--  OUTPUT: body 1 10 FALSE
--  OUTPUT:  9 fil
--  OUTPUT: n 42n 42
--  OUTPUT: Program_Error  1 glo
--  OUTPUT: Program_Error null

--  TEST: run -gnatX0 -O2 -gnatn
--  WITH: support/opt_xu_types.ads support/opt_xu_types-kids.ads support/opt_xu_types-kids.adb support/opt_xu_gen.ads support/opt_xu_inst.ads support/opt_xu_api.ads support/opt_xu_api.adb support/opt_xu_hold.ads support/opt_xu_body_only.ads support/opt_xu_body_only.adb support/opt_xu_quiet.ads support/opt_xu_quiet.adb support/opt_xu_upper.ads support/opt_xu_upper.adb
--  VALGRIND
--  OUTPUT: null
--  OUTPUT:  6 abc
--  OUTPUT:  9 fil
--  OUTPUT: n 42/n 1
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT:  10 4-1
--  OUTPUT: TRUE
--  OUTPUT: FALSE 9
--  OUTPUT: FALSE
--  OUTPUT: hello 5
--  OUTPUT: hello hello TRUE
--  OUTPUT:  3 2
--  OUTPUT: TRUE 3 5
--  OUTPUT: box 8 kid
--  OUTPUT:  101 1
--  OUTPUT:  3
--  OUTPUT: N 42 TRUE
--  OUTPUT: body 1 10 FALSE
--  OUTPUT:  9 fil
--  OUTPUT: n 42n 42
--  OUTPUT: Program_Error  1 glo
--  OUTPUT: Program_Error null

--  TEST: run -gnatX0 -gnatp
--  WITH: support/opt_xu_types.ads support/opt_xu_types-kids.ads support/opt_xu_types-kids.adb support/opt_xu_gen.ads support/opt_xu_inst.ads support/opt_xu_api.ads support/opt_xu_api.adb support/opt_xu_hold.ads support/opt_xu_body_only.ads support/opt_xu_body_only.adb support/opt_xu_quiet.ads support/opt_xu_quiet.adb support/opt_xu_upper.ads support/opt_xu_upper.adb
--  VALGRIND
--  OUTPUT: null
--  OUTPUT:  6 abc
--  OUTPUT:  9 fil
--  OUTPUT: n 42/n 1
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT:  10 4-1
--  OUTPUT: TRUE
--  OUTPUT: FALSE 9
--  OUTPUT: FALSE
--  OUTPUT: hello 5
--  OUTPUT: hello hello TRUE
--  OUTPUT:  3 2
--  OUTPUT: TRUE 3 5
--  OUTPUT: box 8 kid
--  OUTPUT:  101 1
--  OUTPUT:  3
--  OUTPUT: N 42 TRUE
--  OUTPUT: body 1 10 FALSE
--  OUTPUT:  9 fil
--  OUTPUT: n 42n 42
--  OUTPUT: no error
--  OUTPUT: peek qui

--  TEST: run -gnatX0 -gnatp -O2
--  WITH: support/opt_xu_types.ads support/opt_xu_types-kids.ads support/opt_xu_types-kids.adb support/opt_xu_gen.ads support/opt_xu_inst.ads support/opt_xu_api.ads support/opt_xu_api.adb support/opt_xu_hold.ads support/opt_xu_body_only.ads support/opt_xu_body_only.adb support/opt_xu_quiet.ads support/opt_xu_quiet.adb support/opt_xu_upper.ads support/opt_xu_upper.adb
--  VALGRIND
--  OUTPUT: null
--  OUTPUT:  6 abc
--  OUTPUT:  9 fil
--  OUTPUT: n 42/n 1
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT:  10 4-1
--  OUTPUT: TRUE
--  OUTPUT: FALSE 9
--  OUTPUT: FALSE
--  OUTPUT: hello 5
--  OUTPUT: hello hello TRUE
--  OUTPUT:  3 2
--  OUTPUT: TRUE 3 5
--  OUTPUT: box 8 kid
--  OUTPUT:  101 1
--  OUTPUT:  3
--  OUTPUT: N 42 TRUE
--  OUTPUT: body 1 10 FALSE
--  OUTPUT:  9 fil
--  OUTPUT: n 42n 42
--  OUTPUT: no error
--  OUTPUT: peek qui

--  The verifier accounts for every dereference
--  TEST: compile -gnatX0 -gnatd_O
--  WITH: support/opt_xu_types.ads support/opt_xu_types-kids.ads support/opt_xu_types-kids.adb support/opt_xu_gen.ads support/opt_xu_inst.ads support/opt_xu_api.ads support/opt_xu_api.adb support/opt_xu_hold.ads support/opt_xu_body_only.ads support/opt_xu_body_only.adb support/opt_xu_quiet.ads support/opt_xu_quiet.adb support/opt_xu_upper.ads support/opt_xu_upper.adb
--  EXPECT-LINE: rejected: 0
