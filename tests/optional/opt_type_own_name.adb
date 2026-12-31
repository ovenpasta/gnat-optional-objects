--  The name of a type declared with a null inclusion in its own definition:
--  an error, also if an outer entity has this name

procedure Opt_Type_Own_Name is
   type T is range 1 .. 9;
   type R is record
      T : Integer;
   end record;
   N : constant := 5;
   package P is
      type T is range 1 .. 7;
      function F (T : Integer) return Integer is (T);
   end P;
begin
   declare
      type T is null or range 1 .. T'Pos (T'Last) - 2;            --  IL
      type N is null or mod N;                                    --  IL
   begin
      null;
   end;
   declare
      type T is null or range 1 .. P.T'Pos (P.T'Last) - 2;
      type P is null or range 1 .. 3;
      X : T := T'Last;
   begin
      null;
   end;
   declare
      type T is range 1 .. T'Pos (T'Last) - 2;                    --  IL
   begin
      null;
   end;
end Opt_Type_Own_Name;

--  TEST: error -gnatX0 -gnatf -gnatws
--  EXPECT: opt_type_own_name.adb:16:36: error: type "T" cannot be used before end of its declaration
--  EXPECT: opt_type_own_name.adb:16:36: error: non-static expression used for integer type bound
--  EXPECT: opt_type_own_name.adb:16:43: error: type "T" cannot be used before end of its declaration
--  EXPECT: opt_type_own_name.adb:17:29: error: type "N" cannot be used before end of its declaration
--  EXPECT: opt_type_own_name.adb:29:28: error: type "T" cannot be used before end of its declaration
--  EXPECT: opt_type_own_name.adb:29:28: error: non-static expression used for integer type bound
--  ERRORS: 6
