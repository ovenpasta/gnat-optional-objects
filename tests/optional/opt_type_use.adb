--  use type and use all type for a type declared with a null inclusion: also
--  the operators and primitive operations of the type of its values. The
--  clause for a subtype that excludes null is one for the same type.

with Ada.Text_IO;    use Ada.Text_IO;
with Opt_Type_Use_P;
with Opt_Type_Use_C;
with Opt_Type_Use_G;
procedure Opt_Type_Use is
   package P renames Opt_Type_Use_P;
   X  : P.I := 3;
   Y  : P.I;
   Z  : P.E := P.Low;
   N  : P.NI := 5;
   PW : P.OW := 4;
   VW : P.W := 5;
   package G is new Opt_Type_Use_G (X);

   procedure Check (Name : String; B : Boolean) is
   begin
      if not B then
         Put_Line ("FAILED " & Name);
      end if;
   end Check;
begin
   declare
      use type P.I, P.E;
   begin
      Check ("equal", X = 3 and then X /= 4 and then Y /= 3 and then Y = null
        and then Z = P.Low and then Z /= P.High);
      Check ("values", N < 6 and then N * 2 = 10
        and then abs N = 5);
      Check ("user", X + 1 = 3 and then Y + 1 = 1 and then N - 1 = null
        and then X & Z = 7);
   end;

   --  A subtype of T, and one that excludes null

   declare
      use type P.IS3;
   begin
      Check ("subtype", X = 3 and then N < 6 and then X + 1 = 3);
      declare
         use type P.I;
      begin
         Check ("nested", X = 3 and then N < 6);
      end;
      Check ("after nested", X = 3 and then N < 6 and then X + 1 = 3);
   end;

   declare
      use type P.NI;
   begin
      Check ("not null", X = 3 and then N < 6 and then X + 1 = 3
        and then Y + 1 = 1);
   end;

   declare
      use all type P.I;
      use all type P.E;
   begin
      Show (X);
      Show (null);
      Show_Value (X);
      Z := High;
      Check ("literals", Z = High and then Z /= Mid);
   end;

   --  null or W

   declare
      use type P.OW;
   begin
      Check ("null or", PW = 4 and then VW > 4 and then VW + 1 = 6);
   end;

   Opt_Type_Use_C.Test;
   G.Test;
   Put_Line ("done");
end Opt_Type_Use;

--  TEST: run -gnatX0 -gnata -gnatws
--  WITH: support/opt_type_use_p.ads support/opt_type_use_p.adb
--  WITH: support/opt_type_use_c.ads support/opt_type_use_c.adb
--  WITH: support/opt_type_use_c-test.adb
--  WITH: support/opt_type_use_g.ads support/opt_type_use_g.adb
--  OUTPUT: Show 3
--  OUTPUT: ShowNULL
--  OUTPUT: Show_Value 3
--  OUTPUT: TRUE
--  OUTPUT: TRUE
--  OUTPUT: done
--  TEST: compile -gnatX0 -gnatwu -gnatwr
--  WITH: support/opt_type_use_p.ads
--  WITH: support/opt_type_use_c.ads
--  WITH: support/opt_type_use_g.ads support/opt_type_use_g.adb
--  EXPECT: opt_type_use.adb:44:10: warning: "I" is already use-visible through previous use_type_clause at line 40
--  EXPECT: opt_type_use.adb:44:10: warning: use clause for type "I" defined at opt_type_use_p.ads:2 has no effect
--  NOT-EXPECT: not null
