--  Interference check (pins), review5/s/r/r5.adb: overlapping actuals through
--  an ordinary access value (not detected statically): the part of the value
--  of the optional component is pinned during the call, its release raises
--  Program_Error. The program does not free its own allocated object, hence
--  VALGRIND-ACCESS.

--  Overlapping actuals through an ordinary access value: not detected
with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Access_Value is
   type Pay is record V : Integer := 0; B : String (1 .. 4) := "abcd"; end record;
   type Elem is record
      Id : Integer := 0;
      O  : null or Pay;
   end record;
   type Acc is access Elem;
   P : constant Acc := new Elem'(Id => 1, O => Pay'(V => 5, B => "wxyz"));
   procedure Upd (S : String; E : in out Elem) is
   begin
      E.O := null;
      Put_Line (S);
   end Upd;
   E : Elem := (Id => 1, O => Pay'(V => 5, B => "wxyz"));
begin
   begin
      Upd (P.O.B, P.all);
   exception
      when Program_Error => Put_Line ("Program_Error");
   end;       --  not rejected
   -- Upd (E.O.B, E);        --  rejected (stand-alone object)
end Opt_Pin_Access_Value;

--  TEST: run -gnatX0
--  VALGRIND-ACCESS
--  OUTPUT: Program_Error

--  TEST: run -gnatX0 -O2
--  VALGRIND-ACCESS
--  OUTPUT: Program_Error
