--  A conditional expression evaluated several times, in the condition of a
--  loop for example, and converted to a constrained subtype: each evaluation
--  gives its own value, null in particular, and releases the previous one.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Constr_Comp_Repeat is
   subtype OS is null or String;
   subtype O3 is null or String (1 .. 3);

   Yes : Boolean := True;
   J   : Integer;

   function F (X : Integer) return OS is
     (if X mod 2 = 0 then null else "a" & Character'Val (48 + X) & "c");

   function Show (X : O3) return Boolean is
   begin
      Put (' ' & (if X = null then "null" else String'(X)));
      return True;
   end Show;

   V : constant array (1 .. 4) of OS := ("abc", null, "xyz", null);

   type List is array (1 .. 4) of O3;
   type Rec is record
      N : Integer;
      C : O3;
   end record;

   procedure Start (Name : String) is
   begin
      Put (Name & ":");
      J := 1;
   end Start;

begin
   Start ("while if");
   while J <= 4 and then Show ((if Yes then F (J) else null)) loop
      J := J + 1;
   end loop;
   New_Line;

   Start ("while case");
   while J <= 4
     and then Show ((case J is when 1 => V (1), when others => V (J)))
   loop
      J := J + 1;
   end loop;
   New_Line;

   Start ("while alone");
   while Show ((if Yes then F (J) else null)) loop
      J := J + 1;
      exit when J > 4;
   end loop;
   New_Line;

   Start ("while qualified");
   while J <= 4 and then Show (OS'((if Yes then V (J) else null))) loop
      J := J + 1;
   end loop;
   New_Line;

   Start ("exit when");
   loop
      exit when J > 4
        or else not Show ((if J mod 2 = 1 then F (J) else null));
      J := J + 1;
   end loop;
   New_Line;

   Start ("elsif");
   loop
      if J > 4 then
         exit;
      elsif Show (F (J)) then
         J := J + 1;
      end if;
   end loop;
   New_Line;

   Start ("for all");
   if (for all K in 1 .. 4 => Show ((if Yes then F (K) else null))) then
      New_Line;
   end if;

   Start ("for some");
   if not (for some K in 1 .. 4 =>
             not Show ((case K is when 1 => F (1), when others => V (K))))
   then
      New_Line;
   end if;

   Start ("iterated");
   declare
      L : constant List :=
        (for K in 1 .. 4 => (if Yes then F (K) else null));
   begin
      if (for all X of L => Show (X)) then
         New_Line;
      end if;
   end;

   Start ("declarations");
   for K in 1 .. 4 loop
      declare
         X : O3 := (if Yes then F (K) else null);
         R : Rec := (K, (case K is when 1 => V (1), when others => V (K)));
      begin
         if Show (X) and then Show (R.C) then
            X := null;
            R.C := X;
         end if;
      end;
   end loop;
   New_Line;

   Start ("assignments");
   declare
      X : O3;
      R : Rec;
   begin
      for K in 1 .. 4 loop
         X := (if Yes then F (K) else null);
         R := (K, (if Yes then V (K) else null));
         if not (Show (X) and then Show (R.C)) then
            exit;
         end if;
      end loop;
   end;
   New_Line;
end Opt_Constr_Comp_Repeat;

--  TEST: run -gnatX0 -gnata
--  VALGRIND
--  OUTPUT: while if: a1c null a3c null
--  OUTPUT: while case: abc null xyz null
--  OUTPUT: while alone: a1c null a3c null
--  OUTPUT: while qualified: abc null xyz null
--  OUTPUT: exit when: a1c null a3c null
--  OUTPUT: elsif: a1c null a3c null
--  OUTPUT: for all: a1c null a3c null
--  OUTPUT: for some: a1c null xyz null
--  OUTPUT: iterated: a1c null a3c null
--  OUTPUT: declarations: a1c abc null null a3c xyz null null
--  OUTPUT: assignments: a1c abc null null a3c xyz null null

--  TEST: run -gnatX0 -gnata -O2 -gnatn
--  VALGRIND
--  MEMCHECK: valgrind the condition of a while loop has a use after scope
--  OUTPUT: while if: a1c null a3c null
--  OUTPUT: while case: abc null xyz null
--  OUTPUT: while alone: a1c null a3c null
--  OUTPUT: while qualified: abc null xyz null
--  OUTPUT: exit when: a1c null a3c null
--  OUTPUT: elsif: a1c null a3c null
--  OUTPUT: for all: a1c null a3c null
--  OUTPUT: for some: a1c null xyz null
--  OUTPUT: iterated: a1c null a3c null
--  OUTPUT: declarations: a1c abc null null a3c xyz null null
--  OUTPUT: assignments: a1c abc null null a3c xyz null null

--  TEST: run -gnatX0 -gnata -gnatVa
--  VALGRIND
--  OUTPUT: while if: a1c null a3c null
--  OUTPUT: while case: abc null xyz null
--  OUTPUT: while alone: a1c null a3c null
--  OUTPUT: while qualified: abc null xyz null
--  OUTPUT: exit when: a1c null a3c null
--  OUTPUT: elsif: a1c null a3c null
--  OUTPUT: for all: a1c null a3c null
--  OUTPUT: for some: a1c null xyz null
--  OUTPUT: iterated: a1c null a3c null
--  OUTPUT: declarations: a1c abc null null a3c xyz null null
--  OUTPUT: assignments: a1c abc null null a3c xyz null null
