--  Null inclusions in generic units, over four units: the generic package
--  (support/opt_gm_gen), the actual types (support/opt_gm_types: a record
--  with a controlled component, a private type with a user-defined "="),
--  the instances (support/opt_gm_inst, also with String), and this client.
--  "null or E" in an instance and "null or Actual" in the client denote the
--  same type: values pass both ways without conversion, and the equality
--  of the optionals is the visible "=" of the actual (Secret compares
--  modulo 10). Every controlled component is finalized exactly once.

with Ada.Text_IO;  use Ada.Text_IO;
with Opt_Ctl;
with Opt_Gm_Types; use Opt_Gm_Types;
with Opt_Gm_Inst;  use Opt_Gm_Inst;

procedure Opt_Gm_Main is
   P  : null or Pair;
   S1 : null or Secret := Make (13);
   S2 : null or Secret;
   St : null or String := "abc";
   LP : null or Pairs.Node;
   LS : Secrets.Node := Secrets.Push (null, Make (1));
   LT : null or Strings.Node;
begin
   for I in 1 .. 3 loop
      LP := Pairs.Push (LP, Pair'(A => I, B => -I, C => <>));
   end loop;
   Put_Line ("pairs: " & Pairs.Image (LP) & "live" & Opt_Ctl.Live'Image);

   --  Instance to client and back: the same type

   P := Pairs.First (LP);
   Put_Line ("first: " & Img (Pair'(P)));
   P.A := 30;
   Pairs.Set_First (LP, P);
   Put_Line ("pairs: " & Pairs.Image (LP));
   Pairs.Set_First (LP, null);
   Put_Line ("pairs: " & Pairs.Image (LP) & "live" & Opt_Ctl.Live'Image);

   --  A private type with a user-defined equality

   S2 := Secrets.First (LS);
   Put_Line ("eq: " & Boolean'Image (S1 = S2) & " " & Boolean'Image (S1 /= S2)
             & " " & Boolean'Image (S1 = Make (3)));
   Secrets.Set_First (LS, S1'Move);
   Put_Line ("secrets: " & Secrets.Image (LS) & Boolean'Image (S1 = null));
   LS := Secrets.Push (LS, Make (2));
   Put_Line ("secrets: " & Secrets.Image (LS) & Secrets.Length (LS)'Image);

   --  Strings

   LT := Strings.Push (LT, St);
   LT := Strings.Push (LT, "de");
   St := Strings.First (LT);
   Put_Line ("strings: " & Strings.Image (LT) & St);
   St := null;
   Strings.Set_First (LT, St);
   Put_Line ("strings: " & Strings.Image (LT) & Strings.Length (LT)'Image);

   LP := null;
   P := null;
   Put_Line ("live" & Opt_Ctl.Live'Image & " errors" & Opt_Ctl.Errors'Image);
end Opt_Gm_Main;

--  TEST: run -gnatX0
--  WITH: support/opt_ctl.ads support/opt_ctl.adb support/opt_gm_gen.ads support/opt_gm_gen.adb support/opt_gm_types.ads support/opt_gm_types.adb support/opt_gm_inst.ads
--  VALGRIND
--  OUTPUT: pairs: ( 3,-3) ( 2,-2) ( 1,-1) live 3
--  OUTPUT: first: ( 3,-3)
--  OUTPUT: pairs: ( 30,-3) ( 2,-2) ( 1,-1) 
--  OUTPUT: pairs: - ( 2,-2) ( 1,-1) live 3
--  OUTPUT: eq: FALSE TRUE TRUE
--  OUTPUT: secrets: # 13 TRUE
--  OUTPUT: secrets: # 2 # 13  2
--  OUTPUT: strings: de abc de
--  OUTPUT: strings: - abc  2
--  OUTPUT: live 0 errors 0
--  TEST: run -gnatX0 -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb support/opt_gm_gen.ads support/opt_gm_gen.adb support/opt_gm_types.ads support/opt_gm_types.adb support/opt_gm_inst.ads
--  VALGRIND
--  OUTPUT: pairs: ( 3,-3) ( 2,-2) ( 1,-1) live 3
--  OUTPUT: first: ( 3,-3)
--  OUTPUT: pairs: ( 30,-3) ( 2,-2) ( 1,-1) 
--  OUTPUT: pairs: - ( 2,-2) ( 1,-1) live 3
--  OUTPUT: eq: FALSE TRUE TRUE
--  OUTPUT: secrets: # 13 TRUE
--  OUTPUT: secrets: # 2 # 13  2
--  OUTPUT: strings: de abc de
--  OUTPUT: strings: - abc  2
--  OUTPUT: live 0 errors 0
--  TEST: run -gnatX0 -gnatp
--  WITH: support/opt_ctl.ads support/opt_ctl.adb support/opt_gm_gen.ads support/opt_gm_gen.adb support/opt_gm_types.ads support/opt_gm_types.adb support/opt_gm_inst.ads
--  VALGRIND
--  OUTPUT: pairs: ( 3,-3) ( 2,-2) ( 1,-1) live 3
--  OUTPUT: first: ( 3,-3)
--  OUTPUT: pairs: ( 30,-3) ( 2,-2) ( 1,-1) 
--  OUTPUT: pairs: - ( 2,-2) ( 1,-1) live 3
--  OUTPUT: eq: FALSE TRUE TRUE
--  OUTPUT: secrets: # 13 TRUE
--  OUTPUT: secrets: # 2 # 13  2
--  OUTPUT: strings: de abc de
--  OUTPUT: strings: - abc  2
--  OUTPUT: live 0 errors 0
--  TEST: run -gnatX0 -gnatp -O2
--  WITH: support/opt_ctl.ads support/opt_ctl.adb support/opt_gm_gen.ads support/opt_gm_gen.adb support/opt_gm_types.ads support/opt_gm_types.adb support/opt_gm_inst.ads
--  VALGRIND
--  OUTPUT: pairs: ( 3,-3) ( 2,-2) ( 1,-1) live 3
--  OUTPUT: first: ( 3,-3)
--  OUTPUT: pairs: ( 30,-3) ( 2,-2) ( 1,-1) 
--  OUTPUT: pairs: - ( 2,-2) ( 1,-1) live 3
--  OUTPUT: eq: FALSE TRUE TRUE
--  OUTPUT: secrets: # 13 TRUE
--  OUTPUT: secrets: # 2 # 13  2
--  OUTPUT: strings: de abc de
--  OUTPUT: strings: - abc  2
--  OUTPUT: live 0 errors 0
--  TEST: compile -gnatX0 -gnatd_O
--  WITH: support/opt_ctl.ads support/opt_ctl.adb support/opt_gm_gen.ads support/opt_gm_gen.adb support/opt_gm_types.ads support/opt_gm_types.adb support/opt_gm_inst.ads
--  EXPECT-LINE: rejected: 0
