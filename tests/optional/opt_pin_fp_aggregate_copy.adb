--  FALSE POSITIVE (review 12, fuzz seed 7213684, reduced): the call
--  P2 (G.Items (1), Holder'(Cnt => G.Items (1).K, others => <>)), where P2
--  sets its out formal A0 (G.Items (1)) to null. The aggregate actual is
--  built in a temporary by actions before the call (Tmp.Cnt := G.Items
--  (1).K); the pin of the block of G.Items (1) taken there was held until
--  the end of the call, so A0 := null raised "optional object is in use".
--  The assignment copies an elementary value into the temporary: the pin
--  is now removed after it. Case 2: the value is copied by a constant made
--  by the compiler for the component of an allocated aggregate (Items =>
--  (1 => Leaf'(K => G.Items (1).K), ...)). Case 3: both, with a read of
--  the enclosing block G (whose pin is kept: it is in the call too).
--  Case 4: the component is the optional itself (Items => (1 => G.Items
--  (1), ...) copies it), P3 replaces G.Items (1) then reads A2.Items (1):
--  the aggregate owns its copy.
--  Expected: no exception.
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Fp_Aggregate_Copy is
   type Leaf is record
      K : Integer := 0;
   end record;
   subtype OLeaf is null or Leaf;
   type Kind is (KA, KB);
   type VRec (D : Kind := KA) is record
      K : Integer := 0;
      case D is
         when KA => Ov : OLeaf;
         when KB => null;
      end case;
   end record;
   type Arr is array (1 .. 3) of OLeaf;
   type Holder is record
      Cnt   : Integer := 0;
      Items : Arr;
      R     : VRec;
   end record;
   G : null or Holder;
   procedure P2 (A0 : out OLeaf; A2 : in Holder) is
   begin
      A0 := null;
      Put_Line ("P2" & A2.Cnt'Image & " "
                & Boolean'Image (A2.Items (1) = null));
   end P2;
   procedure P3 (A0 : out OLeaf; A2 : in Holder) is
   begin
      A0 := Leaf'(K => 99);
      Put_Line ("P3" & Integer'Image (A2.Items (1).K));
   end P3;
   procedure Reset is
   begin
      G := Holder'(Cnt => 1, Items => (1 => Leaf'(K => 11), others => null),
                   R => (D => KA, K => 5, Ov => null));
   end Reset;
begin
   Reset;
   P2 (G.Items (1), Holder'(Cnt => G.Items (1).K, others => <>));
   Put_Line ("1 " & Boolean'Image (G.Items (1) = null));
   Reset;
   P2 (G.Items (1),
       Holder'(Cnt => 1, Items => (1 => Leaf'(K => G.Items (1).K),
                                   others => null), others => <>));
   Put_Line ("2 " & Boolean'Image (G.Items (1) = null));
   Reset;
   P2 (G.Items (1),
       Holder'(Cnt => G.Items (1).K + G.R.K,
               Items => (1 => Leaf'(K => G.Items (1).K), others => null),
               others => <>));
   Put_Line ("3 " & Boolean'Image (G.Items (1) = null));
   Reset;
   P3 (G.Items (1),
       Holder'(Cnt => 1, Items => (1 => G.Items (1), others => null),
               others => <>));
   Put_Line ("4" & Integer'Image (G.Items (1).K));
exception
   when E : Program_Error => Put_Line ("PE");
end Opt_Pin_Fp_Aggregate_Copy;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: P2 11 TRUE
--  OUTPUT: 1 TRUE
--  OUTPUT: P2 1 FALSE
--  OUTPUT: 2 TRUE
--  OUTPUT: P2 16 FALSE
--  OUTPUT: 3 TRUE
--  OUTPUT: P3 11
--  OUTPUT: 4 99
--  TEST: run -gnatX0 -O2
--  OUTPUT: P2 11 TRUE
--  OUTPUT: 1 TRUE
--  OUTPUT: P2 1 FALSE
--  OUTPUT: 2 TRUE
--  OUTPUT: P2 16 FALSE
--  OUTPUT: 3 TRUE
--  OUTPUT: P3 11
--  OUTPUT: 4 99
