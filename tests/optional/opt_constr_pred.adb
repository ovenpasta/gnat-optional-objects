--  "S range A .. B" has the predicates of S (RM 3.2.4), S being a subtype
--  that includes null of a scalar type: also those of the subtypes that S is
--  a subtype of, and those of its scalar subtype, which "not null S" has too

with Ada.Assertions;    use Ada.Assertions;
with Ada.Text_IO;       use Ada.Text_IO;
with Opt_Constr_Pred_P; use Opt_Constr_Pred_P;

procedure Opt_Constr_Pred is
   type Color is (Red, Green, Blue);
   type Real is digits 6;
   subtype Even is Integer with Dynamic_Predicate => Even mod 2 = 0;

   subtype Sub is Op;
   subtype Small is Sub range 1 .. 50
     with Dynamic_Predicate => Small /= 8;
   subtype Smaller is Small range 1 .. 20;
   subtype Own is null or Integer
     with Predicate => (if Own /= null then Own /= 7);
   subtype Opt_Even is null or Even;
   subtype Own_Even is Opt_Even with Predicate => Own_Even /= 8;
   subtype Some_Int is not null Opt_Int;
   subtype Some_5 is Some_Int range 1 .. 5;
   subtype Opt_Color is null or Color
     with Predicate => Opt_Color /= Green;
   subtype Color_2 is Opt_Color range Red .. Green;
   subtype Opt_Real is null or Real
     with Predicate => (if Opt_Real /= null then Opt_Real /= 7.0);
   subtype Real_9 is Opt_Real range 1.0 .. 9.0;

   subtype N_Even is not null Opt_Even;
   subtype Op_9 is Op range 1 .. 9;
   subtype Op_8 is Op_9 range 1 .. 8;
   subtype Own_9 is Own range 1 .. 9;
   subtype Even_9 is Own_Even range 1 .. 9;
   type Opt_Vec is array (1 .. 2) of Op range 1 .. 9;

   function Id (X : Opt_Int) return Opt_Int is (X);
   function Res_9 (X : Opt_Int) return Op_9 is (X);
   procedure Param_9 (X : Op_9) is null;
   function Img (X : Opt_Int) return String is
     (if X = null then "null" else Integer'Image (X));

   Kinds : constant := 25;

   procedure Test (K : Positive; X : Opt_Int) is
      Y : Opt_Int;
   begin
      case K is
         when 1  => declare O : Op_9 := X; begin null; end;
         when 2  => declare O : Op_8 := X; begin null; end;
         when 3  => declare O : Own_9 := X; begin null; end;
         when 4  => declare O : Even_9 := X; begin null; end;
         when 5  => declare O : Small := X; begin null; end;
         when 6  => declare O : Smaller := X; begin null; end;
         when 7  => declare O : Op range 1 .. 9 := X; begin null; end;
         when 8  => declare O : Op range 1 .. 9; begin O := X; end;
         when 9  => declare O : Opt_Vec := (1, X); begin null; end;
         when 10 => declare O : Opt_Vec; begin O (2) := X; end;
         when 11 => declare O : Rec := (Y => X); begin null; end;
         when 12 => declare O : Rec; begin O.Y := X; end;
         when 13 => Param_9 (X);
         when 14 => Y := Res_9 (X);
         when 15 => Glob := X;
         when 16 => Y := Op_9 (X);
         when 17 => Y := Op_9'(X);
         when 18 =>
            if X not in Op_9 then
               raise Assertion_Error;
            end if;
         when 19 =>
            if not Is_Op (X) then
               raise Assertion_Error;
            end if;
         when 20 => declare O : N_Even := X; begin null; end;
         when 21 => declare O : not null Opt_Even range 1 .. 9 := X;
                    begin null; end;
         when 22 => declare O : Opt_Even range 1 .. 9 := X; begin null; end;
         when 23 => declare O : Some_Int := X; begin null; end;
         when 24 => declare O : Some_5 := X; begin null; end;
         when others => declare O : Some_5 := 1; begin O := X; end;
      end case;
   end Test;

   procedure Try (X : Opt_Int) is
   begin
      Put (Img (X) & ":");
      for K in 1 .. Kinds loop
         begin
            Test (K, X);
         exception
            when Assertion_Error  => Put (K'Image);
            when Constraint_Error => Put (" C" & Integer'Image (-K));
         end;
      end loop;
      New_Line;
   end Try;

   generic
      with procedure T;
   procedure Fails (S : String);
   procedure Fails (S : String) is
   begin
      T;
      Put_Line ("FAIL " & S);
   exception
      when Assertion_Error => null;
   end Fails;

   generic
      with procedure T;
   procedure Excludes_Null (S : String);
   procedure Excludes_Null (S : String) is
   begin
      T;
      Put_Line ("FAIL " & S);
   exception
      when Constraint_Error => null;
   end Excludes_Null;

   package G is new Gen (3);

   Nul : Opt_Int;
   C   : null or Color := Green;
   R   : null or Real := 7.0;
begin
   Try (2);
   Try (7);
   Try (Id (null));

   --  Literals

   declare
      E : Some_5 := 1;
      F : Some_Int := 1;
      A : array (1 .. 2) of Some_5 := (1, 2);
      procedure T1 is begin E := Nul; end T1;
      procedure T2 is begin F := Nul; end T2;
      procedure T3 is begin A (2) := Nul; end T3;
      procedure T4 is O : Op_9 := 7; begin null; end T4;
      procedure T5 is O : Color_2 := C; begin null; end T5;
      procedure T6 is O : Real_9 := R; begin null; end T6;
      procedure F1 is new Excludes_Null (T1);
      procedure F2 is new Excludes_Null (T2);
      procedure F3 is new Excludes_Null (T3);
      procedure F4 is new Fails (T4);
      procedure F5 is new Fails (T5);
      procedure F6 is new Fails (T6);
   begin
      F1 ("E := null");
      F2 ("F := null");
      F3 ("A (2) := null");
      F4 ("7");
      F5 ("Green range");
      F6 ("7.0 range");
      if E /= 1 or else F /= 1 or else A (2) /= 2 then
         Put_Line ("FAIL: null was assigned");
      end if;
   end;

   --  In a generic unit

   for K in 1 .. 3 loop
      for V in 3 .. 7 loop
         if V in 3 | 7 then
            begin
               G.Set (V, K);
               Put (" -");
            exception
               when Assertion_Error  => Put (" A");
               when Constraint_Error => Put (" C");
            end;
         end if;
      end loop;
   end loop;
   Put_Line (Boolean'Image (G.Is_Loc (3)) & Boolean'Image (G.Is_Loc (4))
             & Boolean'Image (G.Is_Loc (Nul)));

   --  The predicate is evaluated once

   declare
      O : Op range 1 .. 9;
   begin
      Calls := 0;
      O := Id (5);
      Put_Line ("calls" & Calls'Image);
      Calls := 0;
      if Id (5) in Op_9 then
         Put_Line ("calls" & Calls'Image);
      end if;
   end;
end Opt_Constr_Pred;

--  TEST: run -gnatX0 -gnata -gnatws
--  WITH: support/opt_constr_pred_p.ads support/opt_constr_pred_p.adb
--  OUTPUT:  2:
--  OUTPUT:  7: 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 C-24 C-25
--  OUTPUT: null: C-20 C-21 C-23 C-24 C-25
--  OUTPUT:  - A A C A -FALSETRUETRUE
--  OUTPUT: calls 1
--  OUTPUT: calls 1

--  TEST: run -gnatX0 -gnata -gnatws -O2 -gnatn
--  WITH: support/opt_constr_pred_p.ads support/opt_constr_pred_p.adb
--  OUTPUT:  2:
--  OUTPUT:  7: 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 C-24 C-25
--  OUTPUT: null: C-20 C-21 C-23 C-24 C-25
--  OUTPUT:  - A A C A -FALSETRUETRUE
--  OUTPUT: calls 1
--  OUTPUT: calls 1

--  TEST: run -gnatX0 -gnata -gnatws -gnatVa
--  WITH: support/opt_constr_pred_p.ads support/opt_constr_pred_p.adb
--  OUTPUT:  2:
--  OUTPUT:  7: 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 C-24 C-25
--  OUTPUT: null: C-20 C-21 C-23 C-24 C-25
--  OUTPUT:  - A A C A -FALSETRUETRUE
--  OUTPUT: calls 1
--  OUTPUT: calls 1
