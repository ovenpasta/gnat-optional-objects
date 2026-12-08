--  Non-interference corpus (review6/corpus/src/c16_flow.adb): an ordinary
--  program with optional objects and no interference, whose output
--  must be the same with the interference check on and with -gnatp,
--  at -O0 and -O2 (no Program_Error), without invalid access.

--  Control flow out of loops over parts of optionals: early return, exit
--  (also named exit from nested loops), goto out of the loop, followed by
--  release/replacement of the optional. Declarations mixed with statements
--  (GNAT extension under -gnatX0) that capture values of parts, then
--  modification of the optional later in the same statement list.

with Ada.Text_IO; use Ada.Text_IO;

procedure Opt_Corpus_C16_Flow is

   type Row is array (1 .. 6) of Integer;

   type Table is record
      Name : String (1 .. 3);
      Data : Row;
      Sub  : null or Table;
   end record;

   subtype Opt is null or Table;

   function Mk (N : String; Base : Integer; Sub : Opt := null) return Opt is
     (Table'(Name => N, Data => [for I in Row'Range => Base + I], Sub => Sub));

   function Find_First_Over (T : in out Opt; Limit : Integer) return Natural is
   begin
      for I in T.Data'Range loop
         if T.Data (I) > Limit then
            return I;
         end if;
      end loop;
      for E of T.Data loop
         E := E + 1;
         if E > Limit then
            return 0;
         end if;
      end loop;
      return 0;
   end Find_First_Over;

   procedure Search_Then_Drop (T : in out Opt; Key : Integer) is
      Found : Boolean := False;
   begin
      for E of T.Data loop
         if E = Key then
            Found := True;
            exit;
         end if;
      end loop;
      if Found then
         T := null;
      end if;
   end Search_Then_Drop;

   function Sum_Until_Negative (T : Opt) return Integer is
      S : Integer := 0;
   begin
      Outer :
      for Level in 1 .. 3 loop
         declare
            Cur : Opt := T;
         begin
            while Cur /= null loop
               for E of Cur.Data loop
                  exit Outer when E < 0;
                  S := S + E;
               end loop;
               Cur := Cur.Sub;
            end loop;
         end;
      end loop Outer;
      return S;
   end Sum_Until_Negative;

   X : Opt;
begin
   X := Mk ("abc", 10, Mk ("def", 20, Mk ("ghi", 30)));

   --  return from inside loops over a part, then replace
   Put_Line ("first over 13:" & Find_First_Over (X, 13)'Image);
   Put_Line ("first over 99:" & Find_First_Over (X.Sub, 99)'Image);
   X.Sub := Mk ("new", 0, X.Sub.Sub);
   Put_Line ("replaced sub: " & X.Sub.Name & X.Sub.Data (1)'Image);

   --  exit from a loop over a part, then release
   Search_Then_Drop (X.Sub.Sub, 33);
   Put_Line ("dropped: " & Boolean'Image (X.Sub.Sub = null));

   --  goto out of a loop over a part, then release
   begin
      for E of X.Data loop
         if E = 13 then
            goto Done;
         end if;
         E := 0;
      end loop;
      <<Done>>
      Put_Line ("after goto:" & X.Data (1)'Image & X.Data (3)'Image);
   end;
   X := X.Sub;
   Put_Line ("after goto, X is " & X.Name);

   --  named exit out of nested loops over parts
   X := Mk ("abc", 1, Mk ("neg", -3));
   X.Sub.Data (1) := 5;
   Put_Line ("sum until negative:" & Sum_Until_Negative (X)'Image);
   X := X.Sub;

   --  declarations in statement lists that capture parts
   X := Mk ("one", 100, Mk ("two", 200));
   Put_Line ("start " & X.Name);
   Saved_Name : constant String := X.Sub.Name;
   Saved_Row  : Row := X.Sub.Data;
   X.Sub := null;
   Put_Line ("saved " & Saved_Name & Saved_Row (6)'Image);
   Saved_Row (1) := -1;
   Copy : Opt := X;
   X := null;
   Put_Line ("copy " & Copy.Name & Copy.Data (1)'Image);
   for I in 1 .. 3 loop
      Item : constant Opt := Mk ("it" & Character'Val (48 + I), I, Copy);
      Total : Integer := 0;
      for E of Item.Data loop
         Total := Total + E;
      end loop;
      Copy := Item;
      Put_Line ("iter" & I'Image & Total'Image);
   end loop;
   if Copy /= null then
      Depth : Natural := 0;
      Cur : Opt := Copy;
      while Cur /= null loop
         Depth := Depth + 1;
         Cur := Cur.Sub;
      end loop;
      Copy := Copy.Sub.Sub;
      Put_Line ("depth" & Depth'Image & " now " & Copy.Name);
   end if;
   Copy := null;
end Opt_Corpus_C16_Flow;

--  TEST: run -gnatX0
--  VALGRIND
--  OUTPUT: first over 13: 4
--  OUTPUT: first over 99: 0
--  OUTPUT: replaced sub: new 1
--  OUTPUT: dropped: TRUE
--  OUTPUT: after goto: 0 13
--  OUTPUT: after goto, X is new
--  OUTPUT: sum until negative: 32
--  OUTPUT: start one
--  OUTPUT: saved two 206
--  OUTPUT: copy one 101
--  OUTPUT: iter 1 27
--  OUTPUT: iter 2 33
--  OUTPUT: iter 3 39
--  OUTPUT: depth 4 now it1

--  TEST: run -gnatX0 -O2
--  VALGRIND
--  OUTPUT: first over 13: 4
--  OUTPUT: first over 99: 0
--  OUTPUT: replaced sub: new 1
--  OUTPUT: dropped: TRUE
--  OUTPUT: after goto: 0 13
--  OUTPUT: after goto, X is new
--  OUTPUT: sum until negative: 32
--  OUTPUT: start one
--  OUTPUT: saved two 206
--  OUTPUT: copy one 101
--  OUTPUT: iter 1 27
--  OUTPUT: iter 2 33
--  OUTPUT: iter 3 39
--  OUTPUT: depth 4 now it1

--  TEST: run -gnatX0 -gnatp
--  OUTPUT: first over 13: 4
--  OUTPUT: first over 99: 0
--  OUTPUT: replaced sub: new 1
--  OUTPUT: dropped: TRUE
--  OUTPUT: after goto: 0 13
--  OUTPUT: after goto, X is new
--  OUTPUT: sum until negative: 32
--  OUTPUT: start one
--  OUTPUT: saved two 206
--  OUTPUT: copy one 101
--  OUTPUT: iter 1 27
--  OUTPUT: iter 2 33
--  OUTPUT: iter 3 39
--  OUTPUT: depth 4 now it1

--  TEST: run -gnatX0 -gnatp -O2
--  OUTPUT: first over 13: 4
--  OUTPUT: first over 99: 0
--  OUTPUT: replaced sub: new 1
--  OUTPUT: dropped: TRUE
--  OUTPUT: after goto: 0 13
--  OUTPUT: after goto, X is new
--  OUTPUT: sum until negative: 32
--  OUTPUT: start one
--  OUTPUT: saved two 206
--  OUTPUT: copy one 101
--  OUTPUT: iter 1 27
--  OUTPUT: iter 2 33
--  OUTPUT: iter 3 39
--  OUTPUT: depth 4 now it1
