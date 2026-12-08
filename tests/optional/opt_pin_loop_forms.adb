--  Interference check (pins), review6/s/a18.adb, a19.adb and
--  rt/var/loop_pin_gap.adb: a by-reference actual that is a part of the
--  value of an optional object, released by the callee, in a statement or
--  condition directly inside a loop (the current scope is then the loop):
--  every loop form and nesting gets the pins (Program_Error, no invalid
--  access). After each case the object is released again: no pin is left
--  behind (exits, returns and gotos out of pinned regions unpin exactly
--  once; an outer pin of the same block survives an inner unpin).

with Ada.Text_IO; use Ada.Text_IO;
procedure Opt_Pin_Loop_Forms is
   type Arr is array (1 .. 64) of Integer;
   type Rec is record
      A : Arr := (others => 1);
   end record;
   X : null or Rec;

   procedure Kill (A : in out Arr) is
   begin
      X := null;
      declare
         Junk : null or Rec := (A => (others => 99));
      begin
         A (1) := 5;
      end;
   end Kill;

   function Kill_F (A : Arr) return Boolean is
   begin
      X := null;
      declare
         Junk : null or Rec := (A => (others => 99));
      begin
         return A (1) = 1;
      end;
   end Kill_F;

   --  The block of X is pinned by the caller for A; the loops over A in the
   --  body pin it again, and their pins are removed on the way out

   procedure Leave_By_Return (A : in out Arr) is
   begin
      for E of A loop
         return;
      end loop;
   end Leave_By_Return;

   procedure Leave_By_Goto (A : in out Arr) is
   begin
      for E of A loop
         goto Done;
      end loop;
      <<Done>>
      Kill (A);
   end Leave_By_Goto;

   procedure Leave_By_Exit (A : in out Arr) is
   begin
      Outer : for J in 1 .. 2 loop
         for E of A loop
            exit Outer;
         end loop;
      end loop Outer;
      Kill (A);
   end Leave_By_Exit;

   procedure Run (Form : Positive) is
      B : Boolean;
   begin
      case Form is
         when 1 =>
            for I in 1 .. 1 loop
               Kill (X.A);
            end loop;
         when 2 =>
            Named : for I in 1 .. 1 loop
               Kill (X.A);
            end loop Named;
         when 3 =>
            for I in reverse 1 .. 2 loop
               Kill (X.A);
            end loop;
         when 4 =>
            while X /= null loop
               Kill (X.A);
            end loop;
         when 5 =>
            loop
               Kill (X.A);
               exit;
            end loop;
         when 6 =>
            for I in 1 .. 1 loop
               if I = 1 then
                  Kill (X.A);
               end if;
            end loop;
         when 7 =>
            for I in 1 .. 1 loop
               case I is
                  when 1 => Kill (X.A);
                  when others => null;
               end case;
            end loop;
         when 8 =>
            for I in 1 .. 1 loop
               if I = 2 then
                  null;
               elsif Kill_F (X.A) then
                  null;
               end if;
            end loop;
         when 9 =>
            for I in 1 .. 1 loop
               for J in 1 .. 1 loop
                  Kill (X.A);
               end loop;
            end loop;
         when 10 =>
            for I in 1 .. 1 loop
               declare
                  K : Integer := I;
               begin
                  for J in 1 .. K loop
                     Kill (X.A);
                  end loop;
               end;
            end loop;
         when 11 =>
            begin
               raise Constraint_Error;
            exception
               when Constraint_Error =>
                  for I in 1 .. 1 loop
                     Kill (X.A);
                  end loop;
            end;
         when 12 =>
            while Kill_F (X.A) loop
               null;
            end loop;
         when 13 =>
            loop
               exit when Kill_F (X.A);
            end loop;
         when 14 =>
            B := (declare
                    Z : constant Integer := 1;
                  begin
                    (for all I in 1 .. Z => Kill_F (X.A)));
         when 15 =>
            Outer : loop
               Inner : for I in 1 .. 2 loop
                  Kill (X.A);
                  exit Outer;
               end loop Inner;
            end loop Outer;
         when 16 =>
            for E of X.A loop
               Kill (X.A);
            end loop;
         when 17 =>
            for I in 1 .. 1 loop
               Leave_By_Return (X.A);
               Kill (X.A);
            end loop;
         when 18 =>
            for I in 1 .. 1 loop
               Leave_By_Goto (X.A);
            end loop;
         when others =>
            for I in 1 .. 1 loop
               Leave_By_Exit (X.A);
            end loop;
      end case;
      Put_Line (Form'Image & " no exception");
   exception
      when Program_Error =>
         Put_Line (Form'Image & " Program_Error");
   end Run;

begin
   for Form in 1 .. 19 loop
      X := Rec'(others => <>);
      Run (Form);

      --  No pin is left: the object can be released

      begin
         X := Rec'(A => (others => 2));
         X := null;
      exception
         when Program_Error => Put_Line (Form'Image & " pin left");
      end;
   end loop;
end Opt_Pin_Loop_Forms;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT:  1 Program_Error
--  OUTPUT:  2 Program_Error
--  OUTPUT:  3 Program_Error
--  OUTPUT:  4 Program_Error
--  OUTPUT:  5 Program_Error
--  OUTPUT:  6 Program_Error
--  OUTPUT:  7 Program_Error
--  OUTPUT:  8 Program_Error
--  OUTPUT:  9 Program_Error
--  OUTPUT:  10 Program_Error
--  OUTPUT:  11 Program_Error
--  OUTPUT:  12 Program_Error
--  OUTPUT:  13 Program_Error
--  OUTPUT:  14 Program_Error
--  OUTPUT:  15 Program_Error
--  OUTPUT:  16 Program_Error
--  OUTPUT:  17 Program_Error
--  OUTPUT:  18 Program_Error
--  OUTPUT:  19 Program_Error

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT:  1 Program_Error
--  OUTPUT:  2 Program_Error
--  OUTPUT:  3 Program_Error
--  OUTPUT:  4 Program_Error
--  OUTPUT:  5 Program_Error
--  OUTPUT:  6 Program_Error
--  OUTPUT:  7 Program_Error
--  OUTPUT:  8 Program_Error
--  OUTPUT:  9 Program_Error
--  OUTPUT:  10 Program_Error
--  OUTPUT:  11 Program_Error
--  OUTPUT:  12 Program_Error
--  OUTPUT:  13 Program_Error
--  OUTPUT:  14 Program_Error
--  OUTPUT:  15 Program_Error
--  OUTPUT:  16 Program_Error
--  OUTPUT:  17 Program_Error
--  OUTPUT:  18 Program_Error
--  OUTPUT:  19 Program_Error
